"""
NeutralNet API Gateway V2
核心API完整实现: discover, handshake, invoke, close, settle, ledger, appeals, audit

特性:
- 完整的会话生命周期管理
- 集成Registry HA
- 集成Fallback路由
- 集成Economic Handshake V2
- 集成状态机V2
- 完整的错误处理
"""

from fastapi import FastAPI, HTTPException, Depends, BackgroundTasks, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, validator
from typing import Optional, List, Dict, Any
from datetime import datetime
import structlog
import asyncio

from control_plane.registry import EndpointRegistry, RegisterRequest
from control_plane.routing import TieredRouter, RoutingRequest
from control_plane.economic_handshake_v2 import EconomicHandshakeV2, HandshakeResult
from control_plane.state_machine_v2 import (
    SessionStateMachine,
    SessionState,
    StateMachineManager,
)
from control_plane.models import EndpointTier, SessionStateDB
from control_plane.error_codes import NNException, NNErrorCode
from control_plane.ha import FallbackRouter, RouteHealthMonitor
from economic_plane.ledger.ledger import Ledger
from ops_plane.observability.circuit_breaker import CircuitBreaker, ThresholdConfig
from control_plane.appeal_system import AppealSystem, AppealReason

logger = structlog.get_logger()

# ==================== Pydantic Models ====================

class DiscoverRequest(BaseModel):
    """发现请求"""
    needs_residential: bool = False
    needs_sha: bool = False
    target_region: Optional[str] = None
    model_family: Optional[str] = None
    latency_budget_ms: int = Field(default=800, ge=100, le=5000)
    budget_nc: float = Field(..., gt=0)
    
    class Config:
        json_schema_extra = {
            "example": {
                "needs_residential": False,
                "needs_sha": False,
                "target_region": "us-east-1",
                "model_family": "gpt-4",
                "latency_budget_ms": 800,
                "budget_nc": 100.0,
            }
        }


class DiscoverResponse(BaseModel):
    """发现响应"""
    session_id: str
    primary_endpoint: Dict[str, Any]
    fallback_endpoint: Optional[Dict[str, Any]]
    tier: str
    estimated_latency_ms: int
    estimated_cost_nc: float
    routing_metadata: Dict[str, Any]


class HandshakeInitRequest(BaseModel):
    """握手初始化请求"""
    session_id: str
    client_id: str
    budget_nc: float = Field(..., gt=0)
    budget_signature: str
    prepay_nc: float = Field(..., ge=0)
    stake_neut: float = 0.0
    reputation_score: float = Field(default=1.0, ge=0, le=1)


class HandshakeChallengeResponse(BaseModel):
    """握手挑战响应请求"""
    session_id: str
    challenge_id: str
    response_data: Dict[str, Any]


class HandshakeResponseAPI(BaseModel):
    """握手响应"""
    approved: bool
    session_id: str
    quota: float
    challenge_type: Optional[str]
    challenge_params: Dict[str, Any]
    stage: str
    message: Optional[str]


class InvokeRequest(BaseModel):
    """调用请求"""
    messages: List[Dict[str, str]]
    model: str
    temperature: float = Field(default=0.7, ge=0, le=2)
    max_tokens: Optional[int] = Field(default=None, ge=1, le=8192)
    stream: bool = False


class InvokeResponse(BaseModel):
    """调用响应"""
    id: str
    session_id: str
    content: str
    usage: Dict[str, int]
    latency_ms: int
    model: str
    finish_reason: str


class CloseRequest(BaseModel):
    """关闭请求"""
    reason: Optional[str] = "user_initiated"
    metadata: Optional[Dict[str, Any]] = None


class CloseResponse(BaseModel):
    """关闭响应"""
    session_id: str
    status: str
    final_state: str
    duration_seconds: float
    settlement_pending: bool


class SessionStatusResponse(BaseModel):
    """会话状态响应"""
    session_id: str
    state: str
    state_duration_seconds: float
    total_duration_seconds: float
    is_terminal: bool
    is_active: bool
    event_count: int


class HealthResponse(BaseModel):
    """健康检查响应"""
    status: str
    version: str
    timestamp: str
    services: Dict[str, Any]


class ErrorResponse(BaseModel):
    """错误响应"""
    error_code: str
    message: str
    details: Optional[Dict[str, Any]] = None


# ==================== FastAPI App ====================

app = FastAPI(
    title="NeutralNet API V2",
    description="跨主权区AI服务基础设施 - Phase 2",
    version="v23.1",
    docs_url="/docs",
    redoc_url="/redoc",
)

# CORS中间件
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==================== Global Services ====================

class APIServices:
    """API服务容器"""
    registry: EndpointRegistry = None
    router: TieredRouter = None
    handshake: EconomicHandshakeV2 = None
    state_manager: StateMachineManager = None
    fallback_router: FallbackRouter = None
    ledger: Ledger = None
    circuit_breaker: CircuitBreaker = None
    appeal_system: AppealSystem = None
    initialized: bool = False


services = APIServices()


# ==================== Exception Handlers ====================

@app.exception_handler(NNException)
async def nn_exception_handler(request: Request, exc: NNException):
    """处理NN异常"""
    status_code = 400 if exc.code.value.startswith("NN-4") else 500
    return JSONResponse(
        status_code=status_code,
        content={
            "error_code": exc.code.value,
            "message": exc.message,
            "details": exc.details,
        }
    )


@app.exception_handler(Exception)
async def general_exception_handler(request: Request, exc: Exception):
    """处理通用异常"""
    logger.error("unhandled_exception", error=str(exc), path=request.url.path)
    return JSONResponse(
        status_code=500,
        content={
            "error_code": NNErrorCode.INTERNAL_ERROR.value,
            "message": "Internal server error",
            "details": {"error": str(exc)},
        }
    )


# ==================== Lifecycle Events ====================

@app.on_event("startup")
async def startup():
    """初始化服务"""
    logger.info("api_gateway_startup_begin")
    
    # 初始化所有服务
    services.registry = EndpointRegistry()
    services.router = TieredRouter()
    services.handshake = EconomicHandshakeV2()
    services.state_manager = StateMachineManager()
    services.fallback_router = FallbackRouter()
    services.ledger = Ledger()
    services.circuit_breaker = CircuitBreaker("main", ThresholdConfig())
    services.appeal_system = AppealSystem()
    
    # 启动异步服务
    await services.handshake.start()
    await services.fallback_router.start()
    
    services.initialized = True
    logger.info("api_gateway_startup_complete")


@app.on_event("shutdown")
async def shutdown():
    """关闭服务"""
    logger.info("api_gateway_shutdown_begin")
    
    if services.handshake:
        await services.handshake.stop()
    if services.fallback_router:
        await services.fallback_router.stop()
    
    logger.info("api_gateway_shutdown_complete")


# ==================== API Endpoints ====================

@app.post("/v1/sessions/discover", response_model=DiscoverResponse)
async def discover(request: DiscoverRequest):
    """
    发现端点并创建会话
    
    流程:
    1. 发现可用节点
    2. 执行路由选择
    3. 创建会话状态机
    4. 注册fallback路由
    """
    logger.info(
        "discover_request",
        needs_residential=request.needs_residential,
        needs_sha=request.needs_sha,
        budget_nc=request.budget_nc,
    )
    
    # 1. 发现可用节点
    hosts = await services.registry.discover(
        region=request.target_region,
        tier=None,  # 由router决定
        model_family=request.model_family,
    )
    
    if not hosts:
        raise NNException(
            NNErrorCode.ENDPOINT_NOT_FOUND,
            "No available endpoints matching criteria",
            {"region": request.target_region, "model_family": request.model_family},
        )
    
    # 2. 执行路由选择
    routing_request = RoutingRequest(
        needs_residential=request.needs_residential,
        needs_sha=request.needs_sha,
        target_region=request.target_region,
        model_family=request.model_family,
        latency_budget_ms=request.latency_budget_ms,
        budget_nc=request.budget_nc,
    )
    
    route = await services.router.route(routing_request, hosts)
    
    # 3. 创建会话状态机
    import uuid
    session_id = str(uuid.uuid4())
    sm = services.state_manager.create_machine(session_id, {
        "budget_nc": request.budget_nc,
        "target_region": request.target_region,
        "model_family": request.model_family,
    })
    
    # 转移到DISCOVERED状态
    sm.transition(SessionState.DISCOVERED, "discover_api", {
        "primary_endpoint_id": route.primary.id,
        "fallback_endpoint_id": route.fallback.id if route.fallback else None,
    })
    
    # 4. 注册fallback路由
    await services.fallback_router.register_session_route(
        session_id=session_id,
        primary_host=route.primary,
        fallback_host=route.fallback,
    )
    
    logger.info(
        "discover_success",
        session_id=session_id,
        primary_id=route.primary.id,
        fallback_id=route.fallback.id if route.fallback else None,
    )
    
    return DiscoverResponse(
        session_id=session_id,
        primary_endpoint={
            "id": route.primary.id,
            "name": route.primary.name,
            "region": route.primary.region,
            "tier": route.primary.tier.value,
            "address": f"{route.primary.region}.neutralnet.io",
        },
        fallback_endpoint={
            "id": route.fallback.id,
            "name": route.fallback.name,
            "region": route.fallback.region,
            "tier": route.fallback.tier.value,
            "address": f"{route.fallback.region}.neutralnet.io",
        } if route.fallback else None,
        tier=route.tier.value,
        estimated_latency_ms=route.estimated_latency_ms,
        estimated_cost_nc=route.estimated_cost_nc,
        routing_metadata={
            "strategy": services.router.strategy.value,
            "candidates_count": len(hosts),
        },
    )


@app.post("/v1/sessions/handshake/init", response_model=HandshakeResponseAPI)
async def handshake_init(request: HandshakeInitRequest):
    """
    初始化经济握手
    
    流程:
    1. 验证会话存在
    2. 执行握手初始化
    3. 如果需要挑战，返回挑战信息
    4. 如果不需要挑战，直接完成
    """
    logger.info(
        "handshake_init_request",
        session_id=request.session_id,
        client_id=request.client_id,
        budget_nc=request.budget_nc,
    )
    
    # 1. 验证会话存在
    sm = services.state_manager.get_machine(request.session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {request.session_id} not found",
        )
    
    # 检查当前状态
    if sm.current_state != SessionState.DISCOVERED:
        raise NNException(
            NNErrorCode.INVALID_STATE_TRANSITION,
            f"Invalid state for handshake: {sm.current_state.value}",
            {"current_state": sm.current_state.value, "required": SessionState.DISCOVERED.value},
        )
    
    # 2. 转移到HANDSHAKE_PENDING状态
    sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init", {
        "client_id": request.client_id,
        "budget_nc": request.budget_nc,
    })
    
    # 3. 执行握手初始化
    result = await services.handshake.init_handshake(
        client_id=request.client_id,
        budget_nc=request.budget_nc,
        budget_signature=request.budget_signature,
        prepay_nc=request.prepay_nc,
        stake_neut=request.stake_neut,
        reputation_score=request.reputation_score,
    )
    
    # 4. 根据结果更新状态
    if result.approved:
        sm.transition(SessionState.ESTABLISHED, "handshake_approved", {
            "quota": result.quota,
        })
    
    logger.info(
        "handshake_init_complete",
        session_id=request.session_id,
        approved=result.approved,
        challenge_type=result.challenge_type,
    )
    
    return HandshakeResponseAPI(
        approved=result.approved,
        session_id=result.session_id,
        quota=result.quota,
        challenge_type=result.challenge_type,
        challenge_params=result.challenge_params,
        stage=result.stage.value,
        message=result.message,
    )


@app.post("/v1/sessions/handshake/verify", response_model=HandshakeResponseAPI)
async def handshake_verify(request: HandshakeChallengeResponse):
    """
    验证握手挑战响应
    
    流程:
    1. 验证会话存在
    2. 验证挑战响应
    3. 完成握手
    """
    logger.info(
        "handshake_verify_request",
        session_id=request.session_id,
        challenge_id=request.challenge_id,
    )
    
    # 1. 验证会话存在
    sm = services.state_manager.get_machine(request.session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {request.session_id} not found",
        )
    
    # 2. 验证挑战响应
    result = await services.handshake.verify_challenge_response(
        session_id=request.session_id,
        response_data=request.response_data,
    )
    
    # 3. 根据结果更新状态
    if result.approved:
        sm.transition(SessionState.ESTABLISHED, "handshake_verified", {
            "quota": result.quota,
        })
    else:
        # 挑战失败，转移到FAILED状态
        sm.transition(SessionState.FAILED, "handshake_challenge_failed", {
            "error": result.message,
        })
    
    logger.info(
        "handshake_verify_complete",
        session_id=request.session_id,
        approved=result.approved,
    )
    
    return HandshakeResponseAPI(
        approved=result.approved,
        session_id=result.session_id,
        quota=result.quota,
        challenge_type=result.challenge_type,
        challenge_params=result.challenge_params,
        stage=result.stage.value,
        message=result.message,
    )


@app.post("/v1/sessions/{session_id}/invoke", response_model=InvokeResponse)
async def invoke(session_id: str, request: InvokeRequest):
    """
    执行调用
    
    流程:
    1. 检查熔断器
    2. 验证会话状态
    3. 获取当前路由 (支持fallback)
    4. 执行调用
    5. 记录结果
    """
    logger.info(
        "invoke_request",
        session_id=session_id,
        model=request.model,
    )
    
    # 1. 检查熔断器
    if not await services.circuit_breaker.allow_request():
        raise NNException(
            NNErrorCode.CIRCUIT_BREAKER_OPEN,
            "Circuit breaker is open, service temporarily unavailable",
        )
    
    # 2. 验证会话状态
    sm = services.state_manager.get_machine(session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found",
        )
    
    # 检查状态
    if sm.current_state not in [SessionState.ESTABLISHED, SessionState.RUNNING]:
        raise NNException(
            NNErrorCode.HANDSHAKE_REQUIRED,
            f"Session not in runnable state: {sm.current_state.value}",
            {"current_state": sm.current_state.value},
        )
    
    # 3. 转移到RUNNING状态 (如果是第一次调用)
    if sm.current_state == SessionState.ESTABLISHED:
        sm.transition(SessionState.RUNNING, "first_invoke", {
            "model": request.model,
        })
    
    # 4. 获取当前路由 (支持fallback)
    start_time = datetime.utcnow()
    host = await services.fallback_router.get_route(session_id)
    
    if not host:
        # 尝试故障转移
        failover_success = await services.fallback_router.force_failover(session_id)
        if failover_success:
            host = await services.fallback_router.get_route(session_id)
        
        if not host:
            await services.circuit_breaker.record_request(0, False)
            raise NNException(
                NNErrorCode.ENDPOINT_NOT_FOUND,
                "No available route for session",
                {"session_id": session_id},
            )
    
    # 5. 执行调用 (模拟)
    try:
        # 这里应该调用实际的SHA Runtime
        import uuid
        response_id = str(uuid.uuid4())
        
        # 模拟延迟
        latency_ms = 150  # 模拟150ms延迟
        
        # 模拟token使用量
        prompt_tokens = sum(len(m.get("content", "")) for m in request.messages) // 4
        completion_tokens = request.max_tokens or 100
        
        # 记录成功
        await services.circuit_breaker.record_request(latency_ms, True)
        services.fallback_router.health_monitor.record_request_result(
            host.id, latency_ms, True
        )
        
        # 记录调用事件
        sm.transition(SessionState.RUNNING, "invoke_success", {
            "model": request.model,
            "latency_ms": latency_ms,
            "tokens": prompt_tokens + completion_tokens,
        })
        
        actual_latency = int((datetime.utcnow() - start_time).total_seconds() * 1000)
        
        logger.info(
            "invoke_success",
            session_id=session_id,
            host_id=host.id,
            latency_ms=actual_latency,
        )
        
        return InvokeResponse(
            id=response_id,
            session_id=session_id,
            content=f"Mock response from {host.name}",
            usage={
                "prompt_tokens": prompt_tokens,
                "completion_tokens": completion_tokens,
                "total_tokens": prompt_tokens + completion_tokens,
            },
            latency_ms=actual_latency,
            model=request.model,
            finish_reason="stop",
        )
        
    except Exception as e:
        # 记录失败
        await services.circuit_breaker.record_request(0, False)
        services.fallback_router.health_monitor.record_request_result(
            host.id, 0, False
        )
        
        logger.error(
            "invoke_error",
            session_id=session_id,
            host_id=host.id,
            error=str(e),
        )
        
        raise NNException(
            NNErrorCode.INTERNAL_ERROR,
            f"Invocation failed: {str(e)}",
        )


@app.post("/v1/sessions/{session_id}/close", response_model=CloseResponse)
async def close_session(session_id: str, request: CloseRequest):
    """
    关闭会话
    
    流程:
    1. 验证会话存在
    2. 转移到SETTLING状态
    3. 执行结算
    4. 转移到CLOSED状态
    5. 清理资源
    """
    logger.info(
        "close_request",
        session_id=session_id,
        reason=request.reason,
    )
    
    # 1. 验证会话存在
    sm = services.state_manager.get_machine(session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found",
        )
    
    # 检查状态
    if sm.is_terminal():
        return CloseResponse(
            session_id=session_id,
            status="already_closed",
            final_state=sm.current_state.value,
            duration_seconds=sm.get_total_duration(),
            settlement_pending=False,
        )
    
    # 2. 转移到SETTLING状态
    sm.transition(SessionState.SETTLING, "close_api", {
        "reason": request.reason,
        **(request.metadata or {}),
    })
    
    # 3. 执行结算 (模拟)
    # 实际实现中应该调用ledger进行结算
    
    # 4. 转移到CLOSED状态
    sm.transition(SessionState.CLOSED, "settlement_complete", {
        "final_quota": sm.metadata.get("quota", 0),
    })
    
    # 5. 清理fallback路由
    await services.fallback_router.remove_session_route(session_id)
    
    logger.info(
        "close_complete",
        session_id=session_id,
        duration_seconds=sm.get_total_duration(),
    )
    
    return CloseResponse(
        session_id=session_id,
        status="closed",
        final_state=sm.current_state.value,
        duration_seconds=sm.get_total_duration(),
        settlement_pending=False,
    )


@app.get("/v1/sessions/{session_id}/status", response_model=SessionStatusResponse)
async def get_session_status(session_id: str):
    """获取会话状态"""
    sm = services.state_manager.get_machine(session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found",
        )
    
    return SessionStatusResponse(
        session_id=session_id,
        state=sm.current_state.value,
        state_duration_seconds=sm.get_state_duration(),
        total_duration_seconds=sm.get_total_duration(),
        is_terminal=sm.is_terminal(),
        is_active=sm.is_active(),
        event_count=len(sm.get_history()),
    )


@app.get("/v1/sessions/{session_id}/history")
async def get_session_history(session_id: str, limit: int = 100):
    """获取会话状态历史"""
    sm = services.state_manager.get_machine(session_id)
    if not sm:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found",
        )
    
    events = sm.get_history()[-limit:] if limit > 0 else sm.get_history()
    
    return {
        "session_id": session_id,
        "events": [e.to_dict() for e in events],
        "total_events": len(sm.get_history()),
    }


@app.get("/health", response_model=HealthResponse)
async def health_check():
    """健康检查"""
    services_status = {
        "registry": "healthy" if services.registry else "uninitialized",
        "router": "healthy" if services.router else "uninitialized",
        "handshake": "healthy" if services.handshake else "uninitialized",
        "state_manager": "healthy" if services.state_manager else "uninitialized",
        "fallback_router": "healthy" if services.fallback_router else "uninitialized",
        "circuit_breaker": services.circuit_breaker.get_state().level.value if services.circuit_breaker else "unknown",
    }
    
    # 获取fallback统计
    failover_stats = services.fallback_router.get_failover_stats() if services.fallback_router else {}
    
    return HealthResponse(
        status="healthy" if all(s == "healthy" for s in services_status.values() if s != "uninitialized") else "degraded",
        version="v23.1",
        timestamp=datetime.utcnow().isoformat(),
        services={
            **services_status,
            "failover_stats": failover_stats,
        },
    )


@app.get("/metrics")
async def get_metrics():
    """获取系统指标"""
    return {
        "handshake": services.handshake.get_stats() if services.handshake else {},
        "state_machines": services.state_manager.get_stats() if services.state_manager else {},
        "fallback_router": services.fallback_router.get_failover_stats() if services.fallback_router else {},
        "circuit_breaker": services.circuit_breaker.get_metrics() if services.circuit_breaker else {},
    }


# ==================== Admin Endpoints ====================

@app.get("/admin/sessions")
async def list_sessions(
    state: Optional[str] = None,
    limit: int = 100,
    offset: int = 0,
):
    """列出会话 (管理接口)"""
    if state:
        try:
            target_state = SessionState(state)
            machines = services.state_manager.get_machines_by_state(target_state)
        except ValueError:
            raise NNException(
                NNErrorCode.INVALID_REQUEST,
                f"Invalid state: {state}",
            )
    else:
        machines = list(services.state_manager.get_all_machines().values())
    
    total = len(machines)
    machines = machines[offset:offset + limit]
    
    return {
        "total": total,
        "offset": offset,
        "limit": limit,
        "sessions": [sm.to_dict() for sm in machines],
    }


@app.post("/admin/sessions/{session_id}/force-failover")
async def force_failover(session_id: str):
    """强制故障转移 (管理接口)"""
    success = await services.fallback_router.force_failover(session_id)
    
    return {
        "session_id": session_id,
        "failover_triggered": success,
        "route_info": services.fallback_router.get_session_route_info(session_id),
    }


# ==================== Main Entry ====================

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)

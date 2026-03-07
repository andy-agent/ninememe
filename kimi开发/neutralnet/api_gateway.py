"""
NeutralNet API Gateway
核心API: discover, handshake, invoke, close, settle, ledger, appeals, audit
"""

from fastapi import FastAPI, HTTPException, Depends, BackgroundTasks
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from datetime import datetime
import structlog

from control_plane.registry import EndpointRegistry, RegisterRequest
from control_plane.routing import TieredRouter, RoutingRequest
from control_plane.economic_handshake import EconomicHandshake, HandshakeRequest
from control_plane.state_machine import SessionStateMachine, SessionState
from control_plane.models import EndpointTier, SessionStateDB
from control_plane.error_codes import NNException, NNErrorCode
from economic_plane.ledger.ledger import Ledger
from data_plane.sha.sha_runtime import SHARuntime
from ops_plane.observability.circuit_breaker import CircuitBreaker, ThresholdConfig
from control_plane.appeal_system import AppealSystem, AppealReason

logger = structlog.get_logger()

# Pydantic Models
class DiscoverRequest(BaseModel):
    needs_residential: bool = False
    needs_sha: bool = False
    target_region: Optional[str] = None
    model_family: Optional[str] = None
    latency_budget_ms: int = 800
    budget_nc: float = Field(..., gt=0)

class DiscoverResponse(BaseModel):
    session_id: str
    primary_endpoint: Dict[str, Any]
    fallback_endpoint: Optional[Dict[str, Any]]
    tier: str
    estimated_latency_ms: int
    estimated_cost_nc: float

class HandshakeRequestAPI(BaseModel):
    session_id: str
    client_id: str
    budget_nc: float
    budget_signature: str
    prepay_nc: float
    stake_neut: float = 0.0
    reputation_score: float = 1.0

class HandshakeResponseAPI(BaseModel):
    approved: bool
    quota: float
    challenge_type: str
    challenge_params: Dict[str, Any]

class InvokeRequest(BaseModel):
    messages: List[Dict[str, str]]
    model: str
    temperature: float = 0.7
    max_tokens: Optional[int] = None

class InvokeResponse(BaseModel):
    id: str
    content: str
    usage: Dict[str, int]
    latency_ms: int

class CloseRequest(BaseModel):
    session_id: str
    reason: Optional[str] = None

class LedgerQueryResponse(BaseModel):
    entries: List[Dict[str, Any]]
    total: float
    pending: float
    settled: float

class AppealCreateRequest(BaseModel):
    session_id: str
    client_id: str
    host_id: str
    reason: str
    description: str
    evidence: Optional[Dict[str, Any]] = None

# Create FastAPI app
app = FastAPI(
    title="NeutralNet API",
    description="跨主权区AI服务基础设施",
    version="v23.0"
)

# Global services (initialized on startup)
registry: EndpointRegistry = None
router: TieredRouter = None
handshake: EconomicHandshake = None
ledger: Ledger = None
sha_runtime: SHARuntime = None
circuit_breaker: CircuitBreaker = None
appeal_system: AppealSystem = None
sessions: Dict[str, SessionStateMachine] = {}

@app.on_event("startup")
async def startup():
    """初始化服务"""
    global registry, router, handshake, ledger, sha_runtime, circuit_breaker, appeal_system

    registry = EndpointRegistry()
    router = TieredRouter()
    handshake = EconomicHandshake()
    ledger = Ledger()
    sha_runtime = SHARuntime()
    circuit_breaker = CircuitBreaker("main", ThresholdConfig())
    appeal_system = AppealSystem()

    logger.info("api_gateway_started")

@app.exception_handler(NNException)
async def nn_exception_handler(request, exc: NNException):
    """处理NN异常"""
    return JSONResponse(
        status_code=400 if exc.code.value.startswith("NN-4") else 500,
        content={
            "error_code": exc.code.value,
            "message": exc.message,
            "details": exc.details
        }
    )

# API Endpoints

@app.post("/v1/sessions/discover", response_model=DiscoverResponse)
async def discover(request: DiscoverRequest):
    """发现端点并创建会话"""
    # 1. 发现可用节点
    hosts = await registry.discover(
        region=request.target_region,
        tier=None,  # 由router决定
        model_family=request.model_family
    )

    # 2. 执行路由
    routing_request = RoutingRequest(
        needs_residential=request.needs_residential,
        needs_sha=request.needs_sha,
        target_region=request.target_region,
        model_family=request.model_family,
        latency_budget_ms=request.latency_budget_ms,
        budget_nc=request.budget_nc
    )

    route = await router.route(routing_request, hosts)

    # 3. 创建会话状态机
    import uuid
    session_id = str(uuid.uuid4())
    session = SessionStateMachine(session_id)
    session.transition(SessionState.DISCOVERED, "discover_api")
    sessions[session_id] = session

    return DiscoverResponse(
        session_id=session_id,
        primary_endpoint={
            "id": route.primary.id,
            "name": route.primary.name,
            "region": route.primary.region,
            "tier": route.primary.tier.value
        },
        fallback_endpoint={
            "id": route.fallback.id,
            "name": route.fallback.name,
            "region": route.fallback.region,
            "tier": route.fallback.tier.value
        } if route.fallback else None,
        tier=route.tier.value,
        estimated_latency_ms=route.estimated_latency_ms,
        estimated_cost_nc=route.estimated_cost_nc
    )

@app.post("/v1/sessions/handshake", response_model=HandshakeResponseAPI)
async def handshake_api(request: HandshakeRequestAPI):
    """执行经济握手"""
    # 检查会话
    if request.session_id not in sessions:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {request.session_id} not found"
        )

    session = sessions[request.session_id]
    session.transition(SessionState.HANDSHAKE_PENDING, "handshake_api")

    # 执行握手
    handshake_request = HandshakeRequest(
        client_id=request.client_id,
        budget_nc=request.budget_nc,
        budget_signature=request.budget_signature,
        prepay_nc=request.prepay_nc,
        stake_neut=request.stake_neut,
        reputation_score=request.reputation_score
    )

    result = await handshake.handshake(handshake_request)

    if result.approved:
        session.transition(SessionState.ESTABLISHED, "handshake_approved")

    return HandshakeResponseAPI(
        approved=result.approved,
        quota=result.quota,
        challenge_type=result.challenge_type.value,
        challenge_params=result.challenge_params
    )

@app.post("/v1/sessions/{session_id}/invoke", response_model=InvokeResponse)
async def invoke(session_id: str, request: InvokeRequest):
    """执行调用"""
    # 检查熔断
    if not await circuit_breaker.allow_request():
        raise NNException(
            NNErrorCode.CIRCUIT_BREAKER_OPEN,
            "Circuit breaker is open"
        )

    # 检查会话
    if session_id not in sessions:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found"
        )

    session = sessions[session_id]

    # 检查状态
    if session.current_state not in [SessionState.ESTABLISHED, SessionState.RUNNING]:
        raise NNException(
            NNErrorCode.HANDSHAKE_REQUIRED,
            f"Session not in runnable state: {session.current_state}"
        )

    # 转移到RUNNING状态
    if session.current_state == SessionState.ESTABLISHED:
        session.transition(SessionState.RUNNING, "invoke_api")

    # 执行调用
    start = datetime.utcnow()
    try:
        # 这里应该调用SHA Runtime
        response = InvokeResponse(
            id="mock-id",
            content="Mock response",
            usage={"prompt_tokens": 10, "completion_tokens": 20, "total_tokens": 30},
            latency_ms=100
        )

        # 记录成功
        await circuit_breaker.record_request(100, True)

        return response
    except Exception as e:
        # 记录失败
        await circuit_breaker.record_request(0, False)
        raise

@app.post("/v1/sessions/{session_id}/close")
async def close_session(session_id: str, request: CloseRequest):
    """关闭会话"""
    if session_id not in sessions:
        raise NNException(
            NNErrorCode.SESSION_NOT_FOUND,
            f"Session {session_id} not found"
        )

    session = sessions[session_id]
    session.transition(SessionState.SETTLING, "close_api")
    session.transition(SessionState.CLOSED, "settlement_complete")

    return {"status": "closed", "session_id": session_id}

@app.get("/v1/ledger/{client_id}", response_model=LedgerQueryResponse)
async def query_ledger(client_id: str):
    """查询账本"""
    # 这里应该查询数据库
    return LedgerQueryResponse(
        entries=[],
        total=0.0,
        pending=0.0,
        settled=0.0
    )

@app.post("/v1/appeals")
async def create_appeal(request: AppealCreateRequest):
    """创建申诉"""
    case = await appeal_system.create_case(
        session_id=request.session_id,
        client_id=request.client_id,
        host_id=request.host_id,
        reason=AppealReason.SERVICE_UNAVAILABLE,
        description=request.description,
        evidence=request.evidence
    )

    return {
        "case_id": case.id,
        "status": case.status.value,
        "sla_deadline": case.sla_deadline.isoformat()
    }

@app.get("/health")
async def health_check():
    """健康检查"""
    return {
        "status": "healthy",
        "circuit_state": circuit_breaker.get_state().level.value if circuit_breaker else "unknown"
    }

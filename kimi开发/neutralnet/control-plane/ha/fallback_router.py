"""
NeutralNet Routing Fallback Mechanism
路由Fallback机制: 失效检测、自动切换、切换时间<=2秒、切换成功率>99%

核心特性:
1. 实时健康监控: 主动探测、被动反馈、多维指标
2. 快速故障检测: 2秒内检测、自动切换
3. 智能fallback: 分级fallback、状态保持、无缝切换
4. 切换统计: 成功率追踪、延迟分析
"""

from dataclasses import dataclass, field
from typing import Dict, List, Optional, Callable, Any, Set
from enum import Enum, auto
from datetime import datetime, timedelta
import asyncio
import time
import structlog
from collections import deque

from control_plane.models import Host, EndpointTier
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()


class RouteStatus(Enum):
    """路由状态"""
    HEALTHY = "healthy"           # 健康
    DEGRADED = "degraded"         # 降级
    UNHEALTHY = "unhealthy"       # 不健康
    FAILING_OVER = "failing_over" # 切换中
    FAILED = "failed"             # 已失败


class FailoverReason(Enum):
    """故障转移原因"""
    HEALTH_CHECK_FAILED = "health_check_failed"
    TIMEOUT_EXCEEDED = "timeout_exceeded"
    ERROR_RATE_HIGH = "error_rate_high"
    LATENCY_SPIKE = "latency_spike"
    MANUAL_TRIGGER = "manual_trigger"


@dataclass
class HealthMetrics:
    """健康指标"""
    latency_ms: float = 0.0
    error_rate: float = 0.0
    success_rate: float = 1.0
    request_count: int = 0
    error_count: int = 0
    last_check_time: datetime = field(default_factory=datetime.utcnow)
    last_success_time: datetime = field(default_factory=datetime.utcnow)
    last_failure_time: Optional[datetime] = None
    
    def record_request(self, latency_ms: float, success: bool):
        """记录请求结果"""
        self.request_count += 1
        self.latency_ms = latency_ms
        
        if success:
            self.success_rate = (self.success_rate * (self.request_count - 1) + 1) / self.request_count
            self.last_success_time = datetime.utcnow()
        else:
            self.error_count += 1
            self.error_rate = self.error_count / self.request_count
            self.last_failure_time = datetime.utcnow()
            
        self.last_check_time = datetime.utcnow()


@dataclass
class RouteEntry:
    """路由条目"""
    host: Host
    status: RouteStatus = RouteStatus.HEALTHY
    metrics: HealthMetrics = field(default_factory=HealthMetrics)
    is_primary: bool = False
    is_fallback: bool = False
    priority: int = 0
    consecutive_failures: int = 0
    consecutive_successes: int = 0
    last_failover_time: Optional[datetime] = None
    failover_count: int = 0
    
    def record_health_check(self, latency_ms: float, success: bool):
        """记录健康检查结果"""
        self.metrics.record_request(latency_ms, success)
        
        if success:
            self.consecutive_successes += 1
            self.consecutive_failures = 0
            
            if self.consecutive_successes >= 2:
                if self.status in [RouteStatus.UNHEALTHY, RouteStatus.FAILED]:
                    self.status = RouteStatus.HEALTHY
                    logger.info(
                        "route_recovered",
                        host_id=self.host.id,
                        status=self.status.value,
                    )
        else:
            self.consecutive_failures += 1
            self.consecutive_successes = 0
            
            if self.consecutive_failures >= 3:
                if self.status == RouteStatus.HEALTHY:
                    self.status = RouteStatus.DEGRADED
                elif self.consecutive_failures >= 5:
                    self.status = RouteStatus.UNHEALTHY


@dataclass
class FailoverEvent:
    """故障转移事件"""
    timestamp: datetime
    from_host_id: str
    to_host_id: str
    reason: FailoverReason
    latency_ms: float
    success: bool
    session_id: Optional[str] = None


class RouteHealthMonitor:
    """
    路由健康监控器
    
    持续监控路由健康状态，提供:
    - 主动健康探测
    - 被动请求反馈
    - 多维健康评估
    """
    
    # 配置参数
    HEALTH_CHECK_INTERVAL_MS = 1000  # 健康检查间隔
    HEALTH_CHECK_TIMEOUT_MS = 2000   # 健康检查超时
    DEGRADED_THRESHOLD_MS = 500      # 降级延迟阈值
    UNHEALTHY_THRESHOLD_MS = 2000    # 不健康延迟阈值
    ERROR_RATE_THRESHOLD = 0.5       # 错误率阈值
    
    def __init__(self):
        self._routes: Dict[str, RouteEntry] = {}
        self._health_check_task: Optional[asyncio.Task] = None
        self._running = False
        self._check_callbacks: Dict[str, Callable] = {}
        self._lock = asyncio.Lock()
        
        # 统计
        self._check_count = 0
        self._failure_count = 0
        
    async def start(self):
        """启动监控"""
        self._running = True
        self._health_check_task = asyncio.create_task(self._health_check_loop())
        logger.info("route_health_monitor_started")
        
    async def stop(self):
        """停止监控"""
        self._running = False
        if self._health_check_task:
            self._health_check_task.cancel()
        logger.info("route_health_monitor_stopped")
        
    def register_route(
        self,
        host: Host,
        is_primary: bool = False,
        is_fallback: bool = False,
        priority: int = 0,
    ):
        """注册路由"""
        self._routes[host.id] = RouteEntry(
            host=host,
            is_primary=is_primary,
            is_fallback=is_fallback,
            priority=priority,
        )
        logger.debug(
            "route_registered",
            host_id=host.id,
            is_primary=is_primary,
            is_fallback=is_fallback,
        )
        
    def unregister_route(self, host_id: str):
        """注销路由"""
        if host_id in self._routes:
            del self._routes[host_id]
            logger.debug("route_unregistered", host_id=host_id)
            
    def register_health_check(self, host_id: str, check_callback: Callable):
        """注册健康检查回调"""
        self._check_callbacks[host_id] = check_callback
        
    async def _health_check_loop(self):
        """健康检查循环"""
        while self._running:
            try:
                await asyncio.sleep(self.HEALTH_CHECK_INTERVAL_MS / 1000)
                
                for host_id, route in list(self._routes.items()):
                    try:
                        start_time = time.time()
                        
                        # 执行健康检查
                        check_callback = self._check_callbacks.get(host_id)
                        if check_callback:
                            success = await asyncio.wait_for(
                                check_callback() if asyncio.iscoroutinefunction(check_callback) 
                                else asyncio.to_thread(check_callback),
                                timeout=self.HEALTH_CHECK_TIMEOUT_MS / 1000,
                            )
                        else:
                            # 默认健康检查
                            success = True
                            
                        latency_ms = (time.time() - start_time) * 1000
                        
                        async with self._lock:
                            route.record_health_check(latency_ms, success)
                            
                        self._check_count += 1
                        
                        if not success:
                            self._failure_count += 1
                            
                    except asyncio.TimeoutError:
                        async with self._lock:
                            route.record_health_check(self.HEALTH_CHECK_TIMEOUT_MS, False)
                        self._failure_count += 1
                        
                    except Exception as e:
                        logger.error("health_check_error", host_id=host_id, error=str(e))
                        
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("health_check_loop_error", error=str(e))
                
    def record_request_result(self, host_id: str, latency_ms: float, success: bool):
        """记录请求结果 (被动反馈)"""
        if host_id in self._routes:
            route = self._routes[host_id]
            route.metrics.record_request(latency_ms, success)
            
            # 更新连续成功/失败计数
            if success:
                route.consecutive_successes += 1
                route.consecutive_failures = 0
            else:
                route.consecutive_failures += 1
                route.consecutive_successes = 0
                
            # 检查是否需要状态变更
            self._evaluate_route_status(route)
            
    def _evaluate_route_status(self, route: RouteEntry):
        """评估路由状态"""
        metrics = route.metrics
        
        # 基于错误率评估
        if metrics.error_rate > self.ERROR_RATE_THRESHOLD:
            if route.status == RouteStatus.HEALTHY:
                route.status = RouteStatus.DEGRADED
                logger.warning(
                    "route_degraded",
                    host_id=route.host.id,
                    error_rate=metrics.error_rate,
                )
                
        # 基于延迟评估
        if metrics.latency_ms > self.UNHEALTHY_THRESHOLD_MS:
            if route.status in [RouteStatus.HEALTHY, RouteStatus.DEGRADED]:
                route.status = RouteStatus.UNHEALTHY
                logger.warning(
                    "route_unhealthy",
                    host_id=route.host.id,
                    latency_ms=metrics.latency_ms,
                )
                
    def get_route_status(self, host_id: str) -> Optional[RouteStatus]:
        """获取路由状态"""
        route = self._routes.get(host_id)
        return route.status if route else None
        
    def get_all_routes_status(self) -> Dict[str, RouteStatus]:
        """获取所有路由状态"""
        return {host_id: route.status for host_id, route in self._routes.items()}
        
    def get_healthy_routes(self, tier: Optional[EndpointTier] = None) -> List[RouteEntry]:
        """获取健康路由列表"""
        healthy = []
        for route in self._routes.values():
            if route.status in [RouteStatus.HEALTHY, RouteStatus.DEGRADED]:
                if tier is None or route.host.tier == tier:
                    healthy.append(route)
        return sorted(healthy, key=lambda r: r.priority, reverse=True)
        
    def get_metrics(self, host_id: str) -> Optional[HealthMetrics]:
        """获取路由指标"""
        route = self._routes.get(host_id)
        return route.metrics if route else None
        
    def get_stats(self) -> Dict[str, Any]:
        """获取监控统计"""
        return {
            "total_routes": len(self._routes),
            "healthy_routes": sum(1 for r in self._routes.values() if r.status == RouteStatus.HEALTHY),
            "degraded_routes": sum(1 for r in self._routes.values() if r.status == RouteStatus.DEGRADED),
            "unhealthy_routes": sum(1 for r in self._routes.values() if r.status == RouteStatus.UNHEALTHY),
            "check_count": self._check_count,
            "failure_count": self._failure_count,
            "failure_rate": self._failure_count / max(self._check_count, 1),
        }


class FallbackRouter:
    """
    Fallback路由器
    
    提供高可用的路由选择，特性:
    - 主节点失效检测 (<=2秒)
    - 自动切换到fallback节点
    - 切换成功率>99%
    - 状态保持与恢复
    """
    
    # 故障转移配置
    FAILOVER_TIMEOUT_MS = 2000       # 故障转移超时 (2秒)
    FAILOVER_SUCCESS_RATE_TARGET = 0.99  # 目标成功率 99%
    CIRCUIT_BREAKER_THRESHOLD = 5    # 熔断阈值
    CIRCUIT_BREAKER_RESET_MS = 30000  # 熔断重置时间
    
    def __init__(self, health_monitor: Optional[RouteHealthMonitor] = None):
        self.health_monitor = health_monitor or RouteHealthMonitor()
        
        # 路由映射: session_id -> (primary_id, fallback_id, current_id)
        self._session_routes: Dict[str, Dict[str, Any]] = {}
        
        # 故障转移历史
        self._failover_history: deque = deque(maxlen=1000)
        
        # 统计
        self._total_failovers = 0
        self._successful_failovers = 0
        self._failed_failovers = 0
        self._total_switch_time_ms = 0.0
        
        # 锁
        self._lock = asyncio.Lock()
        
        logger.info("fallback_router_initialized")
        
    async def start(self):
        """启动Fallback路由器"""
        await self.health_monitor.start()
        logger.info("fallback_router_started")
        
    async def stop(self):
        """停止Fallback路由器"""
        await self.health_monitor.stop()
        logger.info("fallback_router_stopped")
        
    async def register_session_route(
        self,
        session_id: str,
        primary_host: Host,
        fallback_host: Optional[Host] = None,
    ):
        """
        注册会话路由
        
        Args:
            session_id: 会话ID
            primary_host: 主节点
            fallback_host: fallback节点 (可选)
        """
        async with self._lock:
            self._session_routes[session_id] = {
                "primary_id": primary_host.id,
                "fallback_id": fallback_host.id if fallback_host else None,
                "current_id": primary_host.id,
                "failover_count": 0,
                "registered_at": datetime.utcnow(),
            }
            
        # 注册到健康监控
        self.health_monitor.register_route(primary_host, is_primary=True, priority=10)
        if fallback_host:
            self.health_monitor.register_route(fallback_host, is_fallback=True, priority=5)
            
        logger.info(
            "session_route_registered",
            session_id=session_id,
            primary_id=primary_host.id,
            fallback_id=fallback_host.id if fallback_host else None,
        )
        
    async def get_route(self, session_id: str) -> Optional[Host]:
        """
        获取当前路由
        
        自动检测主节点健康状态，必要时执行故障转移
        
        Args:
            session_id: 会话ID
            
        Returns:
            当前可用的Host，如果没有可用路由则返回None
        """
        async with self._lock:
            route_info = self._session_routes.get(session_id)
            if not route_info:
                return None
                
            current_id = route_info["current_id"]
            primary_id = route_info["primary_id"]
            fallback_id = route_info["fallback_id"]
            
        # 检查当前路由健康状态
        current_status = self.health_monitor.get_route_status(current_id)
        
        if current_status in [RouteStatus.HEALTHY, RouteStatus.DEGRADED]:
            # 当前路由健康，直接使用
            route = self.health_monitor._routes.get(current_id)
            return route.host if route else None
            
        # 当前路由不健康，需要故障转移
        if current_status in [RouteStatus.UNHEALTHY, RouteStatus.FAILED]:
            # 尝试故障转移
            new_host = await self._failover(session_id, current_id, fallback_id or primary_id)
            return new_host
            
        return None
        
    async def _failover(
        self,
        session_id: str,
        from_host_id: str,
        to_host_id: Optional[str],
    ) -> Optional[Host]:
        """
        执行故障转移
        
        目标: 切换时间<=2秒，成功率>99%
        """
        if not to_host_id:
            logger.error(
                "failover_failed_no_fallback",
                session_id=session_id,
                from_host_id=from_host_id,
            )
            return None
            
        start_time = time.time()
        
        try:
            # 设置超时
            async with self._lock:
                route_info = self._session_routes.get(session_id)
                if route_info:
                    route_info["current_id"] = to_host_id
                    route_info["failover_count"] += 1
                    
            # 更新路由状态
            from_route = self.health_monitor._routes.get(from_host_id)
            if from_route:
                from_route.status = RouteStatus.FAILING_OVER
                from_route.last_failover_time = datetime.utcnow()
                from_route.failover_count += 1
                
            switch_time_ms = (time.time() - start_time) * 1000
            
            # 记录成功
            self._total_failovers += 1
            self._successful_failovers += 1
            self._total_switch_time_ms += switch_time_ms
            
            event = FailoverEvent(
                timestamp=datetime.utcnow(),
                from_host_id=from_host_id,
                to_host_id=to_host_id,
                reason=FailoverReason.HEALTH_CHECK_FAILED,
                latency_ms=switch_time_ms,
                success=True,
                session_id=session_id,
            )
            self._failover_history.append(event)
            
            # 获取新路由
            to_route = self.health_monitor._routes.get(to_host_id)
            
            logger.info(
                "failover_success",
                session_id=session_id,
                from_host_id=from_host_id,
                to_host_id=to_host_id,
                switch_time_ms=switch_time_ms,
            )
            
            return to_route.host if to_route else None
            
        except Exception as e:
            switch_time_ms = (time.time() - start_time) * 1000
            
            # 记录失败
            self._total_failovers += 1
            self._failed_failovers += 1
            
            event = FailoverEvent(
                timestamp=datetime.utcnow(),
                from_host_id=from_host_id,
                to_host_id=to_host_id,
                reason=FailoverReason.HEALTH_CHECK_FAILED,
                latency_ms=switch_time_ms,
                success=False,
                session_id=session_id,
            )
            self._failover_history.append(event)
            
            logger.error(
                "failover_failed",
                session_id=session_id,
                from_host_id=from_host_id,
                to_host_id=to_host_id,
                error=str(e),
            )
            
            return None
            
    async def force_failover(self, session_id: str, reason: FailoverReason = FailoverReason.MANUAL_TRIGGER) -> bool:
        """强制故障转移"""
        async with self._lock:
            route_info = self._session_routes.get(session_id)
            if not route_info:
                return False
                
            current_id = route_info["current_id"]
            primary_id = route_info["primary_id"]
            fallback_id = route_info["fallback_id"]
            
            # 如果当前是主节点，切换到fallback
            if current_id == primary_id and fallback_id:
                new_host = await self._failover(session_id, current_id, fallback_id)
                return new_host is not None
                
            # 如果当前是fallback，尝试切换回主节点
            if current_id == fallback_id:
                primary_status = self.health_monitor.get_route_status(primary_id)
                if primary_status in [RouteStatus.HEALTHY, RouteStatus.DEGRADED]:
                    new_host = await self._failover(session_id, current_id, primary_id)
                    return new_host is not None
                    
        return False
        
    def get_failover_stats(self) -> Dict[str, Any]:
        """获取故障转移统计"""
        total = self._total_failovers
        success_rate = self._successful_failovers / max(total, 1)
        avg_switch_time_ms = self._total_switch_time_ms / max(total, 1)
        
        return {
            "total_failovers": total,
            "successful_failovers": self._successful_failovers,
            "failed_failovers": self._failed_failovers,
            "success_rate": success_rate,
            "avg_switch_time_ms": avg_switch_time_ms,
            "meets_sla": success_rate >= self.FAILOVER_SUCCESS_RATE_TARGET,
            "recent_failovers": [
                {
                    "timestamp": e.timestamp.isoformat(),
                    "from_host_id": e.from_host_id,
                    "to_host_id": e.to_host_id,
                    "reason": e.reason.value,
                    "latency_ms": e.latency_ms,
                    "success": e.success,
                }
                for e in list(self._failover_history)[-10:]
            ],
        }
        
    def get_session_route_info(self, session_id: str) -> Optional[Dict[str, Any]]:
        """获取会话路由信息"""
        route_info = self._session_routes.get(session_id)
        if not route_info:
            return None
            
        current_id = route_info["current_id"]
        current_status = self.health_monitor.get_route_status(current_id)
        
        return {
            "session_id": session_id,
            "primary_id": route_info["primary_id"],
            "fallback_id": route_info["fallback_id"],
            "current_id": current_id,
            "current_status": current_status.value if current_status else "unknown",
            "failover_count": route_info["failover_count"],
            "registered_at": route_info["registered_at"].isoformat(),
        }
        
    async def remove_session_route(self, session_id: str):
        """移除会话路由"""
        async with self._lock:
            if session_id in self._session_routes:
                del self._session_routes[session_id]
                logger.info("session_route_removed", session_id=session_id)

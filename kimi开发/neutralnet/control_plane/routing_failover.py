"""
NeutralNet Enhanced Routing with Failover
增强路由: 自动故障检测与failover
"""

import asyncio
import time
from typing import Dict, Optional
from datetime import datetime
from control_plane.routing import TieredRouter, RoutingRequest, RoutingResponse
from control_plane.models import Host
from control_plane.error_codes import NNException, NNErrorCode
import structlog

logger = structlog.get_logger()

class FailoverRouter(TieredRouter):
    """支持failover的路由器"""

    FAILOVER_TIMEOUT_MS = 2000  # 2秒超时触发failover

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._health_checks: Dict[str, dict] = {}
        self._active_routes: Dict[str, RoutingResponse] = {}

    async def route_with_failover(
        self, 
        request: RoutingRequest, 
        available_hosts: list,
        session_id: str
    ) -> RoutingResponse:
        """带failover的路由"""
        # 获取主路由
        route = await self.route(request, available_hosts)

        # 存储活跃路由
        self._active_routes[session_id] = route

        # 启动健康检查
        asyncio.create_task(self._health_check_loop(session_id, route))

        return route

    async def _health_check_loop(self, session_id: str, route: RoutingResponse):
        """健康检查循环"""
        while session_id in self._active_routes:
            try:
                # 检查primary节点
                is_healthy = await self._check_endpoint_health(route.primary)

                if not is_healthy:
                    logger.warning(
                        "primary_unhealthy",
                        session_id=session_id,
                        primary_id=route.primary.id
                    )

                    # 触发failover
                    if route.fallback:
                        await self._execute_failover(session_id, route)

                await asyncio.sleep(1)  # 每秒检查一次
            except Exception as e:
                logger.error("health_check_error", error=str(e))
                await asyncio.sleep(1)

    async def _check_endpoint_health(self, endpoint: Host) -> bool:
        """检查端点健康状态"""
        # 简化实现: 检查最后心跳时间
        if not endpoint.last_heartbeat:
            return False

        elapsed = (datetime.utcnow() - endpoint.last_heartbeat).total_seconds()
        return elapsed < 30  # 30秒内有心跳视为健康

    async def _execute_failover(self, session_id: str, route: RoutingResponse):
        """执行failover"""
        if not route.fallback:
            logger.error("failover_failed_no_fallback", session_id=session_id)
            return

        logger.info(
            "executing_failover",
            session_id=session_id,
            from_endpoint=route.primary.id,
            to_endpoint=route.fallback.id
        )

        # 更新活跃路由
        new_route = RoutingResponse(
            primary=route.fallback,
            fallback=None,  # 使用fallback后不再有次级fallback
            tier=route.tier,
            estimated_latency_ms=route.fallback.p95_latency_ms,
            estimated_cost_nc=route.estimated_cost_nc
        )

        self._active_routes[session_id] = new_route

        logger.info("failover_completed", session_id=session_id)

    async def get_route(self, session_id: str) -> Optional[RoutingResponse]:
        """获取当前路由"""
        return self._active_routes.get(session_id)

    async def remove_route(self, session_id: str):
        """移除路由"""
        if session_id in self._active_routes:
            del self._active_routes[session_id]

    async def get_failover_stats(self) -> Dict:
        """获取failover统计"""
        return {
            "active_routes": len(self._active_routes),
            "health_checks": len(self._health_checks)
        }

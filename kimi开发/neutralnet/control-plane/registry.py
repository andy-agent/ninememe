"""
NeutralNet Endpoint Registry
节点注册与发现: register/update/heartbeat/query
"""

from typing import List, Optional, Dict, Any
from dataclasses import dataclass, field
from datetime import datetime, timedelta
import asyncio
import structlog
from control_plane.models import Host, EndpointType, EndpointTier
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()

@dataclass
class RegisterRequest:
    """注册请求"""
    name: str
    type: EndpointType
    tier: EndpointTier
    region: str
    model_family: str
    pricing: Dict[str, float]
    sla: Dict[str, Any]
    capabilities: Dict[str, Any] = field(default_factory=dict)

@dataclass
class RegisterResponse:
    """注册响应"""
    host_id: str
    registered_at: datetime

class EndpointRegistry:
    """端点注册中心"""

    HEARTBEAT_TIMEOUT_SECONDS = 30
    DEGRADED_THRESHOLD_SECONDS = 60

    def __init__(self):
        self._hosts: Dict[str, Host] = {}
        self._heartbeats: Dict[str, datetime] = {}
        self._lock = asyncio.Lock()

    async def register(self, request: RegisterRequest) -> RegisterResponse:
        """注册新节点"""
        import uuid

        host_id = str(uuid.uuid4())
        host = Host(
            id=host_id,
            name=request.name,
            type=request.type,
            tier=request.tier,
            region=request.region,
            model_family=request.model_family,
            seat_fee_nc=request.pricing.get("seat_fee_nc", 0.0),
            per_call_nc=request.pricing.get("per_call_nc", 0.0),
            per_token_nc=request.pricing.get("per_token_nc", 0.0),
            availability=request.sla.get("availability", 0.99),
            p95_latency_ms=request.sla.get("p95_latency_ms", 200),
            appeal_success_rate=request.sla.get("appeal_success_rate", 0.95),
            capabilities=request.capabilities,
            last_heartbeat=datetime.utcnow()
        )

        async with self._lock:
            self._hosts[host_id] = host
            self._heartbeats[host_id] = datetime.utcnow()

        logger.info(
            "host_registered",
            host_id=host_id,
            name=request.name,
            tier=request.tier.value
        )

        return RegisterResponse(
            host_id=host_id,
            registered_at=datetime.utcnow()
        )

    async def heartbeat(self, host_id: str) -> bool:
        """更新节点心跳"""
        async with self._lock:
            if host_id not in self._hosts:
                return False

            self._heartbeats[host_id] = datetime.utcnow()
            self._hosts[host_id].is_healthy = True
            self._hosts[host_id].last_heartbeat = datetime.utcnow()

        return True

    async def discover(
        self,
        region: Optional[str] = None,
        tier: Optional[EndpointTier] = None,
        model_family: Optional[str] = None,
        healthy_only: bool = True
    ) -> List[Host]:
        """发现节点"""
        async with self._lock:
            results = []
            for host in self._hosts.values():
                if not host.is_active:
                    continue
                if healthy_only and not host.is_healthy:
                    continue
                if region and host.region != region:
                    continue
                if tier and host.tier != tier:
                    continue
                if model_family and host.model_family != model_family:
                    continue
                results.append(host)

            return results

    async def get_host(self, host_id: str) -> Optional[Host]:
        """获取节点信息"""
        return self._hosts.get(host_id)

    async def update_health_status(self):
        """更新节点健康状态（定时任务）"""
        now = datetime.utcnow()
        async with self._lock:
            for host_id, last_beat in self._heartbeats.items():
                elapsed = (now - last_beat).total_seconds()

                if elapsed > self.DEGRADED_THRESHOLD_SECONDS:
                    self._hosts[host_id].is_healthy = False
                    logger.warning(
                        "host_marked_unhealthy",
                        host_id=host_id,
                        elapsed_seconds=elapsed
                    )

    async def deregister(self, host_id: str) -> bool:
        """注销节点"""
        async with self._lock:
            if host_id in self._hosts:
                self._hosts[host_id].is_active = False
                logger.info("host_deregistered", host_id=host_id)
                return True
            return False

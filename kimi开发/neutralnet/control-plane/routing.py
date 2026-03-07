"""
NeutralNet Explicit Tiered Routing
显式分级路由: L0=Relay-only, L1=Shared Exit, L2=Dedicated Exit + SHA
"""

from dataclasses import dataclass
from typing import List, Optional, Tuple
from enum import Enum
import structlog
from control_plane.models import Host, EndpointTier

logger = structlog.get_logger()

class RoutingStrategy(Enum):
    LOWEST_LATENCY = "lowest_latency"
    LOWEST_COST = "lowest_cost"
    HIGHEST_REPUTATION = "highest_reputation"
    BALANCED = "balanced"

@dataclass
class RoutingRequest:
    """路由请求"""
    needs_residential: bool
    needs_sha: bool
    target_region: Optional[str] = None
    model_family: Optional[str] = None
    latency_budget_ms: int = 800
    budget_nc: float = 0.0

@dataclass  
class RoutingResponse:
    """路由响应"""
    primary: Host
    fallback: Optional[Host]
    tier: EndpointTier
    estimated_latency_ms: int
    estimated_cost_nc: float

class TieredRouter:
    """显式分级路由器"""

    def __init__(self, strategy: RoutingStrategy = RoutingStrategy.BALANCED):
        self.strategy = strategy

    def determine_tier(self, request: RoutingRequest) -> EndpointTier:
        """根据请求确定层级"""
        if request.needs_sha:
            return EndpointTier.L2
        elif request.needs_residential:
            return EndpointTier.L1
        else:
            return EndpointTier.L0

    def calculate_score(self, host: Host, request: RoutingRequest) -> float:
        """计算节点评分"""
        score = 0.0

        # 声誉分数 (0-1)
        score += (host.reputation_score or 0.0) * 0.3

        # 可用性 (0-1)
        score += (host.availability or 0.0) * 0.25

        # 延迟匹配度 (反转并归一化)
        if (host.p95_latency_ms or 0) > 0:
            latency_score = max(0, 1 - ((host.p95_latency_ms or 0) / request.latency_budget_ms))
            score += latency_score * 0.25

        # 成本匹配度
        estimated_cost = self._estimate_cost(host, request)
        if request.budget_nc > 0:
            cost_score = max(0, 1 - (estimated_cost / request.budget_nc))
            score += cost_score * 0.2

        return score

    def _estimate_cost(self, host: Host, request: RoutingRequest) -> float:
        """估算调用成本"""
        return (host.seat_fee_nc or 0.0) + (host.per_call_nc or 0.0)

    async def route(
        self, 
        request: RoutingRequest, 
        available_hosts: List[Host]
    ) -> RoutingResponse:
        """执行路由选择"""
        tier = self.determine_tier(request)

        # 过滤符合条件的节点
        candidates = [
            h for h in available_hosts
            if h.tier == tier
            and (h.is_active is not False)
            and (h.is_healthy is not False)
            and (not request.target_region or h.region == request.target_region)
            and (not request.model_family or h.model_family == request.model_family)
        ]

        if not candidates:
            logger.error("no_available_endpoints", tier=tier, request=request)
            from control_plane.error_codes import NNException, NNErrorCode
            raise NNException(
                NNErrorCode.ENDPOINT_NOT_FOUND,
                f"No available endpoints for tier {tier}"
            )

        # 按评分排序
        scored_candidates = [
            (host, self.calculate_score(host, request))
            for host in candidates
        ]
        scored_candidates.sort(key=lambda x: x[1], reverse=True)

        primary = scored_candidates[0][0]
        if len(scored_candidates) > 1:
            fallback = scored_candidates[1][0]
        else:
            # 仅有单一同层候选时，降级选择任意可用备用节点。
            fallback_pool = [
                h for h in available_hosts
                if h.id != primary.id
                and (h.is_active is not False)
                and (h.is_healthy is not False)
                and (not request.target_region or h.region == request.target_region)
                and (not request.model_family or h.model_family == request.model_family)
            ]
            fallback = fallback_pool[0] if fallback_pool else None

        logger.info(
            "route_selected",
            tier=tier,
            primary_id=primary.id,
            fallback_id=fallback.id if fallback else None
        )

        return RoutingResponse(
            primary=primary,
            fallback=fallback,
            tier=tier,
            estimated_latency_ms=primary.p95_latency_ms or request.latency_budget_ms,
            estimated_cost_nc=self._estimate_cost(primary, request)
        )

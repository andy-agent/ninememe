"""
Test Routing - TC-010~012
"""

import pytest
import asyncio
from control_plane.routing import TieredRouter, RoutingRequest, RoutingStrategy
from control_plane.models import Host, EndpointType, EndpointTier
from control_plane.error_codes import NNException, NNErrorCode

class TestRouting:
    """路由测试"""

    @pytest.fixture
    def sample_hosts(self):
        """创建测试用Host数据"""
        return [
            Host(
                id="host-1",
                name="relay-us-1",
                type=EndpointType.RELAY,
                tier=EndpointTier.L0,
                region="US",
                model_family="gpt",
                p95_latency_ms=100,
                reputation_score=0.95
            ),
            Host(
                id="host-2",
                name="exit-us-1",
                type=EndpointType.EXIT,
                tier=EndpointTier.L1,
                region="US",
                model_family="gpt",
                p95_latency_ms=150,
                reputation_score=0.90
            ),
            Host(
                id="host-3",
                name="sha-us-1",
                type=EndpointType.SHA_API,
                tier=EndpointTier.L2,
                region="US",
                model_family="gpt",
                p95_latency_ms=200,
                reputation_score=0.85
            ),
        ]

    @pytest.mark.asyncio
    async def test_l0_routing(self, sample_hosts):
        """TC-010: L0路由选择"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=False,
            needs_sha=False,
            target_region="US",
            model_family="gpt"
        )

        result = await router.route(request, sample_hosts)

        assert result.tier == EndpointTier.L0
        assert result.primary is not None

    @pytest.mark.asyncio
    async def test_l1_routing(self, sample_hosts):
        """TC-010: L1路由选择"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=True,
            needs_sha=False,
            target_region="US",
            model_family="gpt"
        )

        result = await router.route(request, sample_hosts)

        assert result.tier == EndpointTier.L1
        assert result.primary is not None

    @pytest.mark.asyncio
    async def test_l2_routing(self, sample_hosts):
        """TC-010: L2路由选择"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=True,
            needs_sha=True,
            target_region="US",
            model_family="gpt"
        )

        result = await router.route(request, sample_hosts)

        assert result.tier == EndpointTier.L2
        assert result.primary is not None

    @pytest.mark.asyncio
    async def test_fallback_selection(self, sample_hosts):
        """TC-011: fallback节点选择"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=False,
            needs_sha=False,
            target_region="US",
            model_family="gpt"
        )

        result = await router.route(request, sample_hosts)

        # 应该有fallback
        assert result.fallback is not None
        assert result.fallback.id != result.primary.id

    @pytest.mark.asyncio
    async def test_routing_score_calculation(self, sample_hosts):
        """TC-012: 路由评分计算"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=False,
            needs_sha=False,
            target_region="US",
            model_family="gpt",
            latency_budget_ms=800,
            budget_nc=100
        )

        # 计算评分
        scores = [
            (host, router.calculate_score(host, request))
            for host in sample_hosts
        ]

        # 按评分排序
        scores.sort(key=lambda x: x[1], reverse=True)

        # 验证评分在合理范围内
        for host, score in scores:
            assert 0 <= score <= 1

    @pytest.mark.asyncio
    async def test_no_available_endpoints(self):
        """TC-012: 无可用节点时抛出异常"""
        router = TieredRouter()

        request = RoutingRequest(
            needs_residential=False,
            needs_sha=False,
            target_region="EU",  # 没有EU节点
            model_family="gpt"
        )

        with pytest.raises(NNException) as exc_info:
            await router.route(request, [])

        assert exc_info.value.code == NNErrorCode.ENDPOINT_NOT_FOUND

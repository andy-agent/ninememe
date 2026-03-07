"""
Unit Tests for Routing Fallback Mechanism
路由Fallback机制单元测试: 失效检测、自动切换、切换时间<=2秒、成功率>99%
"""

import pytest
import asyncio
from datetime import datetime, timedelta
from typing import Optional

from control_plane.ha.fallback_router import (
    FallbackRouter,
    RouteHealthMonitor,
    RouteEntry,
    RouteStatus,
    FailoverReason,
    HealthMetrics,
)
from control_plane.models import Host, EndpointType, EndpointTier


class MockHost:
    """模拟Host"""
    
    def __init__(self, host_id: str, name: str, region: str = "us-east-1", tier: EndpointTier = EndpointTier.L1):
        self.id = host_id
        self.name = name
        self.type = EndpointType.EXIT
        self.tier = tier
        self.region = region
        self.model_family = "gpt-4"
        self.seat_fee_nc = 1.0
        self.per_call_nc = 0.1
        self.per_token_nc = 0.0001
        self.availability = 0.99
        self.p95_latency_ms = 200
        self.appeal_success_rate = 0.95
        self.is_active = True
        self.is_healthy = True
        self.reputation_score = 1.0
        self.stake_neut = 100.0
        self.capabilities = {}
        self.last_heartbeat = datetime.utcnow()


class TestHealthMetrics:
    """健康指标测试类"""
    
    def test_initial_state(self):
        """测试初始状态"""
        metrics = HealthMetrics()
        assert metrics.latency_ms == 0.0
        assert metrics.error_rate == 0.0
        assert metrics.success_rate == 1.0
        assert metrics.request_count == 0
        
    def test_record_success(self):
        """测试记录成功请求"""
        metrics = HealthMetrics()
        metrics.record_request(100, True)
        
        assert metrics.request_count == 1
        assert metrics.error_count == 0
        assert metrics.error_rate == 0.0
        assert metrics.success_rate == 1.0
        assert metrics.latency_ms == 100
        
    def test_record_failure(self):
        """测试记录失败请求"""
        metrics = HealthMetrics()
        metrics.record_request(0, False)
        
        assert metrics.request_count == 1
        assert metrics.error_count == 1
        assert metrics.error_rate == 1.0
        assert metrics.success_rate == 0.0
        
    def test_mixed_requests(self):
        """测试混合请求记录"""
        metrics = HealthMetrics()
        
        # 3次成功，2次失败
        metrics.record_request(100, True)
        metrics.record_request(150, True)
        metrics.record_request(200, False)
        metrics.record_request(120, True)
        metrics.record_request(0, False)
        
        assert metrics.request_count == 5
        assert metrics.error_count == 2
        assert metrics.error_rate == 0.4
        assert metrics.success_rate == 0.6


class TestRouteHealthMonitor:
    """路由健康监控器测试类"""
    
    @pytest.fixture
    def monitor(self):
        """创建监控器fixture"""
        return RouteHealthMonitor()
    
    @pytest.fixture
    def mock_host(self):
        """创建模拟host fixture"""
        return MockHost("host-001", "Test Host")
    
    def test_register_route(self, monitor, mock_host):
        """测试注册路由"""
        monitor.register_route(mock_host, is_primary=True, priority=10)
        
        route = monitor._routes.get("host-001")
        assert route is not None
        assert route.host.id == "host-001"
        assert route.is_primary == True
        assert route.is_fallback == False
        assert route.priority == 10
        assert route.status == RouteStatus.HEALTHY
        
    def test_unregister_route(self, monitor, mock_host):
        """测试注销路由"""
        monitor.register_route(mock_host)
        assert "host-001" in monitor._routes
        
        monitor.unregister_route("host-001")
        assert "host-001" not in monitor._routes
        
    def test_record_request_result_success(self, monitor, mock_host):
        """测试记录成功请求结果"""
        monitor.register_route(mock_host)
        monitor.record_request_result("host-001", 150, True)
        
        metrics = monitor.get_metrics("host-001")
        assert metrics.request_count == 1
        assert metrics.success_rate == 1.0
        
    def test_record_request_result_failure(self, monitor, mock_host):
        """测试记录失败请求结果"""
        monitor.register_route(mock_host)
        monitor.record_request_result("host-001", 0, False)
        
        metrics = monitor.get_metrics("host-001")
        assert metrics.request_count == 1
        assert metrics.error_rate == 1.0
        
    def test_get_healthy_routes(self, monitor):
        """测试获取健康路由"""
        host1 = MockHost("host-001", "Host 1")
        host2 = MockHost("host-002", "Host 2")
        host3 = MockHost("host-003", "Host 3")
        
        monitor.register_route(host1, is_primary=True, priority=10)
        monitor.register_route(host2, is_fallback=True, priority=5)
        monitor.register_route(host3, priority=1)
        
        # 标记host3为不健康
        monitor._routes["host-003"].status = RouteStatus.UNHEALTHY
        
        healthy = monitor.get_healthy_routes()
        assert len(healthy) == 2
        assert healthy[0].host.id == "host-001"  # 最高优先级
        assert healthy[1].host.id == "host-002"
        
    def test_get_healthy_routes_by_tier(self, monitor):
        """测试按层级获取健康路由"""
        host_l0 = MockHost("host-l0", "Host L0", tier=EndpointTier.L0)
        host_l1 = MockHost("host-l1", "Host L1", tier=EndpointTier.L1)
        host_l2 = MockHost("host-l2", "Host L2", tier=EndpointTier.L2)
        
        monitor.register_route(host_l0)
        monitor.register_route(host_l1)
        monitor.register_route(host_l2)
        
        l1_routes = monitor.get_healthy_routes(tier=EndpointTier.L1)
        assert len(l1_routes) == 1
        assert l1_routes[0].host.id == "host-l1"
        
    def test_evaluate_route_status_degraded(self, monitor, mock_host):
        """测试评估降级状态"""
        monitor.register_route(mock_host)
        route = monitor._routes["host-001"]
        
        # 模拟高错误率
        for _ in range(10):
            route.metrics.record_request(0, False)
            
        monitor._evaluate_route_status(route)
        assert route.status == RouteStatus.DEGRADED
        
    def test_get_stats(self, monitor, mock_host):
        """测试获取统计信息"""
        monitor.register_route(mock_host)
        monitor.record_request_result("host-001", 100, True)
        
        stats = monitor.get_stats()
        assert stats["total_routes"] == 1
        assert stats["healthy_routes"] == 1
        assert stats["check_count"] == 0  # 健康检查循环未启动


class TestFallbackRouter:
    """Fallback路由器测试类"""
    
    @pytest.fixture
    async def router(self):
        """创建路由器fixture"""
        router = FallbackRouter()
        await router.start()
        yield router
        await router.stop()
        
    @pytest.fixture
    def mock_primary(self):
        """创建模拟主节点"""
        return MockHost("primary-001", "Primary Host")
        
    @pytest.fixture
    def mock_fallback(self):
        """创建模拟fallback节点"""
        return MockHost("fallback-001", "Fallback Host")
        
    @pytest.mark.asyncio
    async def test_register_session_route(self, router, mock_primary, mock_fallback):
        """测试注册会话路由"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        route_info = router._session_routes.get("session-001")
        assert route_info is not None
        assert route_info["primary_id"] == "primary-001"
        assert route_info["fallback_id"] == "fallback-001"
        assert route_info["current_id"] == "primary-001"
        
    @pytest.mark.asyncio
    async def test_get_route_healthy(self, router, mock_primary, mock_fallback):
        """测试获取健康路由"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        host = await router.get_route("session-001")
        assert host is not None
        assert host.id == "primary-001"
        
    @pytest.mark.asyncio
    async def test_get_route_unhealthy_triggers_failover(self, router, mock_primary, mock_fallback):
        """测试不健康路由触发故障转移"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 标记主节点为不健康
        router.health_monitor._routes["primary-001"].status = RouteStatus.UNHEALTHY
        router.health_monitor._routes["primary-001"].consecutive_failures = 10
        
        # 获取路由应该触发故障转移
        host = await router.get_route("session-001")
        
        # 验证切换到fallback
        assert host is not None
        assert host.id == "fallback-001"
        
        # 验证会话路由已更新
        route_info = router._session_routes["session-001"]
        assert route_info["current_id"] == "fallback-001"
        
    @pytest.mark.asyncio
    async def test_get_route_no_fallback(self, router, mock_primary):
        """测试没有fallback的情况"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=None,
        )
        
        # 标记主节点为不健康
        router.health_monitor._routes["primary-001"].status = RouteStatus.UNHEALTHY
        
        # 获取路由应该返回None
        host = await router.get_route("session-001")
        assert host is None
        
    @pytest.mark.asyncio
    async def test_force_failover(self, router, mock_primary, mock_fallback):
        """测试强制故障转移"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 强制故障转移
        success = await router.force_failover("session-001")
        assert success == True
        
        # 验证切换到fallback
        route_info = router._session_routes["session-001"]
        assert route_info["current_id"] == "fallback-001"
        
    @pytest.mark.asyncio
    async def test_force_failover_back_to_primary(self, router, mock_primary, mock_fallback):
        """测试从fallback切回主节点"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 先切换到fallback
        await router.force_failover("session-001")
        assert router._session_routes["session-001"]["current_id"] == "fallback-001"
        
        # 再切回主节点
        success = await router.force_failover("session-001")
        assert success == True
        assert router._session_routes["session-001"]["current_id"] == "primary-001"
        
    @pytest.mark.asyncio
    async def test_get_failover_stats(self, router, mock_primary, mock_fallback):
        """测试获取故障转移统计"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 执行几次故障转移
        await router.force_failover("session-001")
        await router.force_failover("session-001")
        
        stats = router.get_failover_stats()
        assert stats["total_failovers"] == 2
        assert stats["successful_failovers"] == 2
        assert stats["success_rate"] == 1.0
        assert stats["meets_sla"] == True  # 成功率>99%
        
    @pytest.mark.asyncio
    async def test_failover_switch_time(self, router, mock_primary, mock_fallback):
        """测试故障转移切换时间<=2秒"""
        import time
        
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 执行故障转移并测量时间
        start_time = time.time()
        await router.force_failover("session-001")
        elapsed_ms = (time.time() - start_time) * 1000
        
        # 验证切换时间<=2秒 (2000ms)
        assert elapsed_ms <= 2000, f"Failover took {elapsed_ms}ms, expected <= 2000ms"
        
    @pytest.mark.asyncio
    async def test_get_session_route_info(self, router, mock_primary, mock_fallback):
        """测试获取会话路由信息"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        info = router.get_session_route_info("session-001")
        assert info is not None
        assert info["session_id"] == "session-001"
        assert info["primary_id"] == "primary-001"
        assert info["fallback_id"] == "fallback-001"
        assert info["current_id"] == "primary-001"
        assert info["failover_count"] == 0
        
    @pytest.mark.asyncio
    async def test_remove_session_route(self, router, mock_primary, mock_fallback):
        """测试移除会话路由"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        assert "session-001" in router._session_routes
        
        await router.remove_session_route("session-001")
        
        assert "session-001" not in router._session_routes
        
    @pytest.mark.asyncio
    async def test_failover_success_rate_target(self, router, mock_primary, mock_fallback):
        """测试故障转移成功率目标>99%"""
        await router.register_session_route(
            session_id="session-001",
            primary_host=mock_primary,
            fallback_host=mock_fallback,
        )
        
        # 执行多次故障转移
        for _ in range(100):
            await router.force_failover("session-001")
            
        stats = router.get_failover_stats()
        assert stats["success_rate"] >= 0.99, f"Success rate {stats['success_rate']} is below 99%"
        assert stats["meets_sla"] == True


class TestRouteEntry:
    """路由条目测试类"""
    
    def test_record_health_check_success(self):
        """测试记录健康检查成功"""
        host = MockHost("host-001", "Test Host")
        entry = RouteEntry(host=host)
        
        entry.record_health_check(100, True)
        
        assert entry.consecutive_successes == 1
        assert entry.consecutive_failures == 0
        assert entry.metrics.request_count == 1
        
    def test_record_health_check_failure(self):
        """测试记录健康检查失败"""
        host = MockHost("host-001", "Test Host")
        entry = RouteEntry(host=host)
        
        entry.record_health_check(0, False)
        
        assert entry.consecutive_successes == 0
        assert entry.consecutive_failures == 1
        assert entry.metrics.request_count == 1
        
    def test_status_transition_to_degraded(self):
        """测试状态转移到降级"""
        host = MockHost("host-001", "Test Host")
        entry = RouteEntry(host=host, status=RouteStatus.HEALTHY)
        
        # 连续失败3次
        for _ in range(3):
            entry.record_health_check(0, False)
            
        assert entry.status == RouteStatus.DEGRADED
        
    def test_status_transition_to_unhealthy(self):
        """测试状态转移到不健康"""
        host = MockHost("host-001", "Test Host")
        entry = RouteEntry(host=host, status=RouteStatus.HEALTHY)
        
        # 连续失败5次
        for _ in range(5):
            entry.record_health_check(0, False)
            
        assert entry.status == RouteStatus.UNHEALTHY
        
    def test_status_recovery(self):
        """测试状态恢复"""
        host = MockHost("host-001", "Test Host")
        entry = RouteEntry(host=host, status=RouteStatus.UNHEALTHY)
        entry.consecutive_failures = 5
        
        # 连续成功2次
        entry.record_health_check(100, True)
        entry.record_health_check(100, True)
        
        assert entry.status == RouteStatus.HEALTHY


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

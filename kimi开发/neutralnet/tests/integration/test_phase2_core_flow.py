"""
Integration Tests for Phase 2 Core Flow
Phase 2核心流程整合测试: discover -> handshake -> invoke -> close
"""

import pytest
import asyncio
from datetime import datetime

from control_plane.state_machine_v2 import SessionStateMachine, SessionState, StateMachineManager
from control_plane.ha.fallback_router import FallbackRouter, RouteHealthMonitor
from control_plane.economic_handshake_v2 import EconomicHandshakeV2
from control_plane.handshake_ext import ChallengeManager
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


class TestSessionLifecycle:
    """会话生命周期整合测试"""
    
    @pytest.fixture
    async def services(self):
        """创建服务fixture"""
        services = {
            "state_manager": StateMachineManager(),
            "fallback_router": FallbackRouter(),
            "handshake": EconomicHandshakeV2(),
        }
        
        # 启动服务
        await services["fallback_router"].start()
        await services["handshake"].start()
        
        yield services
        
        # 停止服务
        await services["fallback_router"].stop()
        await services["handshake"].stop()
        
    @pytest.mark.asyncio
    async def test_complete_session_lifecycle(self, services):
        """测试完整会话生命周期"""
        
        # 1. 创建会话 (discover)
        session_id = "test-session-001"
        sm = services["state_manager"].create_machine(session_id, {
            "budget_nc": 100.0,
            "target_region": "us-east-1",
        })
        
        # 转移到DISCOVERED
        sm.transition(SessionState.DISCOVERED, "discover_api", {
            "primary_endpoint_id": "host-001",
        })
        assert sm.current_state == SessionState.DISCOVERED
        
        # 2. 注册fallback路由
        primary_host = MockHost("host-001", "Primary Host")
        fallback_host = MockHost("host-002", "Fallback Host")
        
        await services["fallback_router"].register_session_route(
            session_id=session_id,
            primary_host=primary_host,
            fallback_host=fallback_host,
        )
        
        # 3. 初始化握手
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init")
        assert sm.current_state == SessionState.HANDSHAKE_PENDING
        
        # 执行握手初始化 (无需挑战的情况)
        import hashlib
        budget_signature = hashlib.sha256(f"client-001:100.0".encode()).hexdigest()[:16]
        
        result = await services["handshake"].init_handshake(
            client_id="client-001",
            budget_nc=100.0,
            budget_signature=budget_signature,
            prepay_nc=50.0,
            stake_neut=10.0,
            reputation_score=0.8,
        )
        
        # 4. 握手完成
        assert result.approved == True
        sm.transition(SessionState.ESTABLISHED, "handshake_complete", {
            "quota": result.quota,
        })
        assert sm.current_state == SessionState.ESTABLISHED
        
        # 5. 执行调用
        sm.transition(SessionState.RUNNING, "first_invoke", {
            "model": "gpt-4",
        })
        assert sm.current_state == SessionState.RUNNING
        
        # 获取路由
        host = await services["fallback_router"].get_route(session_id)
        assert host is not None
        assert host.id == "host-001"
        
        # 6. 关闭会话
        sm.transition(SessionState.SETTLING, "close_api", {
            "reason": "user_initiated",
        })
        assert sm.current_state == SessionState.SETTLING
        
        sm.transition(SessionState.CLOSED, "settlement_complete")
        assert sm.current_state == SessionState.CLOSED
        assert sm.is_terminal() == True
        
        # 清理
        await services["fallback_router"].remove_session_route(session_id)
        
    @pytest.mark.asyncio
    async def test_session_with_challenge_handshake(self, services):
        """测试带挑战的握手流程"""
        
        session_id = "test-session-002"
        sm = services["state_manager"].create_machine(session_id)
        
        # 转移到DISCOVERED
        sm.transition(SessionState.DISCOVERED, "discover_api")
        
        # 注册路由
        primary_host = MockHost("host-003", "Primary Host")
        await services["fallback_router"].register_session_route(
            session_id=session_id,
            primary_host=primary_host,
        )
        
        # 初始化握手 (低声誉触发挑战)
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init")
        
        import hashlib
        budget_signature = hashlib.sha256(f"client-002:5000.0".encode()).hexdigest()[:16]
        
        result = await services["handshake"].init_handshake(
            client_id="client-002",
            budget_nc=5000.0,  # 高预算
            budget_signature=budget_signature,
            prepay_nc=100.0,
            stake_neut=0.0,
            reputation_score=0.3,  # 低声誉 -> 触发挑战
        )
        
        # 应该需要挑战
        assert result.approved == False
        assert result.challenge_type is not None
        assert "challenge_id" in result.challenge_params
        
        # 验证挑战响应 (质押挑战)
        if result.challenge_type == "stake":
            additional_required = result.challenge_params["additional_required"]
            message = f"client-002:{additional_required}"
            signature = hashlib.sha256(message.encode()).hexdigest()[:32]
            
            verify_result = await services["handshake"].verify_challenge_response(
                result.session_id,
                {
                    "client_id": "client-002",
                    "additional_stake": additional_required,
                    "signature": signature,
                },
            )
            
            assert verify_result.approved == True
            
            # 完成握手
            sm.transition(SessionState.ESTABLISHED, "handshake_verified")
            assert sm.current_state == SessionState.ESTABLISHED
            
        await services["fallback_router"].remove_session_route(session_id)
        
    @pytest.mark.asyncio
    async def test_failover_during_session(self, services):
        """测试会话期间的故障转移"""
        
        session_id = "test-session-003"
        sm = services["state_manager"].create_machine(session_id)
        
        # 建立会话
        sm.transition(SessionState.DISCOVERED, "discover_api")
        
        primary_host = MockHost("host-004", "Primary Host")
        fallback_host = MockHost("host-005", "Fallback Host")
        
        await services["fallback_router"].register_session_route(
            session_id=session_id,
            primary_host=primary_host,
            fallback_host=fallback_host,
        )
        
        # 完成握手
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init")
        sm.transition(SessionState.ESTABLISHED, "handshake_complete")
        sm.transition(SessionState.RUNNING, "first_invoke")
        
        # 模拟主节点故障
        services["fallback_router"].health_monitor._routes["host-004"].status = \
            services["fallback_router"].health_monitor.RouteStatus.UNHEALTHY
        
        # 获取路由应该触发故障转移
        host = await services["fallback_router"].get_route(session_id)
        assert host.id == "host-005"  # fallback节点
        
        # 验证会话状态仍为RUNNING
        assert sm.current_state == SessionState.RUNNING
        
        # 关闭会话
        sm.transition(SessionState.SETTLING, "close_api")
        sm.transition(SessionState.CLOSED, "settlement_complete")
        
        await services["fallback_router"].remove_session_route(session_id)
        
    @pytest.mark.asyncio
    async def test_session_failure_recovery(self, services):
        """测试会话失败和恢复"""
        
        session_id = "test-session-004"
        sm = services["state_manager"].create_machine(session_id)
        
        # 建立会话
        sm.transition(SessionState.DISCOVERED, "discover_api")
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init")
        sm.transition(SessionState.ESTABLISHED, "handshake_complete")
        
        # 模拟失败
        sm.transition(SessionState.FAILED, "handshake_challenge_failed", {
            "error": "Challenge verification failed",
        })
        assert sm.current_state == SessionState.FAILED
        assert sm.is_terminal() == True
        
        # 恢复会话
        sm.transition(SessionState.NEW, "recovery_init")
        assert sm.current_state == SessionState.NEW
        assert sm.is_terminal() == False
        
        # 重新建立
        sm.transition(SessionState.DISCOVERED, "discover_api")
        assert sm.current_state == SessionState.DISCOVERED
        
    @pytest.mark.asyncio
    async def test_multiple_sessions_isolation(self, services):
        """测试多会话隔离"""
        
        # 创建多个会话
        sessions = []
        for i in range(3):
            session_id = f"test-session-multi-{i}"
            sm = services["state_manager"].create_machine(session_id)
            sm.transition(SessionState.DISCOVERED, "discover_api")
            
            host = MockHost(f"host-multi-{i}", f"Host {i}")
            await services["fallback_router"].register_session_route(
                session_id=session_id,
                primary_host=host,
            )
            
            sessions.append((session_id, sm))
            
        # 验证每个会话独立
        for i, (session_id, sm) in enumerate(sessions):
            assert sm.current_state == SessionState.DISCOVERED
            
            host = await services["fallback_router"].get_route(session_id)
            assert host.id == f"host-multi-{i}"
            
        # 清理
        for session_id, _ in sessions:
            await services["fallback_router"].remove_session_route(session_id)
            
    @pytest.mark.asyncio
    async def test_state_machine_stats(self, services):
        """测试状态机统计"""
        
        # 创建多个会话并执行不同操作
        for i in range(5):
            session_id = f"test-session-stats-{i}"
            sm = services["state_manager"].create_machine(session_id)
            
            if i < 2:
                sm.transition(SessionState.DISCOVERED, "test")
                sm.transition(SessionState.HANDSHAKE_PENDING, "test")
                sm.transition(SessionState.ESTABLISHED, "test")
            elif i < 4:
                sm.transition(SessionState.DISCOVERED, "test")
                sm.transition(SessionState.FAILED, "test")
            # 最后一个保持NEW状态
            
        stats = services["state_manager"].get_stats()
        
        assert stats["total_machines"] == 5
        assert stats["state_distribution"]["ESTABLISHED"] == 2
        assert stats["state_distribution"]["FAILED"] == 2
        assert stats["state_distribution"]["NEW"] == 1
        assert stats["terminal_machines"] == 2
        assert stats["active_machines"] == 2


class TestFailoverPerformance:
    """故障转移性能测试"""
    
    @pytest.fixture
    async def router(self):
        """创建路由器fixture"""
        router = FallbackRouter()
        await router.start()
        yield router
        await router.stop()
        
    @pytest.mark.asyncio
    async def test_failover_latency_sla(self, router):
        """测试故障转移延迟SLA (<=2秒)"""
        import time
        
        primary_host = MockHost("perf-host-001", "Primary")
        fallback_host = MockHost("perf-host-002", "Fallback")
        
        await router.register_session_route(
            session_id="perf-session-001",
            primary_host=primary_host,
            fallback_host=fallback_host,
        )
        
        # 执行多次故障转移并测量时间
        latencies = []
        for _ in range(10):
            start = time.time()
            await router.force_failover("perf-session-001")
            latency_ms = (time.time() - start) * 1000
            latencies.append(latency_ms)
            
        avg_latency = sum(latencies) / len(latencies)
        max_latency = max(latencies)
        
        # 验证SLA
        assert avg_latency <= 2000, f"Average failover latency {avg_latency}ms exceeds 2s SLA"
        assert max_latency <= 2000, f"Max failover latency {max_latency}ms exceeds 2s SLA"
        
        stats = router.get_failover_stats()
        assert stats["meets_sla"] == True
        
    @pytest.mark.asyncio
    async def test_failover_success_rate_sla(self, router):
        """测试故障转移成功率SLA (>99%)"""
        
        primary_host = MockHost("perf-host-003", "Primary")
        fallback_host = MockHost("perf-host-004", "Fallback")
        
        await router.register_session_route(
            session_id="perf-session-002",
            primary_host=primary_host,
            fallback_host=fallback_host,
        )
        
        # 执行多次故障转移
        for _ in range(100):
            await router.force_failover("perf-session-002")
            
        stats = router.get_failover_stats()
        
        # 验证成功率SLA
        assert stats["success_rate"] >= 0.99, f"Failover success rate {stats['success_rate']} is below 99%"
        assert stats["meets_sla"] == True


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

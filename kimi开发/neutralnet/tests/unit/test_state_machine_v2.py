"""
Unit Tests for Session State Machine V2
状态机V2单元测试: 所有状态转移、非法转移拒绝、事件日志、历史重放
"""

import pytest
from datetime import datetime
from typing import List, Dict, Any

from control_plane.state_machine_v2 import (
    SessionStateMachine,
    SessionState,
    TransitionType,
    StateMachineManager,
    StateEvent,
)
from control_plane.error_codes import NNException, NNErrorCode


class TestSessionStateMachine:
    """会话状态机测试类"""
    
    @pytest.fixture
    def sm(self):
        """创建状态机fixture"""
        return SessionStateMachine("test-session-001", {"test": True})
    
    def test_initial_state(self, sm):
        """测试初始状态"""
        assert sm.current_state == SessionState.NEW
        assert sm.session_id == "test-session-001"
        assert sm.metadata == {"test": True}
        assert len(sm.get_history()) == 1  # 初始化事件
        
    def test_valid_transitions_normal_flow(self, sm):
        """测试正常流程的有效转移"""
        # NEW -> DISCOVERED
        sm.transition(SessionState.DISCOVERED, "test")
        assert sm.current_state == SessionState.DISCOVERED
        
        # DISCOVERED -> HANDSHAKE_PENDING
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        assert sm.current_state == SessionState.HANDSHAKE_PENDING
        
        # HANDSHAKE_PENDING -> ESTABLISHED
        sm.transition(SessionState.ESTABLISHED, "test")
        assert sm.current_state == SessionState.ESTABLISHED
        
        # ESTABLISHED -> RUNNING
        sm.transition(SessionState.RUNNING, "test")
        assert sm.current_state == SessionState.RUNNING
        
        # RUNNING -> SETTLING
        sm.transition(SessionState.SETTLING, "test")
        assert sm.current_state == SessionState.SETTLING
        
        # SETTLING -> CLOSED
        sm.transition(SessionState.CLOSED, "test")
        assert sm.current_state == SessionState.CLOSED
        
        # 验证事件数量
        assert len(sm.get_history()) == 7  # 初始 + 6次转移
        
    def test_invalid_transitions(self, sm):
        """测试非法转移被拒绝"""
        # NEW -> RUNNING (跳过中间状态)
        with pytest.raises(NNException) as exc_info:
            sm.transition(SessionState.RUNNING, "test")
        assert exc_info.value.code == NNErrorCode.INVALID_STATE_TRANSITION
        
        # NEW -> CLOSED (直接关闭)
        with pytest.raises(NNException) as exc_info:
            sm.transition(SessionState.CLOSED, "test")
        assert exc_info.value.code == NNErrorCode.INVALID_STATE_TRANSITION
        
        # 验证状态未改变
        assert sm.current_state == SessionState.NEW
        
    def test_failure_transition_from_any_state(self, sm):
        """测试从任意状态到FAILED的转移"""
        # 测试从NEW到FAILED
        sm.transition(SessionState.FAILED, "test_failure")
        assert sm.current_state == SessionState.FAILED
        
        # 创建新状态机测试其他状态
        for state in [
            SessionState.DISCOVERED,
            SessionState.HANDSHAKE_PENDING,
            SessionState.ESTABLISHED,
            SessionState.RUNNING,
            SessionState.SETTLING,
        ]:
            test_sm = SessionStateMachine(f"test-{state.value}")
            # 先转移到目标状态
            if state == SessionState.DISCOVERED:
                test_sm.transition(SessionState.DISCOVERED, "test")
            elif state == SessionState.HANDSHAKE_PENDING:
                test_sm.transition(SessionState.DISCOVERED, "test")
                test_sm.transition(SessionState.HANDSHAKE_PENDING, "test")
            elif state == SessionState.ESTABLISHED:
                test_sm.transition(SessionState.DISCOVERED, "test")
                test_sm.transition(SessionState.HANDSHAKE_PENDING, "test")
                test_sm.transition(SessionState.ESTABLISHED, "test")
            elif state == SessionState.RUNNING:
                test_sm.transition(SessionState.DISCOVERED, "test")
                test_sm.transition(SessionState.HANDSHAKE_PENDING, "test")
                test_sm.transition(SessionState.ESTABLISHED, "test")
                test_sm.transition(SessionState.RUNNING, "test")
            elif state == SessionState.SETTLING:
                test_sm.transition(SessionState.DISCOVERED, "test")
                test_sm.transition(SessionState.HANDSHAKE_PENDING, "test")
                test_sm.transition(SessionState.ESTABLISHED, "test")
                test_sm.transition(SessionState.RUNNING, "test")
                test_sm.transition(SessionState.SETTLING, "test")
                
            # 然后转移到FAILED
            test_sm.transition(SessionState.FAILED, "test_failure")
            assert test_sm.current_state == SessionState.FAILED, f"Failed to transition from {state}"
            
    def test_recovery_transition(self, sm):
        """测试从FAILED恢复到NEW"""
        # 先失败
        sm.transition(SessionState.FAILED, "test_failure")
        assert sm.current_state == SessionState.FAILED
        
        # 然后恢复
        sm.transition(SessionState.NEW, "test_recovery")
        assert sm.current_state == SessionState.NEW
        
    def test_pause_resume_transitions(self, sm):
        """测试暂停和恢复转移"""
        # 先到达RUNNING状态
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        sm.transition(SessionState.RUNNING, "test")
        
        # RUNNING -> PAUSED
        sm.transition(SessionState.PAUSED, "test_pause")
        assert sm.current_state == SessionState.PAUSED
        
        # PAUSED -> RUNNING
        sm.transition(SessionState.RUNNING, "test_resume")
        assert sm.current_state == SessionState.RUNNING
        
    def test_suspend_resume_transitions(self, sm):
        """测试挂起和恢复转移"""
        # 先到达ESTABLISHED状态
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        
        # ESTABLISHED -> SUSPENDED
        sm.transition(SessionState.SUSPENDED, "test_suspend")
        assert sm.current_state == SessionState.SUSPENDED
        
        # SUSPENDED -> ESTABLISHED
        sm.transition(SessionState.ESTABLISHED, "test_resume")
        assert sm.current_state == SessionState.ESTABLISHED
        
    def test_event_logging(self, sm):
        """测试事件日志记录"""
        # 执行一系列转移
        sm.transition(SessionState.DISCOVERED, "discover_api", {"host_id": "host-1"})
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake_init", {"client_id": "client-1"})
        sm.transition(SessionState.ESTABLISHED, "handshake_complete", {"quota": 100.0})
        
        history = sm.get_history()
        assert len(history) == 4  # 初始 + 3次转移
        
        # 验证事件内容
        event = history[1]  # DISCOVERED事件
        assert event.from_state == SessionState.NEW
        assert event.to_state == SessionState.DISCOVERED
        assert event.triggered_by == "discover_api"
        assert event.metadata == {"host_id": "host-1"}
        assert event.validation_result == True
        
    def test_get_valid_transitions(self, sm):
        """测试获取有效转移"""
        # NEW状态的有效转移
        valid = sm.get_valid_transitions()
        assert SessionState.DISCOVERED in valid
        assert SessionState.FAILED in valid
        assert SessionState.CLOSED not in valid
        
        # 转移到RUNNING后
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        sm.transition(SessionState.RUNNING, "test")
        
        valid = sm.get_valid_transitions()
        assert SessionState.SETTLING in valid
        assert SessionState.PAUSED in valid
        assert SessionState.FAILED in valid
        
    def test_is_terminal(self, sm):
        """测试终态检查"""
        assert sm.is_terminal() == False
        
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        sm.transition(SessionState.RUNNING, "test")
        sm.transition(SessionState.SETTLING, "test")
        sm.transition(SessionState.CLOSED, "test")
        
        assert sm.is_terminal() == True
        
    def test_is_active(self, sm):
        """测试活跃状态检查"""
        assert sm.is_active() == False  # NEW不是活跃状态
        
        sm.transition(SessionState.DISCOVERED, "test")
        assert sm.is_active() == False  # DISCOVERED不是活跃状态
        
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        assert sm.is_active() == True  # ESTABLISHED是活跃状态
        
        sm.transition(SessionState.RUNNING, "test")
        assert sm.is_active() == True  # RUNNING是活跃状态
        
        sm.transition(SessionState.SETTLING, "test")
        assert sm.is_active() == False  # SETTLING不是活跃状态
        
    def test_state_duration(self, sm):
        """测试状态持续时间"""
        import time
        
        sm.transition(SessionState.DISCOVERED, "test")
        time.sleep(0.1)
        
        duration = sm.get_state_duration()
        assert duration >= 0.1
        
        total_duration = sm.get_total_duration()
        assert total_duration >= duration
        
    def test_to_dict(self, sm):
        """测试转换为字典"""
        sm.transition(SessionState.DISCOVERED, "test")
        
        data = sm.to_dict()
        assert data["session_id"] == "test-session-001"
        assert data["current_state"] == "DISCOVERED"
        assert "created_at" in data
        assert "updated_at" in data
        assert data["is_terminal"] == False
        assert data["is_active"] == False
        assert data["event_count"] == 2
        
    def test_export_history(self, sm):
        """测试导出历史"""
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        
        json_str = sm.export_history()
        assert "test-session-001" in json_str
        assert "DISCOVERED" in json_str
        assert "HANDSHAKE_PENDING" in json_str
        
    def test_replay_history(self):
        """测试历史重放"""
        # 创建原始状态机并执行转移
        original = SessionStateMachine("replay-test")
        original.transition(SessionState.DISCOVERED, "test1")
        original.transition(SessionState.HANDSHAKE_PENDING, "test2")
        original.transition(SessionState.ESTABLISHED, "test3")
        
        # 导出历史
        events = [e.to_dict() for e in original.get_history()]
        
        # 重放历史
        replayed = SessionStateMachine.replay_history("replay-test", events)
        
        # 验证重放结果
        assert replayed.current_state == SessionState.ESTABLISHED
        assert replayed.session_id == "replay-test"
        assert len(replayed.get_history()) == 4
        
    def test_event_filters(self, sm):
        """测试事件过滤"""
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.FAILED, "test_failure")
        
        # 获取失败事件
        failure_events = sm.get_events_by_type(TransitionType.FAILURE)
        assert len(failure_events) == 1
        assert failure_events[0].to_state == SessionState.FAILED
        
        # 获取最近事件
        recent = sm.get_recent_events(2)
        assert len(recent) == 2
        
    def test_stats(self, sm):
        """测试统计信息"""
        sm.transition(SessionState.DISCOVERED, "test")
        sm.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm.transition(SessionState.ESTABLISHED, "test")
        
        stats = sm.get_stats()
        assert stats["session_id"] == "test-session-001"
        assert stats["current_state"] == "ESTABLISHED"
        assert stats["total_events"] == 4
        assert "state_counts" in stats
        assert "transition_counts" in stats
        

class TestStateMachineManager:
    """状态机管理器测试类"""
    
    @pytest.fixture
    def manager(self):
        """创建管理器fixture"""
        return StateMachineManager()
    
    def test_create_machine(self, manager):
        """测试创建状态机"""
        sm = manager.create_machine("test-001", {"key": "value"})
        assert sm.session_id == "test-001"
        assert sm.metadata == {"key": "value"}
        assert manager.get_machine("test-001") == sm
        
    def test_get_machine_not_found(self, manager):
        """测试获取不存在的状态机"""
        assert manager.get_machine("non-existent") is None
        
    def test_remove_machine(self, manager):
        """测试移除状态机"""
        manager.create_machine("test-001")
        assert manager.remove_machine("test-001") == True
        assert manager.get_machine("test-001") is None
        assert manager.remove_machine("test-001") == False
        
    def test_get_all_machines(self, manager):
        """测试获取所有状态机"""
        manager.create_machine("test-001")
        manager.create_machine("test-002")
        manager.create_machine("test-003")
        
        all_machines = manager.get_all_machines()
        assert len(all_machines) == 3
        assert "test-001" in all_machines
        assert "test-002" in all_machines
        assert "test-003" in all_machines
        
    def test_get_machines_by_state(self, manager):
        """测试按状态获取状态机"""
        sm1 = manager.create_machine("test-001")
        sm2 = manager.create_machine("test-002")
        sm3 = manager.create_machine("test-003")
        
        # 转移两个状态机
        sm1.transition(SessionState.DISCOVERED, "test")
        sm2.transition(SessionState.DISCOVERED, "test")
        
        discovered = manager.get_machines_by_state(SessionState.DISCOVERED)
        assert len(discovered) == 2
        
        new_machines = manager.get_machines_by_state(SessionState.NEW)
        assert len(new_machines) == 1
        
    def test_get_stats(self, manager):
        """测试获取统计信息"""
        sm1 = manager.create_machine("test-001")
        sm2 = manager.create_machine("test-002")
        sm3 = manager.create_machine("test-003")
        
        sm1.transition(SessionState.DISCOVERED, "test")
        sm1.transition(SessionState.HANDSHAKE_PENDING, "test")
        sm1.transition(SessionState.ESTABLISHED, "test")
        
        sm2.transition(SessionState.DISCOVERED, "test")
        sm2.transition(SessionState.FAILED, "test")
        
        stats = manager.get_stats()
        assert stats["total_machines"] == 3
        assert stats["state_distribution"]["ESTABLISHED"] == 1
        assert stats["state_distribution"]["FAILED"] == 1
        assert stats["state_distribution"]["DISCOVERED"] == 1
        assert stats["terminal_machines"] == 1
        assert stats["active_machines"] == 1
        
    def test_global_listener(self, manager):
        """测试全局监听器"""
        events = []
        
        def listener(event):
            events.append(event)
            
        manager.register_global_listener(listener)
        
        sm = manager.create_machine("test-001")
        sm.transition(SessionState.DISCOVERED, "test")
        
        assert len(events) == 1
        assert events[0].to_state == SessionState.DISCOVERED


class TestStateEvent:
    """状态事件测试类"""
    
    def test_event_creation(self):
        """测试事件创建"""
        event = StateEvent(
            event_id="test-001",
            timestamp=datetime.utcnow(),
            from_state=SessionState.NEW,
            to_state=SessionState.DISCOVERED,
            transition_type=TransitionType.NORMAL,
            triggered_by="test",
            metadata={"key": "value"},
        )
        
        assert event.event_id == "test-001"
        assert event.from_state == SessionState.NEW
        assert event.to_state == SessionState.DISCOVERED
        assert event.validation_result == True
        
    def test_event_to_dict(self):
        """测试事件转字典"""
        event = StateEvent(
            event_id="test-001",
            timestamp=datetime(2024, 1, 1, 12, 0, 0),
            from_state=SessionState.NEW,
            to_state=SessionState.DISCOVERED,
            transition_type=TransitionType.NORMAL,
            triggered_by="test",
            metadata={"key": "value"},
        )
        
        data = event.to_dict()
        assert data["event_id"] == "test-001"
        assert data["from_state"] == "NEW"
        assert data["to_state"] == "DISCOVERED"
        assert data["transition_type"] == "normal"
        assert data["metadata"] == {"key": "value"}
        
    def test_event_from_dict(self):
        """测试从字典创建事件"""
        data = {
            "event_id": "test-001",
            "timestamp": "2024-01-01T12:00:00",
            "from_state": "NEW",
            "to_state": "DISCOVERED",
            "transition_type": "normal",
            "triggered_by": "test",
            "metadata": {"key": "value"},
            "validation_result": True,
            "error_message": None,
        }
        
        event = StateEvent.from_dict(data)
        assert event.event_id == "test-001"
        assert event.from_state == SessionState.NEW
        assert event.to_state == SessionState.DISCOVERED


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

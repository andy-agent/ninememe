"""
Test State Machine - TC-030~032
"""

import pytest
from datetime import datetime
from control_plane.state_machine import SessionStateMachine, SessionState, StateTransition
from control_plane.error_codes import NNException, NNErrorCode

class TestStateMachine:
    """状态机测试"""

    def test_initial_state(self):
        """TC-030: 初始状态为NEW"""
        sm = SessionStateMachine("test-session-1")
        assert sm.current_state == SessionState.NEW
        assert sm.session_id == "test-session-1"

    def test_valid_transition_new_to_discovered(self):
        """TC-030: NEW -> DISCOVERED 合法转移"""
        sm = SessionStateMachine("test-session-2")
        transition = sm.transition(SessionState.DISCOVERED, "test")

        assert sm.current_state == SessionState.DISCOVERED
        assert transition.from_state == SessionState.NEW
        assert transition.to_state == SessionState.DISCOVERED
        assert transition.triggered_by == "test"

    def test_valid_full_lifecycle(self):
        """TC-030: 完整生命周期状态转移"""
        sm = SessionStateMachine("test-session-3")

        # NEW -> DISCOVERED
        sm.transition(SessionState.DISCOVERED, "discover")
        assert sm.current_state == SessionState.DISCOVERED

        # DISCOVERED -> HANDSHAKE_PENDING
        sm.transition(SessionState.HANDSHAKE_PENDING, "handshake")
        assert sm.current_state == SessionState.HANDSHAKE_PENDING

        # HANDSHAKE_PENDING -> ESTABLISHED
        sm.transition(SessionState.ESTABLISHED, "handshake_success")
        assert sm.current_state == SessionState.ESTABLISHED

        # ESTABLISHED -> RUNNING
        sm.transition(SessionState.RUNNING, "invoke")
        assert sm.current_state == SessionState.RUNNING

        # RUNNING -> SETTLING
        sm.transition(SessionState.SETTLING, "close")
        assert sm.current_state == SessionState.SETTLING

        # SETTLING -> CLOSED
        sm.transition(SessionState.CLOSED, "settlement_complete")
        assert sm.current_state == SessionState.CLOSED

        # 验证是终态
        assert sm.is_terminal()

    def test_invalid_transition(self):
        """TC-031: 非法状态转移必须拒绝"""
        sm = SessionStateMachine("test-session-4")

        # NEW不能直接到RUNNING
        with pytest.raises(NNException) as exc_info:
            sm.transition(SessionState.RUNNING, "invalid")

        assert exc_info.value.code == NNErrorCode.INVALID_STATE_TRANSITION

    def test_transition_to_failed(self):
        """TC-032: 任意状态可转移到FAILED"""
        sm = SessionStateMachine("test-session-5")

        # NEW -> FAILED
        sm.transition(SessionState.FAILED, "error")
        assert sm.current_state == SessionState.FAILED
        assert sm.is_terminal()

    def test_state_history(self):
        """TC-032: 状态历史可完整重放"""
        sm = SessionStateMachine("test-session-6")

        transitions = [
            (SessionState.DISCOVERED, "discover"),
            (SessionState.HANDSHAKE_PENDING, "handshake"),
            (SessionState.ESTABLISHED, "approved"),
        ]

        for state, triggered_by in transitions:
            sm.transition(state, triggered_by)

        history = sm.get_history()
        assert len(history) == 3

        # 验证历史记录
        assert history[0].from_state == SessionState.NEW
        assert history[0].to_state == SessionState.DISCOVERED
        assert history[1].from_state == SessionState.DISCOVERED
        assert history[1].to_state == SessionState.HANDSHAKE_PENDING

    def test_concurrent_transitions(self):
        """TC-032: 并发状态转移测试"""
        import asyncio

        async def transition_task(sm, state, delay):
            await asyncio.sleep(delay)
            try:
                sm.transition(state, "concurrent")
                return True
            except NNException:
                return False

        sm = SessionStateMachine("test-session-7")
        sm.transition(SessionState.DISCOVERED, "discover")

        # 并发执行两个转移
        results = asyncio.get_event_loop().run_until_complete(
            asyncio.gather(
                transition_task(sm, SessionState.HANDSHAKE_PENDING, 0.01),
                transition_task(sm, SessionState.FAILED, 0.02)
            )
        )

        # 只有一个应该成功
        assert sum(results) == 1

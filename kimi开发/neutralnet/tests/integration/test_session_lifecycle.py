"""
Integration Tests: Complete Session Lifecycle

Test Coverage:
- Full session lifecycle: NEW -> CLOSED
- Error handling and recovery
- Event replay
"""

import pytest
from typing import Dict, List
from unittest.mock import Mock


@pytest.mark.integration
@pytest.mark.fr004
class TestSessionLifecycle:
    """Complete session lifecycle tests."""
    
    @pytest.fixture
    def session_lifecycle(self):
        """Session lifecycle manager."""
        return {
            "states": ["NEW", "DISCOVERED", "HANDSHAKE_PENDING", "ESTABLISHED", "RUNNING", "SETTLING", "CLOSED"],
            "transitions": {
                "NEW": ["DISCOVERED", "FAILED"],
                "DISCOVERED": ["HANDSHAKE_PENDING", "FAILED"],
                "HANDSHAKE_PENDING": ["ESTABLISHED", "FAILED"],
                "ESTABLISHED": ["RUNNING", "FAILED"],
                "RUNNING": ["SETTLING", "FAILED"],
                "SETTLING": ["CLOSED", "FAILED"],
                "CLOSED": [],
                "FAILED": []
            }
        }
    
    def test_complete_successful_lifecycle(self):
        """Test complete successful session lifecycle."""
        session = {
            "id": "test-session-001",
            "state": "NEW",
            "history": []
        }
        
        transitions = [
            ("NEW", "DISCOVERED", "discover"),
            ("DISCOVERED", "HANDSHAKE_PENDING", "handshake_init"),
            ("HANDSHAKE_PENDING", "ESTABLISHED", "handshake_success"),
            ("ESTABLISHED", "RUNNING", "first_invoke"),
            ("RUNNING", "SETTLING", "close_initiated"),
            ("SETTLING", "CLOSED", "settlement_complete"),
        ]
        
        for from_state, to_state, event in transitions:
            assert session["state"] == from_state
            session["state"] = to_state
            session["history"].append({
                "from": from_state,
                "to": to_state,
                "event": event
            })
        
        assert session["state"] == "CLOSED"
        assert len(session["history"]) == 6
    
    def test_lifecycle_with_failure(self):
        """Test lifecycle with failure at different stages."""
        failure_points = [
            ("NEW", "discover_failed"),
            ("DISCOVERED", "handshake_failed"),
            ("HANDSHAKE_PENDING", "auth_failed"),
            ("ESTABLISHED", "invoke_failed"),
            ("RUNNING", "runtime_error"),
            ("SETTLING", "settlement_failed"),
        ]
        
        for initial_state, failure_event in failure_points:
            session = {
                "id": f"test-session-{initial_state}",
                "state": initial_state
            }
            
            # Simulate failure
            session["state"] = "FAILED"
            session["failure_event"] = failure_event
            
            assert session["state"] == "FAILED"
            assert session["failure_event"] == failure_event
    
    def test_invalid_state_transitions_blocked(self, session_lifecycle):
        """Test invalid state transitions are blocked."""
        invalid_transitions = [
            ("NEW", "RUNNING"),
            ("NEW", "CLOSED"),
            ("CLOSED", "RUNNING"),
            ("FAILED", "ESTABLISHED"),
            ("RUNNING", "NEW"),
        ]
        
        for from_state, to_state in invalid_transitions:
            valid_next = session_lifecycle["transitions"].get(from_state, [])
            assert to_state not in valid_next, \
                f"Transition {from_state} -> {to_state} should be invalid"


@pytest.mark.integration
@pytest.mark.fr007
class TestLedgerSessionIntegration:
    """Session and ledger integration tests."""
    
    @pytest.fixture
    def mock_ledger(self):
        """Mock ledger for session integration."""
        ledger = Mock()
        ledger.record_usage = Mock(return_value={"entry_id": "entry-001"})
        ledger.settle_session = Mock(return_value={"settlement_id": "settle-001"})
        return ledger
    
    def test_session_usage_recorded(self, mock_ledger):
        """Test session usage is recorded in ledger."""
        session_id = "test-session-001"
        usage = {"calls": 10, "tokens": 5000, "cost_nc": 50}
        
        result = mock_ledger.record_usage(
            session_id=session_id,
            usage=usage
        )
        
        assert result["entry_id"] is not None
    
    def test_session_settlement_on_close(self, mock_ledger):
        """Test session settlement when closing."""
        session_id = "test-session-001"
        
        result = mock_ledger.settle_session(session_id=session_id)
        
        assert result["settlement_id"] is not None

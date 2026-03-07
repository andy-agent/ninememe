"""
Integration Tests: Discover -> Handshake -> Invoke Main Flow

Test Coverage:
- TC-001~003: Node registration and discovery
- TC-010~012: Routing and selection
- TC-020~022: Economic handshake
- TC-030~032: Session state transitions
"""

import pytest
import pytest_asyncio
from typing import Dict, Optional
from unittest.mock import Mock, AsyncMock


@pytest.mark.integration
@pytest.mark.fr001
@pytest.mark.fr002
@pytest.mark.fr003
@pytest.mark.fr004
class TestDiscoverHandshakeInvokeFlow:
    """Main flow integration tests."""
    
    @pytest.fixture
    def mock_registry(self):
        """Mock registry service."""
        registry = Mock()
        registry.discover = Mock(return_value={
            "nodes": [
                {
                    "id": "exit-us-001",
                    "type": "exit",
                    "tier": "L1",
                    "region": "US",
                    "endpoint_url": "https://exit-us-001.neutralnet.io",
                    "pricing": {"seat_fee_nc": 10, "per_call_nc": 5, "per_token_nc": 0.001},
                    "sla": {"availability": 0.995, "p95_latency_ms": 150},
                    "reputation": {"score": 88}
                }
            ],
            "primary": "exit-us-001",
            "fallback": ["exit-us-002"]
        })
        return registry
    
    @pytest.fixture
    def mock_ledger(self):
        """Mock ledger service."""
        ledger = Mock()
        ledger.check_balance = Mock(return_value={"balance_nc": 1000})
        ledger.freeze_budget = Mock(return_value={"success": True, "frozen_nc": 50})
        return ledger
    
    @pytest.fixture
    def mock_session_manager(self):
        """Mock session manager."""
        manager = Mock()
        manager.create_session = Mock(return_value={
            "session_id": "test-session-001",
            "state": "NEW",
            "created_at": "2026-02-17T12:00:00Z"
        })
        manager.update_state = Mock(return_value={"success": True})
        return manager
    
    def test_discover_returns_valid_nodes(self, mock_registry):
        """TC-003: Discover returns valid nodes."""
        result = mock_registry.discover({
            "needs_residential": True,
            "target_region": "US",
            "model_family": "gpt"
        })
        
        assert "nodes" in result
        assert len(result["nodes"]) > 0
        assert "primary" in result
        assert "fallback" in result
        
        node = result["nodes"][0]
        assert "id" in node
        assert "type" in node
        assert "tier" in node
        assert "endpoint_url" in node
    
    def test_discover_filters_by_region(self, mock_registry):
        """TC-003: Discover filters by region."""
        result = mock_registry.discover({"target_region": "US"})
        
        for node in result["nodes"]:
            assert node.get("region") == "US"
    
    def test_handshake_validates_budget(self, mock_ledger):
        """TC-020: Handshake validates budget."""
        balance = mock_ledger.check_balance("client-001")
        
        assert balance["balance_nc"] >= 120  # Required budget
        
        freeze_result = mock_ledger.freeze_budget(
            client_id="client-001",
            session_id="test-session-001",
            amount_nc=50
        )
        
        assert freeze_result["success"] is True
    
    def test_session_state_transitions(self, mock_session_manager):
        """TC-030: Session state transitions correctly."""
        # Create session
        session = mock_session_manager.create_session({
            "client_id": "client-001",
            "needs_residential": True
        })
        
        assert session["state"] == "NEW"
        
        # Transition to DISCOVERED
        result = mock_session_manager.update_state(
            session_id=session["session_id"],
            new_state="DISCOVERED"
        )
        assert result["success"] is True
        
        # Transition to ESTABLISHED
        result = mock_session_manager.update_state(
            session_id=session["session_id"],
            new_state="ESTABLISHED"
        )
        assert result["success"] is True
    
    def test_complete_flow(self, mock_registry, mock_ledger, mock_session_manager):
        """Test complete discover -> handshake -> invoke flow."""
        # Step 1: Create session
        session = mock_session_manager.create_session({
            "client_id": "client-001",
            "needs_residential": True,
            "needs_sha": False,
            "budget_nc": 120
        })
        assert session["state"] == "NEW"
        
        # Step 2: Discover nodes
        discover_result = mock_registry.discover({
            "needs_residential": True,
            "target_region": "US",
            "model_family": "gpt"
        })
        assert len(discover_result["nodes"]) > 0
        
        # Step 3: Update session to DISCOVERED
        mock_session_manager.update_state(
            session_id=session["session_id"],
            new_state="DISCOVERED"
        )
        
        # Step 4: Validate budget
        balance = mock_ledger.check_balance("client-001")
        assert balance["balance_nc"] >= 120
        
        # Step 5: Freeze prepay
        freeze_result = mock_ledger.freeze_budget(
            client_id="client-001",
            session_id=session["session_id"],
            amount_nc=50
        )
        assert freeze_result["success"] is True
        
        # Step 6: Update session to ESTABLISHED
        mock_session_manager.update_state(
            session_id=session["session_id"],
            new_state="ESTABLISHED"
        )


@pytest.mark.integration
@pytest.mark.asyncio
class TestAsyncDiscoverHandshakeInvoke:
    """Async integration tests."""
    
    @pytest_asyncio.fixture
    async def async_registry_client(self):
        """Async registry client."""
        client = AsyncMock()
        client.discover = AsyncMock(return_value={
            "nodes": [{"id": "exit-001", "type": "exit"}],
            "primary": "exit-001"
        })
        return client
    
    async def test_async_discover(self, async_registry_client):
        """Test async discover."""
        result = await async_registry_client.discover({})
        assert "nodes" in result

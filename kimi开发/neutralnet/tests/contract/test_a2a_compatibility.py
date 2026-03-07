"""
Contract tests for FR-014 A2A Phase-1 protocol compatibility.
"""

import pytest

from control_plane.a2a_compatibility import A2AProtocolAdapter


@pytest.mark.contract
@pytest.mark.fr014
@pytest.mark.tc130
class TestA2AProtocolCompatibility:
    """TC-130: A2A objects must be compatible with NeutralNet objects."""

    def test_discover_and_list_mapping_with_extension_passthrough(self):
        adapter = A2AProtocolAdapter()

        a2a_discover = {
            "capability": "chat.completion",
            "constraints": {
                "region": "us-east-1",
                "needs_residential": True,
                "needs_sha": False,
                "latency_budget_ms": 550,
                "model_family": "gpt-4",
            },
            "price": {"max_budget_nc": 120.0},
            "extensions": {"trace_id": "trace-001"},
        }

        neutralnet_discover = adapter.to_neutralnet_discover(a2a_discover)
        assert neutralnet_discover["target_region"] == "us-east-1"
        assert neutralnet_discover["needs_residential"] is True
        assert neutralnet_discover["needs_sha"] is False
        assert neutralnet_discover["latency_budget_ms"] == 550
        assert neutralnet_discover["budget_nc"] == 120.0
        assert neutralnet_discover["extensions"]["trace_id"] == "trace-001"

        neutralnet_response = {
            "session_id": "sess-001",
            "tier": "L1",
            "estimated_latency_ms": 180,
            "estimated_cost_nc": 11.2,
            "primary_endpoint": {
                "id": "ep-1",
                "name": "exit-us-1",
                "region": "us-east-1",
                "tier": "L1",
            },
            "fallback_endpoint": None,
            "routing_metadata": {"strategy": "score", "candidates_count": 6},
        }

        a2a_list = adapter.from_neutralnet_discover(neutralnet_response)
        assert a2a_list["pagination"]["total"] == 1
        assert a2a_list["items"][0]["session_id"] == "sess-001"
        assert a2a_list["items"][0]["endpoint"]["id"] == "ep-1"
        assert a2a_list["extensions"]["strategy"] == "score"

    def test_invoke_and_settle_mapping(self):
        adapter = A2AProtocolAdapter()

        a2a_invoke = {
            "session_id": "sess-001",
            "task": "chat.completion",
            "parameters": {
                "messages": [{"role": "user", "content": "hello"}],
                "model": "gpt-4",
                "temperature": 0.4,
                "max_tokens": 128,
            },
            "callback": {"url": "https://callback.example.com"},
            "extensions": {"request_id": "req-001"},
        }

        neutralnet_invoke = adapter.to_neutralnet_invoke(a2a_invoke)
        assert neutralnet_invoke["session_id"] == "sess-001"
        assert neutralnet_invoke["model"] == "gpt-4"
        assert neutralnet_invoke["messages"][0]["content"] == "hello"
        assert neutralnet_invoke["extensions"]["request_id"] == "req-001"

        a2a_settle = {
            "transaction": {"session_id": "sess-001"},
            "proof": {"reason": "user_complete"},
            "extensions": {"finalized_by": "admin-001"},
        }

        neutralnet_close = adapter.to_neutralnet_settle(a2a_settle)
        assert neutralnet_close["session_id"] == "sess-001"
        assert neutralnet_close["reason"] == "user_complete"
        assert neutralnet_close["metadata"]["finalized_by"] == "admin-001"

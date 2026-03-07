"""
Host/Node Fixtures for NeutralNet Testing

Provides sample host data for testing node discovery, routing, and selection.
All data uses fixed seeds for reproducible tests.
"""

from datetime import datetime
from typing import Dict, List, Any

# Fixed seed for reproducibility
FIXED_TIMESTAMP = datetime(2026, 2, 17, 12, 0, 0)


def get_sample_relay_node(node_id: str = "relay-test-001") -> Dict[str, Any]:
    """
    Get a sample Relay node (L0 tier).
    
    Relay nodes are entry points for client connections.
    """
    return {
        "id": node_id,
        "type": "relay",
        "tier": "L0",
        "region": "US-EAST",
        "model_family": None,
        "endpoint_url": f"https://{node_id}.neutralnet.io",
        "pricing": {
            "seat_fee_nc": 0,
            "per_call_nc": 1,
            "per_token_nc": 0
        },
        "sla": {
            "availability": 0.999,
            "p95_latency_ms": 50,
            "appeal_success_rate": 0.99
        },
        "reputation": {
            "score": 95,
            "total_sessions": 10000,
            "dispute_rate": 0.001
        },
        "stake_nc": 10000,
        "status": "healthy",
        "last_heartbeat": FIXED_TIMESTAMP.isoformat(),
        "capabilities": ["relay", "routing", "load_balancing"],
        "version": "v23.0.1",
        "registered_at": "2026-01-01T00:00:00Z"
    }


def get_sample_exit_node(node_id: str = "exit-test-001") -> Dict[str, Any]:
    """
    Get a sample Exit node (L1 tier).
    
    Exit nodes provide model inference services.
    """
    return {
        "id": node_id,
        "type": "exit",
        "tier": "L1",
        "region": "US-EAST",
        "model_family": "gpt",
        "endpoint_url": f"https://{node_id}.neutralnet.io",
        "pricing": {
            "seat_fee_nc": 10,
            "per_call_nc": 5,
            "per_token_nc": 0.001
        },
        "sla": {
            "availability": 0.995,
            "p95_latency_ms": 150,
            "appeal_success_rate": 0.98
        },
        "reputation": {
            "score": 88,
            "total_sessions": 5000,
            "dispute_rate": 0.005
        },
        "stake_nc": 50000,
        "status": "healthy",
        "last_heartbeat": FIXED_TIMESTAMP.isoformat(),
        "capabilities": ["exit", "gpt", "claude", "embedding"],
        "version": "v23.0.1",
        "registered_at": "2026-01-01T00:00:00Z"
    }


def get_sample_sha_node(node_id: str = "sha-test-001") -> Dict[str, Any]:
    """
    Get a sample SHA node (L2 tier).
    
    SHA nodes provide high-assurance model inference with account pooling.
    """
    return {
        "id": node_id,
        "type": "sha_api",
        "tier": "L2",
        "region": "US-EAST",
        "model_family": "gpt",
        "endpoint_url": f"https://{node_id}.neutralnet.io",
        "pricing": {
            "seat_fee_nc": 50,
            "per_call_nc": 10,
            "per_token_nc": 0.002
        },
        "sla": {
            "availability": 0.999,
            "p95_latency_ms": 200,
            "appeal_success_rate": 0.995
        },
        "reputation": {
            "score": 92,
            "total_sessions": 8000,
            "dispute_rate": 0.002
        },
        "stake_nc": 100000,
        "status": "healthy",
        "last_heartbeat": FIXED_TIMESTAMP.isoformat(),
        "capabilities": ["sha", "gpt", "claude", "gemini", "kimi", "deepseek", "doubao"],
        "version": "v23.0.1",
        "registered_at": "2026-01-01T00:00:00Z",
        "account_pool": {
            "active": "acc-active-001",
            "standby": ["acc-standby-001", "acc-standby-002"],
            "health_check_interval_sec": 30,
            "last_switch_at": None
        }
    }


def get_sample_node_list() -> List[Dict[str, Any]]:
    """Get a list of sample nodes for testing routing."""
    return [
        get_sample_relay_node("relay-us-001"),
        get_sample_relay_node("relay-eu-001"),
        get_sample_exit_node("exit-us-001"),
        get_sample_exit_node("exit-us-002"),
        get_sample_exit_node("exit-eu-001"),
        get_sample_sha_node("sha-us-001"),
        get_sample_sha_node("sha-us-002"),
    ]


def get_sample_nodes_by_tier(tier: str) -> List[Dict[str, Any]]:
    """Get sample nodes filtered by tier."""
    all_nodes = get_sample_node_list()
    return [n for n in all_nodes if n["tier"] == tier]


def get_sample_nodes_by_region(region: str) -> List[Dict[str, Any]]:
    """Get sample nodes filtered by region."""
    all_nodes = get_sample_node_list()
    return [n for n in all_nodes if n["region"] == region]


def get_sample_routing_candidates() -> List[Dict[str, Any]]:
    """
    Get sample nodes for routing score testing.
    
    Returns nodes with varying scores to test selection logic.
    """
    return [
        {
            "id": "node-high-score",
            "type": "exit",
            "tier": "L1",
            "region": "US",
            "reputation_score": 95.0,
            "availability": 0.999,
            "latency_ms": 50,
            "stake_nc": 100000,
        },
        {
            "id": "node-medium-score",
            "type": "exit",
            "tier": "L1",
            "region": "US",
            "reputation_score": 80.0,
            "availability": 0.98,
            "latency_ms": 150,
            "stake_nc": 50000,
        },
        {
            "id": "node-low-score",
            "type": "exit",
            "tier": "L1",
            "region": "US",
            "reputation_score": 60.0,
            "availability": 0.95,
            "latency_ms": 300,
            "stake_nc": 10000,
        },
    ]


def get_sample_unhealthy_node() -> Dict[str, Any]:
    """Get a sample unhealthy node for failure testing."""
    node = get_sample_exit_node("exit-unhealthy-001")
    node["status"] = "unhealthy"
    node["sla"]["availability"] = 0.85
    node["reputation"]["score"] = 45
    return node


def get_sample_degraded_node() -> Dict[str, Any]:
    """Get a sample degraded node for circuit breaker testing."""
    node = get_sample_exit_node("exit-degraded-001")
    node["status"] = "degraded"
    node["sla"]["p95_latency_ms"] = 800
    node["circuit_breaker_state"] = "half_open"
    return node

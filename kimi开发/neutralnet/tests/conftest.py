"""
NeutralNet Test Configuration and Fixtures

This module provides shared fixtures and configuration for all test layers.
All fixtures use fixed data seeds for reproducible test execution.
"""

import asyncio
import hashlib
import json
import os
import uuid
from datetime import datetime, timedelta
from decimal import Decimal
from typing import Any, Dict, List, Optional
from unittest.mock import MagicMock, Mock

import pytest
import pytest_asyncio
from faker import Faker

# =============================================================================
# Faker Configuration - Fixed Seed for Reproducibility
# =============================================================================

# Use fixed seed for reproducible test data
faker = Faker()
faker.seed_instance(42)

# =============================================================================
# Test Data Fixtures
# =============================================================================

@pytest.fixture(scope="session")
def test_config():
    """Global test configuration."""
    return {
        "test_env": os.getenv("TEST_ENV", "local"),
        "database_url": os.getenv("TEST_DATABASE_URL", "postgresql://test:test@localhost:5432/neutralnet_test"),
        "redis_url": os.getenv("TEST_REDIS_URL", "redis://localhost:6379/1"),
        "api_base_url": os.getenv("TEST_API_URL", "http://localhost:8080"),
        "grpc_endpoint": os.getenv("TEST_GRPC_ENDPOINT", "localhost:50051"),
    }


@pytest.fixture
def fixed_timestamp():
    """Fixed timestamp for reproducible tests."""
    return datetime(2026, 2, 17, 12, 0, 0)


@pytest.fixture
def fixed_uuid():
    """Fixed UUID for reproducible tests."""
    return "test-uuid-12345678-1234-1234-1234-123456789abc"


# =============================================================================
# Node/Endpoint Fixtures (FR-001)
# =============================================================================

@pytest.fixture
def sample_relay_node():
    """Sample Relay node for testing."""
    return {
        "id": f"relay-{faker.uuid4()}",
        "type": "relay",
        "tier": "L0",
        "region": faker.random_element(["US", "EU", "APAC", "CN"]),
        "model_family": None,
        "endpoint_url": f"https://relay-{faker.domain_name()}",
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
        "last_heartbeat": datetime.utcnow().isoformat(),
        "capabilities": ["relay", "routing"]
    }


@pytest.fixture
def sample_exit_node():
    """Sample Exit node for testing."""
    return {
        "id": f"exit-{faker.uuid4()}",
        "type": "exit",
        "tier": "L1",
        "region": "US",
        "model_family": "gpt",
        "endpoint_url": f"https://exit-{faker.domain_name()}",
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
        "last_heartbeat": datetime.utcnow().isoformat(),
        "capabilities": ["exit", "gpt", "claude"]
    }


@pytest.fixture
def sample_sha_node():
    """Sample SHA node for testing."""
    return {
        "id": f"sha-{faker.uuid4()}",
        "type": "sha_api",
        "tier": "L2",
        "region": "US",
        "model_family": "gpt",
        "endpoint_url": f"https://sha-{faker.domain_name()}",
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
        "last_heartbeat": datetime.utcnow().isoformat(),
        "capabilities": ["sha", "gpt", "claude", "gemini", "kimi", "deepseek", "doubao"],
        "account_pool": {
            "active": "acc-active-001",
            "standby": ["acc-standby-001", "acc-standby-002"],
            "health_check_interval_sec": 30
        }
    }


@pytest.fixture
def sample_node_list(sample_relay_node, sample_exit_node, sample_sha_node):
    """List of sample nodes for testing."""
    return [sample_relay_node, sample_exit_node, sample_sha_node]


# =============================================================================
# Session Fixtures (FR-004)
# =============================================================================

@pytest.fixture
def sample_session_new():
    """Sample session in NEW state."""
    return {
        "id": f"session-{faker.uuid4()}",
        "tier": "L2",
        "needs": {"residential": True, "sha": True},
        "budget_nc": 120,
        "quota": 1000,
        "state": "NEW",
        "client_id": f"client-{faker.uuid4()}",
        "target_region": "US",
        "model_family": "gpt",
        "latency_budget_ms": 800,
        "created_at": datetime.utcnow().isoformat(),
        "updated_at": datetime.utcnow().isoformat()
    }


@pytest.fixture
def sample_session_discovered(sample_session_new):
    """Sample session in DISCOVERED state."""
    session = sample_session_new.copy()
    session["state"] = "DISCOVERED"
    session["endpoint_id"] = "exit-test-001"
    session["discovered_at"] = datetime.utcnow().isoformat()
    return session


@pytest.fixture
def sample_session_established(sample_session_discovered):
    """Sample session in ESTABLISHED state."""
    session = sample_session_discovered.copy()
    session["state"] = "ESTABLISHED"
    session["handshake_at"] = datetime.utcnow().isoformat()
    session["budget_signature"] = "sig-test-001"
    session["prepay_nc"] = 50
    return session


@pytest.fixture
def sample_session_running(sample_session_established):
    """Sample session in RUNNING state."""
    session = sample_session_established.copy()
    session["state"] = "RUNNING"
    session["started_at"] = datetime.utcnow().isoformat()
    session["calls_made"] = 0
    session["tokens_consumed"] = 0
    return session


@pytest.fixture
def sample_session_closed(sample_session_running):
    """Sample session in CLOSED state."""
    session = sample_session_running.copy()
    session["state"] = "CLOSED"
    session["closed_at"] = datetime.utcnow().isoformat()
    session["total_calls"] = 10
    session["total_tokens"] = 5000
    session["actual_cost_nc"] = 45
    return session


# =============================================================================
# Ledger Fixtures (FR-007)
# =============================================================================

@pytest.fixture
def sample_ledger_entry():
    """Sample ledger entry for testing."""
    return {
        "id": f"ledger-{faker.uuid4()}",
        "session_id": f"session-{faker.uuid4()}",
        "client_id": f"client-{faker.uuid4()}",
        "host_id": f"host-{faker.uuid4()}",
        "amount_nc": 50,
        "type": "usage",
        "status": "pending",
        "created_at": datetime.utcnow().isoformat(),
        "metadata": {
            "calls": 10,
            "tokens": 5000,
            "model": "gpt-4"
        }
    }


@pytest.fixture
def sample_ledger_entries():
    """Multiple ledger entries for testing."""
    entries = []
    for i in range(10):
        entries.append({
            "id": f"ledger-{faker.uuid4()}",
            "session_id": f"session-{i:03d}",
            "client_id": "client-test-001",
            "host_id": f"host-{i % 3:03d}",
            "amount_nc": faker.random_int(10, 100),
            "type": faker.random_element(["usage", "refund", "penalty", "reward"]),
            "status": faker.random_element(["pending", "settled", "disputed"]),
            "created_at": datetime.utcnow().isoformat()
        })
    return entries


# =============================================================================
# Settlement Fixtures (FR-008)
# =============================================================================

@pytest.fixture
def sample_settlement_split():
    """Sample settlement split calculation."""
    return {
        "total_amount_nc": 1000,
        "host_share_nc": 850,
        "platform_share_nc": 100,
        "risk_pool_share_nc": 50,
        "host_id": "host-test-001",
        "period_start": (datetime.utcnow() - timedelta(days=1)).isoformat(),
        "period_end": datetime.utcnow().isoformat(),
        "entries_count": 100
    }


@pytest.fixture
def sample_claim():
    """Sample risk pool claim."""
    return {
        "id": f"claim-{faker.uuid4()}",
        "session_id": f"session-{faker.uuid4()}",
        "claimant_id": f"client-{faker.uuid4()}",
        "amount_nc": 100,
        "reason": "service_unavailable",
        "status": "pending",
        "evidence": {
            "error_logs": ["timeout at 2026-02-17T12:00:00Z"],
            "sla_violation": True
        },
        "created_at": datetime.utcnow().isoformat(),
        "resolved_at": None,
        "resolution": None
    }


# =============================================================================
# Circuit Breaker Fixtures (FR-009)
# =============================================================================

@pytest.fixture
def sample_circuit_breaker_config():
    """Sample circuit breaker configuration."""
    return {
        "host_id": "host-test-001",
        "level1_threshold": {
            "error_rate": 0.05,
            "latency_p95_ms": 500
        },
        "level2_threshold": {
            "error_rate": 0.15,
            "latency_p95_ms": 1000
        },
        "level3_threshold": {
            "error_rate": 0.30,
            "consecutive_failures": 10
        },
        "current_state": "closed",
        "failure_count": 0,
        "last_failure_time": None
    }


# =============================================================================
# Appeal Fixtures (FR-010)
# =============================================================================

@pytest.fixture
def sample_appeal_ticket():
    """Sample appeal ticket."""
    return {
        "id": f"appeal-{faker.uuid4()}",
        "session_id": f"session-{faker.uuid4()}",
        "appellant_id": f"client-{faker.uuid4()}",
        "respondent_id": f"host-{faker.uuid4()}",
        "type": "sla_violation",
        "description": "Service latency exceeded SLA threshold",
        "status": "open",
        "evidence": {
            "latency_metrics": {"p95": 500, "threshold": 200},
            "error_logs": ["timeout errors"]
        },
        "created_at": datetime.utcnow().isoformat(),
        "sla_deadline": (datetime.utcnow() + timedelta(days=7)).isoformat(),
        "resolved_at": None,
        "resolution": None,
        "penalty_applied": None
    }


# =============================================================================
# SLA Fixtures (FR-011)
# =============================================================================

@pytest.fixture
def sample_sla_metrics():
    """Sample SLA metrics for a host."""
    return {
        "host_id": "host-test-001",
        "period": "2026-W07",
        "availability": 0.998,
        "latency_p95_ms": 180,
        "appeal_success_rate": 0.97,
        "recovery_time_sec": 300,
        "dispute_rate": 0.003,
        "total_sessions": 10000,
        "failed_sessions": 20,
        "thresholds": {
            "min_availability": 0.995,
            "max_latency_p95_ms": 200,
            "min_appeal_success_rate": 0.95,
            "max_recovery_time_sec": 600,
            "max_dispute_rate": 0.01
        },
        "penalties": {
            "tier_downgrade": False,
            "reputation_deduction": 0,
            "stake_penalty_nc": 0,
            "rate_limit": None
        }
    }


# =============================================================================
# Audit Fixtures (FR-012)
# =============================================================================

@pytest.fixture
def sample_audit_receipt():
    """Sample audit receipt."""
    return {
        "session_id": f"session-{faker.uuid4()}",
        "usage_nc": 50,
        "route_summary": {
            "relay_id": "relay-001",
            "exit_id": "exit-001",
            "sha_id": "sha-001",
            "tier": "L2"
        },
        "rule_version": "v23.0",
        "rule_hash": "sha256:abc123...",
        "config_signature": "sig:def456...",
        "timestamp": datetime.utcnow().isoformat(),
        "signed": True,
        "signature": "receipt-sig:ghi789..."
    }


# =============================================================================
# Mock Fixtures
# =============================================================================

@pytest.fixture
def mock_registry_service():
    """Mock registry service for testing."""
    mock = MagicMock()
    mock.register.return_value = {"success": True, "node_id": "test-node-001"}
    mock.heartbeat.return_value = {"success": True}
    mock.discover.return_value = {"nodes": [], "total": 0}
    return mock


@pytest.fixture
def mock_ledger_service():
    """Mock ledger service for testing."""
    mock = MagicMock()
    mock.record_entry.return_value = {"success": True, "entry_id": "test-entry-001"}
    mock.get_balance.return_value = {"balance_nc": 1000}
    mock.settle.return_value = {"success": True, "settlement_id": "test-settle-001"}
    return mock


@pytest.fixture
def mock_session_service():
    """Mock session service for testing."""
    mock = MagicMock()
    mock.create_session.return_value = {"session_id": "test-session-001", "state": "NEW"}
    mock.discover.return_value = {"state": "DISCOVERED"}
    mock.handshake.return_value = {"state": "ESTABLISHED"}
    mock.invoke.return_value = {"state": "RUNNING", "response": "test"}
    mock.close.return_value = {"state": "CLOSED"}
    return mock


# =============================================================================
# Helper Functions
# =============================================================================

def generate_signature(data: Dict[str, Any], secret: str = "test-secret") -> str:
    """Generate a test signature for data."""
    payload = json.dumps(data, sort_keys=True)
    return hashlib.sha256(f"{payload}:{secret}".encode()).hexdigest()


def calculate_routing_score(node: Dict[str, Any], requirements: Dict[str, Any]) -> float:
    """Calculate routing score for testing."""
    score = 0.0
    
    # Reputation score (40%)
    score += node.get("reputation", {}).get("score", 0) * 0.4
    
    # SLA availability (30%)
    score += node.get("sla", {}).get("availability", 0) * 100 * 0.3
    
    # Latency inverse (20%) - lower is better
    latency = node.get("sla", {}).get("p95_latency_ms", 1000)
    score += max(0, (1000 - latency) / 1000 * 100) * 0.2
    
    # Stake ratio (10%)
    score += min(100, node.get("stake_nc", 0) / 1000) * 0.1
    
    return round(score, 2)


# =============================================================================
# Async Fixtures
# =============================================================================

@pytest_asyncio.fixture
async def async_test_client():
    """Async test client fixture."""
    # This would typically create an actual HTTP client
    client = Mock()
    client.get = Mock(return_value=Mock(status_code=200, json=Mock(return_value={})))
    client.post = Mock(return_value=Mock(status_code=200, json=Mock(return_value={})))
    return client


# =============================================================================
# Database Fixtures (using testcontainers)
# =============================================================================

@pytest.fixture(scope="session")
def db_container():
    """Database container fixture - would use testcontainers in real setup."""
    # Placeholder for testcontainers integration
    # from testcontainers.postgres import PostgresContainer
    # with PostgresContainer("postgres:15") as postgres:
    #     yield postgres.get_connection_url()
    yield "postgresql://test:test@localhost:5432/neutralnet_test"


@pytest.fixture
def db_session(db_container):
    """Database session fixture."""
    # Placeholder for actual database session management
    yield Mock()


# =============================================================================
# Event Loop Fixture
# =============================================================================

@pytest.fixture(scope="session")
def event_loop():
    """Create an instance of the default event loop for the test session."""
    loop = asyncio.get_event_loop_policy().new_event_loop()
    yield loop
    loop.close()

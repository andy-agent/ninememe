"""
Session Fixtures for NeutralNet Testing

Provides sample session data for testing state machine and lifecycle.
All data uses fixed seeds for reproducible tests.
"""

from datetime import datetime
from typing import Dict, List, Any, Optional

# Fixed timestamp for reproducibility
FIXED_TIMESTAMP = datetime(2026, 2, 17, 12, 0, 0)


def get_sample_session_new(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in NEW state.
    
    This is the initial state when a session is created.
    """
    return {
        "id": session_id,
        "tier": "L2",
        "needs": {
            "residential": True,
            "sha": True
        },
        "budget_nc": 120,
        "quota": 1000,
        "state": "NEW",
        "client_id": "client-test-001",
        "target_region": "US",
        "model_family": "gpt",
        "latency_budget_ms": 800,
        "created_at": FIXED_TIMESTAMP.isoformat(),
        "updated_at": FIXED_TIMESTAMP.isoformat(),
        "history": [
            {
                "event": "init",
                "from": None,
                "to": "NEW",
                "timestamp": FIXED_TIMESTAMP.isoformat()
            }
        ]
    }


def get_sample_session_discovered(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in DISCOVERED state.
    
    Session has discovered available nodes.
    """
    session = get_sample_session_new(session_id)
    session["state"] = "DISCOVERED"
    session["endpoint_id"] = "exit-test-001"
    session["discovered_at"] = FIXED_TIMESTAMP.isoformat()
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "discover",
        "from": "NEW",
        "to": "DISCOVERED",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_handshake_pending(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in HANDSHAKE_PENDING state.
    
    Economic handshake is in progress.
    """
    session = get_sample_session_discovered(session_id)
    session["state"] = "HANDSHAKE_PENDING"
    session["handshake_init_at"] = FIXED_TIMESTAMP.isoformat()
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "handshake_init",
        "from": "DISCOVERED",
        "to": "HANDSHAKE_PENDING",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_established(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in ESTABLISHED state.
    
    Economic handshake completed successfully.
    """
    session = get_sample_session_handshake_pending(session_id)
    session["state"] = "ESTABLISHED"
    session["handshake_at"] = FIXED_TIMESTAMP.isoformat()
    session["budget_signature"] = "sig-test-001"
    session["prepay_nc"] = 50
    session["quota"] = 1200  # Updated after handshake
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "handshake_success",
        "from": "HANDSHAKE_PENDING",
        "to": "ESTABLISHED",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_running(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in RUNNING state.
    
    Session is actively processing requests.
    """
    session = get_sample_session_established(session_id)
    session["state"] = "RUNNING"
    session["started_at"] = FIXED_TIMESTAMP.isoformat()
    session["calls_made"] = 0
    session["tokens_consumed"] = 0
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "first_invoke",
        "from": "ESTABLISHED",
        "to": "RUNNING",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_active(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in RUNNING state with activity.
    
    Session has processed some requests.
    """
    session = get_sample_session_running(session_id)
    session["calls_made"] = 10
    session["tokens_consumed"] = 5000
    session["actual_cost_nc"] = 35
    return session


def get_sample_session_settling(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in SETTLING state.
    
    Session is closing and settling payments.
    """
    session = get_sample_session_active(session_id)
    session["state"] = "SETTLING"
    session["close_initiated_at"] = FIXED_TIMESTAMP.isoformat()
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "close_initiated",
        "from": "RUNNING",
        "to": "SETTLING",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_closed(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session in CLOSED state.
    
    Session completed successfully.
    """
    session = get_sample_session_settling(session_id)
    session["state"] = "CLOSED"
    session["closed_at"] = FIXED_TIMESTAMP.isoformat()
    session["total_calls"] = 10
    session["total_tokens"] = 5000
    session["actual_cost_nc"] = 45
    session["refund_nc"] = 5  # Budget 50 - Cost 45
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": "settlement_complete",
        "from": "SETTLING",
        "to": "CLOSED",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_failed(
    session_id: str = "session-test-001",
    failure_reason: str = "runtime_error"
) -> Dict[str, Any]:
    """
    Get a sample session in FAILED state.
    
    Session failed at some point.
    """
    session = get_sample_session_running(session_id)
    session["state"] = "FAILED"
    session["failed_at"] = FIXED_TIMESTAMP.isoformat()
    session["failure_reason"] = failure_reason
    session["failure_event"] = "invoke_failed"
    session["updated_at"] = FIXED_TIMESTAMP.isoformat()
    session["history"].append({
        "event": failure_reason,
        "from": "RUNNING",
        "to": "FAILED",
        "timestamp": FIXED_TIMESTAMP.isoformat()
    })
    return session


def get_sample_session_lifecycle_events() -> List[Dict[str, Any]]:
    """
    Get a complete lifecycle event history for replay testing.
    """
    return [
        {"event": "discover", "to": "DISCOVERED"},
        {"event": "handshake_init", "to": "HANDSHAKE_PENDING"},
        {"event": "handshake_success", "to": "ESTABLISHED"},
        {"event": "first_invoke", "to": "RUNNING"},
        {"event": "close_initiated", "to": "SETTLING"},
        {"event": "settlement_complete", "to": "CLOSED"},
    ]


def get_sample_session_with_appeal(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample session with an active appeal.
    """
    session = get_sample_session_closed(session_id)
    session["appeal"] = {
        "id": f"appeal-{session_id}",
        "type": "sla_violation",
        "status": "open",
        "description": "Service latency exceeded SLA threshold",
        "created_at": FIXED_TIMESTAMP.isoformat(),
        "evidence": {
            "latency_metrics": {"p95": 500, "threshold": 200},
            "error_logs": ["timeout at 2026-02-17T12:00:00Z"]
        }
    }
    return session


def get_sample_handshake_request() -> Dict[str, Any]:
    """
    Get a sample handshake request.
    """
    return {
        "client_id": "client-test-001",
        "budget_nc": 120,
        "budget_signature": "sig-test-001",
        "prepay_nc": 50,
        "target_region": "US",
        "model_family": "gpt",
        "stake_neut": 1000,
        "reputation_score": 0.95
    }


def get_sample_handshake_response() -> Dict[str, Any]:
    """
    Get a sample handshake response.
    """
    return {
        "session_id": "session-test-001",
        "quota": 1200,
        "challenge_type": "none",
        "challenge_params": {},
        "approved": True
    }


def get_sample_invoke_request() -> Dict[str, Any]:
    """
    Get a sample invoke request.
    """
    return {
        "session_id": "session-test-001",
        "model": "gpt-4",
        "messages": [
            {"role": "system", "content": "You are a helpful assistant."},
            {"role": "user", "content": "Hello, world!"}
        ],
        "temperature": 0.7,
        "max_tokens": 1000
    }


def get_sample_invoke_response() -> Dict[str, Any]:
    """
    Get a sample invoke response.
    """
    return {
        "session_id": "session-test-001",
        "model": "gpt-4",
        "choices": [
            {
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": "Hello! How can I help you today?"
                },
                "finish_reason": "stop"
            }
        ],
        "usage": {
            "prompt_tokens": 20,
            "completion_tokens": 10,
            "total_tokens": 30
        },
        "cost_nc": 0.5
    }

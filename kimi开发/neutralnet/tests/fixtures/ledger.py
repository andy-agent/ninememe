"""
Ledger Fixtures for NeutralNet Testing

Provides sample ledger data for testing settlement and consistency.
All data uses fixed seeds for reproducible tests.
"""

from datetime import datetime, timedelta
from typing import Dict, List, Any

# Fixed timestamp for reproducibility
FIXED_TIMESTAMP = datetime(2026, 2, 17, 12, 0, 0)


def get_sample_ledger_entry(entry_id: str = "ledger-test-001") -> Dict[str, Any]:
    """
    Get a sample ledger entry.
    
    Represents a single transaction in the ledger.
    """
    return {
        "id": entry_id,
        "session_id": "session-test-001",
        "client_id": "client-test-001",
        "host_id": "host-test-001",
        "amount_nc": 50,
        "type": "usage",
        "status": "pending",
        "created_at": FIXED_TIMESTAMP.isoformat(),
        "updated_at": FIXED_TIMESTAMP.isoformat(),
        "metadata": {
            "calls": 10,
            "tokens": 5000,
            "model": "gpt-4",
            "tier": "L2"
        }
    }


def get_sample_ledger_entries(count: int = 10) -> List[Dict[str, Any]]:
    """
    Get multiple ledger entries for batch testing.
    """
    entries = []
    entry_types = ["usage", "refund", "penalty", "reward"]
    statuses = ["pending", "settled", "disputed"]
    
    for i in range(count):
        entries.append({
            "id": f"ledger-test-{i:03d}",
            "session_id": f"session-test-{i:03d}",
            "client_id": f"client-test-{i % 5:03d}",
            "host_id": f"host-test-{i % 3:03d}",
            "amount_nc": 10 + (i * 5),
            "type": entry_types[i % len(entry_types)],
            "status": statuses[i % len(statuses)],
            "created_at": (FIXED_TIMESTAMP + timedelta(minutes=i)).isoformat(),
            "updated_at": (FIXED_TIMESTAMP + timedelta(minutes=i)).isoformat(),
            "metadata": {
                "calls": i + 1,
                "tokens": (i + 1) * 500,
                "model": "gpt-4" if i % 2 == 0 else "claude-3"
            }
        })
    
    return entries


def get_sample_settlement_split() -> Dict[str, Any]:
    """
    Get a sample settlement split calculation.
    
    Shows how revenue is split between host, platform, and risk pool.
    """
    total = 1000
    host_share = int(total * 0.85)  # 85%
    platform_share = int(total * 0.10)  # 10%
    risk_pool_share = total - host_share - platform_share  # 5%
    
    return {
        "total_amount_nc": total,
        "host_share_nc": host_share,
        "platform_share_nc": platform_share,
        "risk_pool_share_nc": risk_pool_share,
        "host_id": "host-test-001",
        "period_start": (FIXED_TIMESTAMP - timedelta(days=1)).isoformat(),
        "period_end": FIXED_TIMESTAMP.isoformat(),
        "entries_count": 100,
        "settlement_id": "settlement-test-001",
        "status": "pending",
        "created_at": FIXED_TIMESTAMP.isoformat()
    }


def get_sample_claim(claim_id: str = "claim-test-001") -> Dict[str, Any]:
    """
    Get a sample risk pool claim.
    
    Represents a claim against the risk pool for service issues.
    """
    return {
        "id": claim_id,
        "session_id": "session-test-001",
        "claimant_id": "client-test-001",
        "amount_nc": 100,
        "reason": "service_unavailable",
        "status": "pending",
        "evidence": {
            "error_logs": ["timeout at 2026-02-17T12:00:00Z"],
            "sla_violation": True,
            "availability_during_session": 0.85
        },
        "created_at": FIXED_TIMESTAMP.isoformat(),
        "resolved_at": None,
        "resolution": None,
        "payout_nc": None
    }


def get_sample_balance(client_id: str = "client-test-001") -> Dict[str, Any]:
    """
    Get a sample client balance.
    """
    return {
        "client_id": client_id,
        "balance_nc": 10000,
        "frozen_nc": 500,
        "available_nc": 9500,
        "last_updated": FIXED_TIMESTAMP.isoformat()
    }


def get_sample_budget_frozen(session_id: str = "session-test-001") -> Dict[str, Any]:
    """
    Get a sample frozen budget record.
    """
    return {
        "session_id": session_id,
        "client_id": "client-test-001",
        "frozen_nc": 50,
        "frozen_at": FIXED_TIMESTAMP.isoformat(),
        "status": "frozen",
        "released_at": None,
        "consumed_nc": None
    }


def get_sample_netting_settlement() -> Dict[str, Any]:
    """
    Get a sample netting settlement.
    
    Shows multi-party netting for efficient settlement.
    """
    return {
        "settlement_id": "netting-test-001",
        "period": "2026-W07",
        "participants": [
            {"id": "host-001", "type": "host", "net_amount_nc": 500},
            {"id": "host-002", "type": "host", "net_amount_nc": -200},
            {"id": "client-001", "type": "client", "net_amount_nc": -300},
        ],
        "gross_volume_nc": 1000,
        "net_volume_nc": 0,
        "transaction_count": 50,
        "status": "completed",
        "created_at": FIXED_TIMESTAMP.isoformat(),
        "completed_at": (FIXED_TIMESTAMP + timedelta(hours=1)).isoformat()
    }


def get_sample_wal_entry() -> Dict[str, Any]:
    """
    Get a sample Write-Ahead Log entry.
    
    Used for ledger recovery testing.
    """
    return {
        "lsn": 1001,  # Log Sequence Number
        "timestamp": FIXED_TIMESTAMP.isoformat(),
        "operation": "INSERT",
        "table": "ledger_entries",
        "data": {
            "id": "ledger-test-001",
            "session_id": "session-test-001",
            "amount_nc": 50,
            "type": "usage"
        },
        "checksum": "sha256:abc123...",
        "committed": True
    }


def get_sample_audit_trail(session_id: str = "session-test-001") -> List[Dict[str, Any]]:
    """
    Get a sample audit trail for a session.
    """
    return [
        {
            "timestamp": FIXED_TIMESTAMP.isoformat(),
            "event": "session_created",
            "data": {"session_id": session_id, "budget_nc": 120}
        },
        {
            "timestamp": (FIXED_TIMESTAMP + timedelta(seconds=1)).isoformat(),
            "event": "budget_frozen",
            "data": {"amount_nc": 50, "tx_id": "tx-001"}
        },
        {
            "timestamp": (FIXED_TIMESTAMP + timedelta(minutes=5)).isoformat(),
            "event": "usage_recorded",
            "data": {"calls": 10, "tokens": 5000, "cost_nc": 45}
        },
        {
            "timestamp": (FIXED_TIMESTAMP + timedelta(minutes=6)).isoformat(),
            "event": "settlement_completed",
            "data": {"final_cost_nc": 45, "refund_nc": 5}
        }
    ]

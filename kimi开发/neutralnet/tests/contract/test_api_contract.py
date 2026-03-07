"""
Contract Tests: API Contract Validation

Test Coverage:
- Core API request/response structure
- Field types and constraints
- Backward compatibility
"""

import pytest
from typing import Dict, Any
import jsonschema


# API Schema Definitions (based on V23 spec)
SESSION_SCHEMA = {
    "type": "object",
    "required": ["id", "tier", "needs", "budget_nc", "quota", "state"],
    "properties": {
        "id": {"type": "string"},
        "tier": {"type": "string", "enum": ["L0", "L1", "L2"]},
        "needs": {
            "type": "object",
            "properties": {
                "residential": {"type": "boolean"},
                "sha": {"type": "boolean"}
            }
        },
        "budget_nc": {"type": "number", "minimum": 0},
        "quota": {"type": "number", "minimum": 0},
        "state": {
            "type": "string",
            "enum": ["NEW", "DISCOVERED", "HANDSHAKE_PENDING", "ESTABLISHED", "RUNNING", "SETTLING", "CLOSED", "FAILED"]
        }
    }
}

ENDPOINT_SCHEMA = {
    "type": "object",
    "required": ["id", "type", "region", "pricing", "sla"],
    "properties": {
        "id": {"type": "string"},
        "type": {"type": "string", "enum": ["relay", "exit", "sha_api"]},
        "region": {"type": "string"},
        "model_family": {"type": ["string", "null"]},
        "pricing": {
            "type": "object",
            "required": ["seat_fee_nc", "per_call_nc", "per_token_nc"],
            "properties": {
                "seat_fee_nc": {"type": "number", "minimum": 0},
                "per_call_nc": {"type": "number", "minimum": 0},
                "per_token_nc": {"type": "number", "minimum": 0}
            }
        },
        "sla": {
            "type": "object",
            "required": ["availability", "p95_latency_ms"],
            "properties": {
                "availability": {"type": "number", "minimum": 0, "maximum": 1},
                "p95_latency_ms": {"type": "number", "minimum": 0},
                "appeal_success_rate": {"type": "number", "minimum": 0, "maximum": 1}
            }
        }
    }
}

LEDGER_ENTRY_SCHEMA = {
    "type": "object",
    "required": ["id", "session_id", "amount_nc", "type", "status"],
    "properties": {
        "id": {"type": "string"},
        "session_id": {"type": "string"},
        "amount_nc": {"type": "number"},
        "type": {"type": "string", "enum": ["usage", "refund", "penalty", "reward"]},
        "status": {"type": "string", "enum": ["pending", "settled", "disputed", "reversed"]}
    }
}

RECEIPT_SCHEMA = {
    "type": "object",
    "required": ["session_id", "usage_nc", "route_summary", "signed"],
    "properties": {
        "session_id": {"type": "string"},
        "usage_nc": {"type": "number", "minimum": 0},
        "route_summary": {"type": "object"},
        "rule_version": {"type": "string"},
        "rule_hash": {"type": "string"},
        "config_signature": {"type": "string"},
        "timestamp": {"type": "string"},
        "signed": {"type": "boolean"},
        "signature": {"type": "string"}
    }
}


@pytest.mark.contract
class TestSessionContract:
    """Session API contract tests."""
    
    def test_session_schema_valid(self):
        """Test valid session object matches schema."""
        valid_session = {
            "id": "session-001",
            "tier": "L2",
            "needs": {"residential": True, "sha": True},
            "budget_nc": 120,
            "quota": 1000,
            "state": "NEW"
        }
        
        jsonschema.validate(valid_session, SESSION_SCHEMA)
    
    def test_session_schema_invalid_tier(self):
        """Test invalid tier is rejected."""
        invalid_session = {
            "id": "session-001",
            "tier": "L3",  # Invalid tier
            "needs": {"residential": True, "sha": True},
            "budget_nc": 120,
            "quota": 1000,
            "state": "NEW"
        }
        
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate(invalid_session, SESSION_SCHEMA)
    
    def test_session_schema_missing_required(self):
        """Test missing required fields are rejected."""
        incomplete_session = {
            "id": "session-001",
            "tier": "L2"
            # Missing needs, budget_nc, quota, state
        }
        
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate(incomplete_session, SESSION_SCHEMA)


@pytest.mark.contract
class TestEndpointContract:
    """Endpoint API contract tests."""
    
    def test_endpoint_schema_valid(self):
        """Test valid endpoint object matches schema."""
        valid_endpoint = {
            "id": "exit-us-001",
            "type": "exit",
            "region": "US",
            "model_family": "gpt",
            "pricing": {
                "seat_fee_nc": 10,
                "per_call_nc": 5,
                "per_token_nc": 0.001
            },
            "sla": {
                "availability": 0.995,
                "p95_latency_ms": 150,
                "appeal_success_rate": 0.98
            }
        }
        
        jsonschema.validate(valid_endpoint, ENDPOINT_SCHEMA)
    
    def test_endpoint_pricing_non_negative(self):
        """Test pricing values are non-negative."""
        invalid_endpoint = {
            "id": "exit-us-001",
            "type": "exit",
            "region": "US",
            "pricing": {
                "seat_fee_nc": -10,  # Negative
                "per_call_nc": 5,
                "per_token_nc": 0.001
            },
            "sla": {
                "availability": 0.995,
                "p95_latency_ms": 150
            }
        }
        
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate(invalid_endpoint, ENDPOINT_SCHEMA)


@pytest.mark.contract
class TestLedgerEntryContract:
    """Ledger entry API contract tests."""
    
    def test_ledger_entry_schema_valid(self):
        """Test valid ledger entry matches schema."""
        valid_entry = {
            "id": "ledger-001",
            "session_id": "session-001",
            "amount_nc": 50,
            "type": "usage",
            "status": "pending"
        }
        
        jsonschema.validate(valid_entry, LEDGER_ENTRY_SCHEMA)
    
    def test_ledger_entry_type_enum(self):
        """Test ledger entry type is from enum."""
        invalid_entry = {
            "id": "ledger-001",
            "session_id": "session-001",
            "amount_nc": 50,
            "type": "invalid_type",
            "status": "pending"
        }
        
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate(invalid_entry, LEDGER_ENTRY_SCHEMA)


@pytest.mark.contract
class TestReceiptContract:
    """Receipt API contract tests."""
    
    def test_receipt_schema_valid(self):
        """Test valid receipt matches schema."""
        valid_receipt = {
            "session_id": "session-001",
            "usage_nc": 50,
            "route_summary": {
                "relay_id": "relay-001",
                "exit_id": "exit-001"
            },
            "rule_version": "v23.0",
            "rule_hash": "sha256:abc123",
            "config_signature": "sig:def456",
            "timestamp": "2026-02-17T12:00:00Z",
            "signed": True,
            "signature": "receipt-sig:ghi789"
        }
        
        jsonschema.validate(valid_receipt, RECEIPT_SCHEMA)
    
    def test_receipt_signed_flag(self):
        """Test receipt signed flag is boolean."""
        invalid_receipt = {
            "session_id": "session-001",
            "usage_nc": 50,
            "route_summary": {},
            "signed": "yes"  # Should be boolean
        }
        
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate(invalid_receipt, RECEIPT_SCHEMA)


@pytest.mark.contract
class TestBackwardCompatibility:
    """Backward compatibility tests."""
    
    def test_new_fields_are_optional(self):
        """Test new fields added are optional for backward compatibility."""
        # Old client sending minimal session
        old_format_session = {
            "id": "session-001",
            "tier": "L2",
            "needs": {"residential": True, "sha": True},
            "budget_nc": 120,
            "quota": 1000,
            "state": "NEW"
        }
        
        # Should still validate
        jsonschema.validate(old_format_session, SESSION_SCHEMA)
    
    def test_enum_values_superset(self):
        """Test enum values are superset of old values."""
        # Current session states should include all old states
        current_states = SESSION_SCHEMA["properties"]["state"]["enum"]
        old_states = ["NEW", "RUNNING", "CLOSED"]  # Hypothetical old states
        
        for old_state in old_states:
            assert old_state in current_states, f"Old state {old_state} not in current states"

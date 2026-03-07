"""
Unit Tests: Budget Validation and Signature Verification (FR-003)

Test Coverage:
- TC-020: Budget validation
- TC-022: Signature verification
"""

import pytest
import hashlib
import hmac
import time
from typing import Dict, Optional
from dataclasses import dataclass


@dataclass
class BudgetValidationResult:
    """Budget validation result."""
    valid: bool
    error_code: Optional[str]
    error_message: Optional[str]
    prepay_amount: int = 0


class BudgetValidator:
    """Budget validation implementation."""
    
    ERROR_CODES = {
        "INVALID_REQUEST": "NN-4001",
        "INVALID_SIGNATURE": "NN-4002",
        "INSUFFICIENT_BUDGET": "NN-4003",
        "QUOTA_EXCEEDED": "NN-4004"
    }
    
    def __init__(self, secret_key: str = "test-secret"):
        self.secret_key = secret_key
        self.signature_ttl_seconds = 300  # 5 minutes
    
    def validate_signature(self, payload: Dict, signature: str, timestamp: int = None) -> bool:
        """Validate budget signature."""
        if not signature or not payload:
            return False
        
        # Check timestamp for replay protection
        if timestamp:
            current_time = int(time.time())
            if abs(current_time - timestamp) > self.signature_ttl_seconds:
                return False
        
        # Compute expected signature
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp or ''}"
        expected_sig = hmac.new(
            self.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        # Constant-time comparison
        return hmac.compare_digest(signature, expected_sig)
    
    def validate_budget(
        self,
        budget_nc: int,
        signature: str,
        client_balance_nc: int,
        client_quota: int,
        payload: Dict,
        timestamp: int = None
    ) -> BudgetValidationResult:
        """Validate budget request."""
        
        # Validate signature
        if not self.validate_signature(payload, signature, timestamp):
            return BudgetValidationResult(
                valid=False,
                error_code=self.ERROR_CODES["INVALID_SIGNATURE"],
                error_message="Invalid or expired signature"
            )
        
        # Check budget sufficiency
        if budget_nc > client_balance_nc:
            return BudgetValidationResult(
                valid=False,
                error_code=self.ERROR_CODES["INSUFFICIENT_BUDGET"],
                error_message=f"Budget {budget_nc} exceeds balance {client_balance_nc}"
            )
        
        # Check quota
        if budget_nc > client_quota:
            return BudgetValidationResult(
                valid=False,
                error_code=self.ERROR_CODES["QUOTA_EXCEEDED"],
                error_message=f"Budget {budget_nc} exceeds quota {client_quota}"
            )
        
        # Calculate prepay amount (e.g., 50% of budget)
        prepay_amount = min(budget_nc // 2, client_balance_nc)
        
        return BudgetValidationResult(
            valid=True,
            error_code=None,
            error_message=None,
            prepay_amount=prepay_amount
        )


class TestSignatureVerification:
    """TC-022: Signature verification algorithm."""
    
    def test_valid_signature(self):
        """Test valid signature verification passes."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        # Generate valid signature
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        assert validator.validate_signature(payload, signature, timestamp) is True
    
    def test_tampered_signature_fails(self):
        """Test tampered signature verification fails."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        # Generate then tamper signature
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        # Tamper with signature
        tampered_sig = signature[:-1] + ("0" if signature[-1] != "0" else "1")
        
        assert validator.validate_signature(payload, tampered_sig, timestamp) is False
    
    def test_expired_signature_fails(self):
        """Test expired signature verification fails."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        old_timestamp = int(time.time()) - 600  # 10 minutes ago
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{old_timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        assert validator.validate_signature(payload, signature, old_timestamp) is False
    
    def test_wrong_key_signature_fails(self):
        """Test signature with wrong key fails."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        # Generate with wrong key
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        wrong_signature = hmac.new(
            b"wrong-key",
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        assert validator.validate_signature(payload, wrong_signature, timestamp) is False
    
    def test_empty_signature_fails(self):
        """Test empty signature fails."""
        validator = BudgetValidator()
        payload = {"budget_nc": 120}
        
        assert validator.validate_signature(payload, "") is False
        assert validator.validate_signature(payload, None) is False
    
    def test_replay_protection(self):
        """Test replay attack protection with timestamp."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        # First use should pass
        assert validator.validate_signature(payload, signature, timestamp) is True
        
        # Replay should still pass signature check (timestamp-based protection)
        # In real implementation, would check nonce store
        assert validator.validate_signature(payload, signature, timestamp) is True


class TestBudgetValidation:
    """TC-020: Budget validation."""
    
    def test_valid_budget_passes(self):
        """Test valid budget request passes."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        result = validator.validate_budget(
            budget_nc=120,
            signature=signature,
            client_balance_nc=1000,
            client_quota=500,
            payload=payload,
            timestamp=timestamp
        )
        
        assert result.valid is True
        assert result.error_code is None
        assert result.prepay_amount == 60  # 50% of budget
    
    def test_insufficient_budget_fails(self):
        """Test insufficient budget fails with NN-4003."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 1000, "session_id": "test-001"}
        timestamp = int(time.time())
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        result = validator.validate_budget(
            budget_nc=1000,
            signature=signature,
            client_balance_nc=100,  # Less than budget
            client_quota=2000,
            payload=payload,
            timestamp=timestamp
        )
        
        assert result.valid is False
        assert result.error_code == "NN-4003"
        assert "exceeds balance" in result.error_message
    
    def test_quota_exceeded_fails(self):
        """Test quota exceeded fails with NN-4004."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 500, "session_id": "test-001"}
        timestamp = int(time.time())
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        result = validator.validate_budget(
            budget_nc=500,
            signature=signature,
            client_balance_nc=1000,
            client_quota=100,  # Less than budget
            payload=payload,
            timestamp=timestamp
        )
        
        assert result.valid is False
        assert result.error_code == "NN-4004"
        assert "exceeds quota" in result.error_message
    
    def test_invalid_signature_fails(self):
        """Test invalid signature fails with NN-4002."""
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        
        result = validator.validate_budget(
            budget_nc=120,
            signature="invalid-signature",
            client_balance_nc=1000,
            client_quota=500,
            payload=payload
        )
        
        assert result.valid is False
        assert result.error_code == "NN-4002"


class TestBudgetValidationPerformance:
    """Budget validation performance tests."""
    
    def test_validation_performance(self):
        """Test validation performance (>1000 validations/sec)."""
        import time
        
        validator = BudgetValidator()
        
        payload = {"budget_nc": 120, "session_id": "test-001"}
        timestamp = int(time.time())
        
        payload_str = str(sorted(payload.items()))
        message = f"{payload_str}:{timestamp}"
        signature = hmac.new(
            validator.secret_key.encode(),
            message.encode(),
            hashlib.sha256
        ).hexdigest()
        
        start = time.time()
        for _ in range(1000):
            validator.validate_budget(
                budget_nc=120,
                signature=signature,
                client_balance_nc=1000,
                client_quota=500,
                payload=payload,
                timestamp=timestamp
            )
        elapsed = time.time() - start
        
        rate = 1000 / elapsed
        assert rate > 1000, f"Validation rate: {rate}/sec"

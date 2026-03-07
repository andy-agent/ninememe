"""
Contract Tests: Error Code Validation

Test Coverage:
- Error code format and structure
- Error code uniqueness
- Error message consistency
"""

import pytest
from typing import Dict, Set
import re


# Error Code Definitions (from V23 spec)
ERROR_CODES = {
    # 4xx Client Errors
    "NN-4001": {"message": "Invalid Request", "http_status": 400, "retryable": False},
    "NN-4002": {"message": "Invalid Signature", "http_status": 400, "retryable": False},
    "NN-4003": {"message": "Insufficient Budget", "http_status": 400, "retryable": False},
    "NN-4004": {"message": "Quota Exceeded", "http_status": 429, "retryable": True},
    
    # 5xx Server Errors
    "NN-5001": {"message": "Registry Unavailable", "http_status": 503, "retryable": True},
    "NN-5002": {"message": "Ledger Inconsistency", "http_status": 500, "retryable": False},
    "NN-5003": {"message": "SHA Provider Error", "http_status": 502, "retryable": True},
}


class ErrorCodeValidator:
    """Error code validator."""
    
    ERROR_CODE_PATTERN = re.compile(r"^NN-\d{4}$")
    
    @classmethod
    def validate_format(cls, code: str) -> bool:
        """Validate error code format."""
        return bool(cls.ERROR_CODE_PATTERN.match(code))
    
    @classmethod
    def validate_structure(cls, code: str, details: Dict) -> bool:
        """Validate error code structure."""
        required_fields = ["message", "http_status", "retryable"]
        return all(field in details for field in required_fields)
    
    @classmethod
    def get_http_status(cls, code: str) -> int:
        """Get HTTP status for error code."""
        return ERROR_CODES.get(code, {}).get("http_status", 500)
    
    @classmethod
    def is_retryable(cls, code: str) -> bool:
        """Check if error is retryable."""
        return ERROR_CODES.get(code, {}).get("retryable", False)


@pytest.mark.contract
class TestErrorCodeFormat:
    """Error code format tests."""
    
    def test_all_codes_match_pattern(self):
        """Test all error codes match NN-XXXX pattern."""
        for code in ERROR_CODES:
            assert ErrorCodeValidator.validate_format(code), \
                f"Error code {code} does not match pattern NN-XXXX"
    
    def test_invalid_code_format_rejected(self):
        """Test invalid code formats are rejected."""
        invalid_codes = [
            "NN-001",      # Too few digits
            "NN-00001",    # Too many digits
            "NN-40001",    # Too many digits
            "NN-ABCD",     # Non-numeric
            "4001",        # Missing prefix
            "XX-4001",     # Wrong prefix
        ]
        
        for code in invalid_codes:
            assert not ErrorCodeValidator.validate_format(code), \
                f"Invalid code {code} should be rejected"
    
    def test_code_uniqueness(self):
        """Test error codes are unique."""
        codes = list(ERROR_CODES.keys())
        assert len(codes) == len(set(codes)), "Error codes must be unique"


@pytest.mark.contract
class TestErrorCodeStructure:
    """Error code structure tests."""
    
    def test_all_codes_have_required_fields(self):
        """Test all error codes have required fields."""
        for code, details in ERROR_CODES.items():
            assert ErrorCodeValidator.validate_structure(code, details), \
                f"Error code {code} missing required fields"
    
    def test_http_status_valid(self):
        """Test HTTP status codes are valid."""
        valid_statuses = [400, 401, 403, 404, 429, 500, 502, 503]
        
        for code, details in ERROR_CODES.items():
            status = details["http_status"]
            assert status in valid_statuses, \
                f"Error code {code} has invalid HTTP status {status}"
    
    def test_retryable_is_boolean(self):
        """Test retryable flag is boolean."""
        for code, details in ERROR_CODES.items():
            assert isinstance(details["retryable"], bool), \
                f"Error code {code} retryable must be boolean"


@pytest.mark.contract
class TestErrorCodeCategories:
    """Error code category tests."""
    
    def test_client_errors_4xx(self):
        """Test client error codes have 4xx status."""
        client_errors = [code for code in ERROR_CODES if code.startswith("NN-4")]
        
        for code in client_errors:
            status = ERROR_CODES[code]["http_status"]
            assert 400 <= status < 500, \
                f"Client error {code} should have 4xx status"
    
    def test_server_errors_5xx(self):
        """Test server error codes have 5xx status."""
        server_errors = [code for code in ERROR_CODES if code.startswith("NN-5")]
        
        for code in server_errors:
            status = ERROR_CODES[code]["http_status"]
            assert 500 <= status < 600, \
                f"Server error {code} should have 5xx status"
    
    def test_retryable_server_errors(self):
        """Test appropriate server errors are retryable."""
        # Temporary issues should be retryable
        retryable_codes = ["NN-5001", "NN-5003"]  # Registry unavailable, Provider error
        
        for code in retryable_codes:
            assert ErrorCodeValidator.is_retryable(code), \
                f"Error code {code} should be retryable"
    
    def test_non_retryable_client_errors(self):
        """Test client errors are generally not retryable."""
        non_retryable_codes = ["NN-4001", "NN-4002", "NN-4003"]
        
        for code in non_retryable_codes:
            assert not ErrorCodeValidator.is_retryable(code), \
                f"Error code {code} should not be retryable"


@pytest.mark.contract
class TestErrorResponseFormat:
    """Error response format tests."""
    
    def test_error_response_structure(self):
        """Test error response has standard structure."""
        error_response = {
            "error": {
                "code": "NN-4001",
                "message": "Invalid Request",
                "details": "Missing required field: budget_nc"
            }
        }
        
        assert "error" in error_response
        assert "code" in error_response["error"]
        assert "message" in error_response["error"]
    
    def test_error_code_in_response_matches_definition(self):
        """Test error code in response matches definition."""
        for code, details in ERROR_CODES.items():
            response = {
                "error": {
                    "code": code,
                    "message": details["message"]
                }
            }
            
            assert response["error"]["code"] in ERROR_CODES
            assert response["error"]["message"] == ERROR_CODES[code]["message"]


@pytest.mark.contract
class TestErrorCodeDocumentation:
    """Error code documentation tests."""
    
    def test_all_codes_documented(self):
        """Test all error codes have documentation."""
        for code, details in ERROR_CODES.items():
            assert details["message"], f"Error code {code} missing message"
            assert details["http_status"], f"Error code {code} missing HTTP status"
            assert "retryable" in details, f"Error code {code} missing retryable flag"
    
    def test_error_messages_clear(self):
        """Test error messages are clear and actionable."""
        for code, details in ERROR_CODES.items():
            message = details["message"]
            assert len(message) > 0, f"Error code {code} has empty message"
            assert len(message) < 100, f"Error code {code} message too long"

"""
NeutralNet Unified Error Code System

This module defines all error codes used across the NeutralNet system.
All errors must use these standardized codes for consistent error handling.

Error Code Format: NN-{CATEGORY}{SEQUENCE}
- NN-400x: Client errors (bad requests)
- NN-401x: Authentication errors
- NN-403x: Authorization errors
- NN-404x: Not found errors
- NN-409x: Conflict errors
- NN-429x: Rate limit errors
- NN-500x: Internal server errors
- NN-503x: Service unavailable errors
"""

from enum import Enum
from typing import Optional, Dict, Any
import json


class ErrorCode(Enum):
    """NeutralNet unified error codes"""
    
    # Client Errors (400x)
    INVALID_REQUEST = ("NN-4001", 400, "Invalid request parameters")
    INVALID_SIGNATURE = ("NN-4002", 400, "Invalid or missing signature")
    INSUFFICIENT_BUDGET = ("NN-4003", 400, "Insufficient budget for operation")
    QUOTA_EXCEEDED = ("NN-4004", 400, "Quota exceeded")
    INVALID_STATE_TRANSITION = ("NN-4005", 400, "Invalid state transition")
    INVALID_SESSION = ("NN-4006", 400, "Invalid or expired session")
    INVALID_ENDPOINT = ("NN-4007", 400, "Invalid endpoint configuration")
    CHALLENGE_FAILED = ("NN-4008", 400, "Challenge response verification failed")
    INVALID_PROOF = ("NN-4009", 400, "Invalid execution proof")
    
    # Authentication Errors (401x)
    UNAUTHORIZED = ("NN-4010", 401, "Authentication required")
    INVALID_CREDENTIALS = ("NN-4011", 401, "Invalid credentials")
    TOKEN_EXPIRED = ("NN-4012", 401, "Token expired")
    INVALID_TOKEN = ("NN-4013", 401, "Invalid token")
    
    # Authorization Errors (403x)
    FORBIDDEN = ("NN-4030", 403, "Access denied")
    INSUFFICIENT_STAKE = ("NN-4031", 403, "Insufficient stake for operation")
    NODE_SUSPENDED = ("NN-4032", 403, "Node is suspended")
    ACCOUNT_FROZEN = ("NN-4033", 403, "Account is frozen")
    
    # Not Found Errors (404x)
    NOT_FOUND = ("NN-4040", 404, "Resource not found")
    SESSION_NOT_FOUND = ("NN-4041", 404, "Session not found")
    ENDPOINT_NOT_FOUND = ("NN-4042", 404, "Endpoint not found")
    ROUTE_NOT_FOUND = ("NN-4043", 404, "Route not found")
    LEDGER_ENTRY_NOT_FOUND = ("NN-4044", 404, "Ledger entry not found")
    RECEIPT_NOT_FOUND = ("NN-4045", 404, "Audit receipt not found")
    ACCOUNT_NOT_FOUND = ("NN-4046", 404, "Account not found")
    
    # Conflict Errors (409x)
    CONFLICT = ("NN-4090", 409, "Resource conflict")
    SESSION_ALREADY_EXISTS = ("NN-4091", 409, "Session already exists")
    ENDPOINT_ALREADY_REGISTERED = ("NN-4092", 409, "Endpoint already registered")
    DUPLICATE_LEDGER_ENTRY = ("NN-4093", 409, "Duplicate ledger entry")
    
    # Rate Limit Errors (429x)
    RATE_LIMITED = ("NN-4290", 429, "Rate limit exceeded")
    TOO_MANY_REQUESTS = ("NN-4291", 429, "Too many requests")
    CIRCUIT_BREAKER_OPEN = ("NN-4292", 429, "Circuit breaker is open")
    
    # Internal Server Errors (500x)
    INTERNAL_ERROR = ("NN-5000", 500, "Internal server error")
    REGISTRY_UNAVAILABLE = ("NN-5001", 500, "Registry service unavailable")
    LEDGER_INCONSISTENCY = ("NN-5002", 500, "Ledger consistency error")
    STATE_MACHINE_ERROR = ("NN-5003", 500, "State machine error")
    DATABASE_ERROR = ("NN-5004", 500, "Database error")
    CACHE_ERROR = ("NN-5005", 500, "Cache error")
    
    # External Service Errors (5006-501x)
    SHA_PROVIDER_ERROR = ("NN-5006", 500, "SHA provider error")
    SETTLEMENT_ERROR = ("NN-5007", 500, "Settlement processing error")
    SIGNATURE_VERIFICATION_ERROR = ("NN-5008", 500, "Signature verification error")
    ENCRYPTION_ERROR = ("NN-5009", 500, "Encryption/decryption error")
    
    # Service Unavailable Errors (503x)
    SERVICE_UNAVAILABLE = ("NN-5030", 503, "Service temporarily unavailable")
    NO_HEALTHY_ENDPOINTS = ("NN-5031", 503, "No healthy endpoints available")
    ROUTING_UNAVAILABLE = ("NN-5032", 503, "Routing service unavailable")
    LEDGER_UNAVAILABLE = ("NN-5033", 503, "Ledger service unavailable")
    MAINTENANCE_MODE = ("NN-5034", 503, "System in maintenance mode")

    def __init__(self, code: str, http_status: int, message: str):
        self.code = code
        self.http_status = http_status
        self.default_message = message

    def __str__(self) -> str:
        return f"{self.code}: {self.default_message}"


class NeutralNetError(Exception):
    """Base exception for all NeutralNet errors"""
    
    error_code: ErrorCode = ErrorCode.INTERNAL_ERROR
    
    def __init__(
        self,
        message: Optional[str] = None,
        details: Optional[Dict[str, Any]] = None,
        cause: Optional[Exception] = None
    ):
        self.message = message or self.error_code.default_message
        self.details = details or {}
        self.cause = cause
        super().__init__(self.message)
    
    @property
    def code(self) -> str:
        return self.error_code.code
    
    @property
    def http_status(self) -> int:
        return self.error_code.http_status
    
    def to_dict(self) -> Dict[str, Any]:
        """Convert error to dictionary for API responses"""
        result = {
            "error_code": self.code,
            "error_message": self.message,
            "http_status": self.http_status,
        }
        if self.details:
            result["details"] = self.details
        if self.cause:
            result["cause"] = str(self.cause)
        return result
    
    def to_json(self) -> str:
        """Convert error to JSON string"""
        return json.dumps(self.to_dict())
    
    def __str__(self) -> str:
        if self.details:
            return f"{self.code}: {self.message} (details: {self.details})"
        return f"{self.code}: {self.message}"


# Client Error Subclasses

class ClientError(NeutralNetError):
    """Base class for client errors (4xx)"""
    error_code = ErrorCode.INVALID_REQUEST


class ValidationError(ClientError):
    """Invalid request parameters"""
    error_code = ErrorCode.INVALID_REQUEST


class AuthenticationError(ClientError):
    """Authentication failed"""
    error_code = ErrorCode.UNAUTHORIZED


class AuthorizationError(ClientError):
    """Authorization failed"""
    error_code = ErrorCode.FORBIDDEN


class NotFoundError(ClientError):
    """Resource not found"""
    error_code = ErrorCode.NOT_FOUND


class ConflictError(ClientError):
    """Resource conflict"""
    error_code = ErrorCode.CONFLICT


class RateLimitError(ClientError):
    """Rate limit exceeded"""
    error_code = ErrorCode.RATE_LIMITED


# Server Error Subclasses

class ServerError(NeutralNetError):
    """Base class for server errors (5xx)"""
    error_code = ErrorCode.INTERNAL_ERROR


class InternalError(ServerError):
    """Internal server error"""
    error_code = ErrorCode.INTERNAL_ERROR


class ServiceUnavailableError(ServerError):
    """Service temporarily unavailable"""
    error_code = ErrorCode.SERVICE_UNAVAILABLE


class ExternalServiceError(ServerError):
    """External service error"""
    error_code = ErrorCode.SHA_PROVIDER_ERROR


# Specific Error Classes for Common Scenarios

class InvalidSignatureError(ClientError):
    """Invalid or missing signature"""
    error_code = ErrorCode.INVALID_SIGNATURE


class InsufficientBudgetError(ClientError):
    """Insufficient budget for operation"""
    error_code = ErrorCode.INSUFFICIENT_BUDGET


class QuotaExceededError(ClientError):
    """Quota exceeded"""
    error_code = ErrorCode.QUOTA_EXCEEDED


class InvalidStateTransitionError(ClientError):
    """Invalid state transition"""
    error_code = ErrorCode.INVALID_STATE_TRANSITION


class SessionNotFoundError(NotFoundError):
    """Session not found"""
    error_code = ErrorCode.SESSION_NOT_FOUND


class EndpointNotFoundError(NotFoundError):
    """Endpoint not found"""
    error_code = ErrorCode.ENDPOINT_NOT_FOUND


class RegistryUnavailableError(ServiceUnavailableError):
    """Registry service unavailable"""
    error_code = ErrorCode.REGISTRY_UNAVAILABLE


class LedgerInconsistencyError(ServerError):
    """Ledger consistency error"""
    error_code = ErrorCode.LEDGER_INCONSISTENCY


class SHAProviderError(ExternalServiceError):
    """SHA provider error"""
    error_code = ErrorCode.SHA_PROVIDER_ERROR


class CircuitBreakerOpenError(RateLimitError):
    """Circuit breaker is open"""
    error_code = ErrorCode.CIRCUIT_BREAKER_OPEN


class ChallengeFailedError(ClientError):
    """Challenge response verification failed"""
    error_code = ErrorCode.CHALLENGE_FAILED


class NoHealthyEndpointsError(ServiceUnavailableError):
    """No healthy endpoints available"""
    error_code = ErrorCode.NO_HEALTHY_ENDPOINTS


# Error response builder for FastAPI

def build_error_response(error: NeutralNetError) -> Dict[str, Any]:
    """Build a standardized error response dictionary"""
    return {
        "success": False,
        "error": {
            "code": error.code,
            "message": error.message,
            "details": error.details,
        }
    }


def build_error_response_from_code(
    error_code: ErrorCode,
    message: Optional[str] = None,
    details: Optional[Dict[str, Any]] = None
) -> Dict[str, Any]:
    """Build error response from error code"""
    return {
        "success": False,
        "error": {
            "code": error_code.code,
            "message": message or error_code.default_message,
            "details": details or {},
        }
    }

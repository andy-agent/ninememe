"""
NeutralNet Unified Error Code System

Error codes follow the pattern: NN-{HTTP_STATUS}{SEQUENCE}
- NN-400x: Client errors (4xx)
- NN-500x: Server errors (5xx)
"""

from .error_codes import (
    NeutralNetError,
    ErrorCode,
    ClientError,
    ServerError,
    ValidationError,
    AuthenticationError,
    AuthorizationError,
    NotFoundError,
    ConflictError,
    RateLimitError,
    ServiceUnavailableError,
    InternalError,
    ExternalServiceError,
)

__all__ = [
    "NeutralNetError",
    "ErrorCode",
    "ClientError",
    "ServerError",
    "ValidationError",
    "AuthenticationError",
    "AuthorizationError",
    "NotFoundError",
    "ConflictError",
    "RateLimitError",
    "ServiceUnavailableError",
    "InternalError",
    "ExternalServiceError",
]

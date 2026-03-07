"""
NeutralNet Error Codes
统一错误码体系: NN-4xxx (客户端错误) / NN-5xxx (服务端错误)
"""

from enum import Enum

class NNErrorCode(str, Enum):
    """NeutralNet Error Codes"""
    # Client Errors (4xxx)
    INVALID_REQUEST = "NN-4001"
    INVALID_SIGNATURE = "NN-4002"
    INSUFFICIENT_BUDGET = "NN-4003"
    QUOTA_EXCEEDED = "NN-4004"
    INVALID_STATE_TRANSITION = "NN-4005"
    ENDPOINT_NOT_FOUND = "NN-4006"
    SESSION_NOT_FOUND = "NN-4007"
    HANDSHAKE_REQUIRED = "NN-4008"
    PROVIDER_NOT_SUPPORTED = "NN-4009"
    APPEAL_NOT_ALLOWED = "NN-4010"

    # Server Errors (5xxx)
    REGISTRY_UNAVAILABLE = "NN-5001"
    LEDGER_INCONSISTENCY = "NN-5002"
    SHA_PROVIDER_ERROR = "NN-5003"
    INTERNAL_ERROR = "NN-5004"
    CIRCUIT_BREAKER_OPEN = "NN-5005"
    SETTLEMENT_FAILED = "NN-5006"
    AUDIT_SERVICE_ERROR = "NN-5007"

class NNException(Exception):
    """NeutralNet Base Exception"""
    def __init__(self, code: NNErrorCode, message: str, details: dict = None):
        self.code = code
        self.message = message
        self.details = details or {}
        super().__init__(f"[{code}] {message}")

def raise_invalid_request(message: str, details: dict = None):
    raise NNException(NNErrorCode.INVALID_REQUEST, message, details)

def raise_invalid_signature(message: str, details: dict = None):
    raise NNException(NNErrorCode.INVALID_SIGNATURE, message, details)

def raise_insufficient_budget(message: str, details: dict = None):
    raise NNException(NNErrorCode.INSUFFICIENT_BUDGET, message, details)

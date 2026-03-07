"""
NeutralNet Structured Logging Module

Provides structured logging with context injection, log level configuration,
and integration with OpenTelemetry trace context.

Technical Stack: Python logging + structlog + OpenTelemetry
"""

import os
import sys
import json
import logging
import traceback
from typing import Any, Dict, Optional, Union
from datetime import datetime
from functools import wraps
from contextvars import ContextVar
from pythonjsonlogger import jsonlogger

import structlog
from structlog.processors import JSONRenderer, TimeStamper, add_log_level
from structlog.stdlib import filter_by_level, add_logger_name
from opentelemetry.trace import get_current_span

# Context variables for request-scoped logging
_request_id: ContextVar[Optional[str]] = ContextVar('request_id', default=None)
_user_id: ContextVar[Optional[str]] = ContextVar('user_id', default=None)
_session_id: ContextVar[Optional[str]] = ContextVar('session_id', default=None)


class LogLevel:
    """Log level definitions."""
    DEBUG = "DEBUG"
    INFO = "INFO"
    WARNING = "WARNING"
    ERROR = "ERROR"
    CRITICAL = "CRITICAL"


class LogConfig:
    """Configuration for logging."""
    
    # Log level from environment or default
    LEVEL = os.getenv("LOG_LEVEL", "INFO").upper()
    
    # Log format: json or console
    FORMAT = os.getenv("LOG_FORMAT", "json").lower()
    
    # Include trace context in logs
    INCLUDE_TRACE_CONTEXT = os.getenv("LOG_INCLUDE_TRACE", "true").lower() == "true"
    
    # Service info
    SERVICE_NAME = os.getenv("OTEL_SERVICE_NAME", "neutralnet")
    SERVICE_VERSION = os.getenv("OTEL_SERVICE_VERSION", "1.0.0")
    ENVIRONMENT = os.getenv("OTEL_ENVIRONMENT", "development")
    
    # Log output
    OUTPUT = os.getenv("LOG_OUTPUT", "stdout")  # stdout, stderr, or file path
    
    # Field names for structured logging
    TIMESTAMP_FIELD = "timestamp"
    LEVEL_FIELD = "level"
    MESSAGE_FIELD = "message"
    SERVICE_FIELD = "service"
    ENVIRONMENT_FIELD = "environment"
    TRACE_ID_FIELD = "trace_id"
    SPAN_ID_FIELD = "span_id"
    REQUEST_ID_FIELD = "request_id"
    USER_ID_FIELD = "user_id"
    SESSION_ID_FIELD = "session_id"


def get_log_level(level: str) -> int:
    """Convert string log level to logging constant."""
    levels = {
        "DEBUG": logging.DEBUG,
        "INFO": logging.INFO,
        "WARNING": logging.WARNING,
        "WARN": logging.WARNING,
        "ERROR": logging.ERROR,
        "CRITICAL": logging.CRITICAL,
        "FATAL": logging.CRITICAL,
    }
    return levels.get(level.upper(), logging.INFO)


class CustomJsonFormatter(jsonlogger.JsonFormatter):
    """Custom JSON formatter with additional fields."""
    
    def add_fields(self, log_record, record, message_dict):
        super().add_fields(log_record, record, message_dict)
        
        # Add timestamp
        log_record[LogConfig.TIMESTAMP_FIELD] = datetime.utcnow().isoformat() + "Z"
        
        # Add service info
        log_record[LogConfig.SERVICE_FIELD] = LogConfig.SERVICE_NAME
        log_record[LogConfig.ENVIRONMENT_FIELD] = LogConfig.ENVIRONMENT
        log_record["service_version"] = LogConfig.SERVICE_VERSION
        
        # Add log level
        log_record[LogConfig.LEVEL_FIELD] = record.levelname
        
        # Add source location
        log_record["source"] = {
            "file": record.pathname,
            "line": record.lineno,
            "function": record.funcName,
            "module": record.module,
        }
        
        # Add trace context if enabled
        if LogConfig.INCLUDE_TRACE_CONTEXT:
            span = get_current_span()
            if span and span.is_recording():
                span_context = span.get_span_context()
                log_record[LogConfig.TRACE_ID_FIELD] = format(span_context.trace_id, "032x")
                log_record[LogConfig.SPAN_ID_FIELD] = format(span_context.span_id, "016x")
                log_record["trace_flags"] = format(span_context.trace_flags, "02x")
        
        # Add request context
        request_id = _request_id.get()
        if request_id:
            log_record[LogConfig.REQUEST_ID_FIELD] = request_id
        
        user_id = _user_id.get()
        if user_id:
            log_record[LogConfig.USER_ID_FIELD] = user_id
        
        session_id = _session_id.get()
        if session_id:
            log_record[LogConfig.SESSION_ID_FIELD] = session_id
        
        # Add exception info if present
        if record.exc_info:
            log_record["exception"] = {
                "type": record.exc_info[0].__name__ if record.exc_info[0] else None,
                "message": str(record.exc_info[1]) if record.exc_info[1] else None,
                "stacktrace": traceback.format_exception(*record.exc_info)
            }


def setup_logging() -> None:
    """
    Configure structured logging for NeutralNet.
    
    Sets up both standard logging and structlog for consistent
    structured output across the application.
    """
    log_level = get_log_level(LogConfig.LEVEL)
    
    # Configure standard logging
    root_logger = logging.getLogger()
    root_logger.setLevel(log_level)
    
    # Remove existing handlers
    for handler in root_logger.handlers[:]:
        root_logger.removeHandler(handler)
    
    # Create handler
    if LogConfig.OUTPUT == "stderr":
        handler = logging.StreamHandler(sys.stderr)
    elif LogConfig.OUTPUT == "stdout":
        handler = logging.StreamHandler(sys.stdout)
    else:
        handler = logging.FileHandler(LogConfig.OUTPUT)
    
    handler.setLevel(log_level)
    
    # Set formatter based on format
    if LogConfig.FORMAT == "json":
        formatter = CustomJsonFormatter(
            "%(timestamp)s %(level)s %(name)s %(message)s"
        )
    else:
        formatter = logging.Formatter(
            "%(asctime)s - %(name)s - %(levelname)s - %(message)s"
        )
    
    handler.setFormatter(formatter)
    root_logger.addHandler(handler)
    
    # Configure structlog
    structlog.configure(
        processors=[
            structlog.stdlib.filter_by_level,
            structlog.stdlib.add_logger_name,
            structlog.stdlib.add_log_level,
            structlog.stdlib.PositionalArgumentsFormatter(),
            structlog.processors.TimeStamper(fmt="iso"),
            structlog.processors.StackInfoRenderer(),
            structlog.processors.format_exc_info,
            structlog.processors.UnicodeDecoder(),
            structlog.processors.JSONRenderer() if LogConfig.FORMAT == "json" 
            else structlog.dev.ConsoleRenderer()
        ],
        context_class=dict,
        logger_factory=structlog.stdlib.LoggerFactory(),
        wrapper_class=structlog.stdlib.BoundLogger,
        cache_logger_on_first_use=True,
    )
    
    # Suppress noisy third-party loggers
    logging.getLogger("urllib3").setLevel(logging.WARNING)
    logging.getLogger("asyncio").setLevel(logging.WARNING)
    
    # Log initialization
    logger = get_logger("logging")
    logger.info(
        "Logging initialized",
        level=LogConfig.LEVEL,
        format=LogConfig.FORMAT,
        service=LogConfig.SERVICE_NAME,
        environment=LogConfig.ENVIRONMENT
    )


def get_logger(name: Optional[str] = None) -> structlog.stdlib.BoundLogger:
    """
    Get a structured logger instance.
    
    Args:
        name: Logger name (defaults to calling module)
        
    Returns:
        Configured structlog logger
    """
    if name is None:
        # Get calling module name
        import inspect
        frame = inspect.currentframe().f_back
        name = frame.f_globals.get("__name__", "unknown")
    
    return structlog.get_logger(name)


# ============================================================================
# Context Management
# ============================================================================

def set_request_context(
    request_id: Optional[str] = None,
    user_id: Optional[str] = None,
    session_id: Optional[str] = None
) -> None:
    """
    Set request-scoped context for logging.
    
    Args:
        request_id: Unique request identifier
        user_id: User identifier
        session_id: Session identifier
    """
    if request_id:
        _request_id.set(request_id)
    if user_id:
        _user_id.set(user_id)
    if session_id:
        _session_id.set(session_id)


def clear_request_context() -> None:
    """Clear all request-scoped context."""
    _request_id.set(None)
    _user_id.set(None)
    _session_id.set(None)


def get_request_context() -> Dict[str, Optional[str]]:
    """Get current request context."""
    return {
        "request_id": _request_id.get(),
        "user_id": _user_id.get(),
        "session_id": _session_id.get(),
    }


# ============================================================================
# Decorators
# ============================================================================

def log_execution_time(logger_name: Optional[str] = None, level: str = "INFO"):
    """
    Decorator to log function execution time.
    
    Args:
        logger_name: Logger name (defaults to function module)
        level: Log level for the timing message
        
    Example:
        @log_execution_time()
        def my_function():
            ...
    """
    def decorator(func):
        logger = get_logger(logger_name or func.__module__)
        
        @wraps(func)
        def wrapper(*args, **kwargs):
            import time
            start = time.time()
            try:
                result = func(*args, **kwargs)
                duration = time.time() - start
                getattr(logger, level.lower())(
                    f"Function {func.__name__} executed",
                    function=func.__name__,
                    duration_seconds=duration,
                    status="success"
                )
                return result
            except Exception as e:
                duration = time.time() - start
                logger.error(
                    f"Function {func.__name__} failed",
                    function=func.__name__,
                    duration_seconds=duration,
                    status="error",
                    error=str(e)
                )
                raise
        
        return wrapper
    return decorator


def log_entry_exit(logger_name: Optional[str] = None, level: str = "DEBUG"):
    """
    Decorator to log function entry and exit.
    
    Args:
        logger_name: Logger name
        level: Log level for messages
    """
    def decorator(func):
        logger = get_logger(logger_name or func.__module__)
        
        @wraps(func)
        def wrapper(*args, **kwargs):
            getattr(logger, level.lower())(
                f"Entering {func.__name__}",
                function=func.__name__,
                event="entry"
            )
            try:
                result = func(*args, **kwargs)
                getattr(logger, level.lower())(
                    f"Exiting {func.__name__}",
                    function=func.__name__,
                    event="exit",
                    status="success"
                )
                return result
            except Exception as e:
                logger.error(
                    f"Exiting {func.__name__} with error",
                    function=func.__name__,
                    event="exit",
                    status="error",
                    error=str(e)
                )
                raise
        
        return wrapper
    return decorator


# ============================================================================
# Structured Log Helpers
# ============================================================================

class StructuredLogBuilder:
    """Builder for constructing structured log messages."""
    
    def __init__(self, logger: structlog.stdlib.BoundLogger):
        self.logger = logger
        self.data: Dict[str, Any] = {}
    
    def with_field(self, key: str, value: Any) -> 'StructuredLogBuilder':
        """Add a field to the log entry."""
        self.data[key] = value
        return self
    
    def with_fields(self, fields: Dict[str, Any]) -> 'StructuredLogBuilder':
        """Add multiple fields to the log entry."""
        self.data.update(fields)
        return self
    
    def with_error(self, error: Exception) -> 'StructuredLogBuilder':
        """Add error information to the log entry."""
        self.data["error"] = {
            "type": type(error).__name__,
            "message": str(error),
        }
        return self
    
    def with_context(self) -> 'StructuredLogBuilder':
        """Add request context to the log entry."""
        self.data.update(get_request_context())
        return self
    
    def debug(self, message: str) -> None:
        """Log at DEBUG level."""
        self.logger.debug(message, **self.data)
    
    def info(self, message: str) -> None:
        """Log at INFO level."""
        self.logger.info(message, **self.data)
    
    def warning(self, message: str) -> None:
        """Log at WARNING level."""
        self.logger.warning(message, **self.data)
    
    def error(self, message: str) -> None:
        """Log at ERROR level."""
        self.logger.error(message, **self.data)
    
    def critical(self, message: str) -> None:
        """Log at CRITICAL level."""
        self.logger.critical(message, **self.data)


def log_builder(logger_name: Optional[str] = None) -> StructuredLogBuilder:
    """
    Get a structured log builder.
    
    Example:
        log_builder().with_field("user_id", user_id).info("User logged in")
    """
    return StructuredLogBuilder(get_logger(logger_name))


# ============================================================================
# Audit Logging
# ============================================================================

class AuditLogger:
    """Specialized logger for audit events."""
    
    def __init__(self):
        self.logger = get_logger("audit")
    
    def log(
        self,
        action: str,
        resource_type: str,
        resource_id: str,
        user_id: Optional[str] = None,
        details: Optional[Dict[str, Any]] = None,
        success: bool = True
    ) -> None:
        """
        Log an audit event.
        
        Args:
            action: Action performed (create, read, update, delete)
            resource_type: Type of resource affected
            resource_id: Resource identifier
            user_id: User who performed the action
            details: Additional details
            success: Whether the action succeeded
        """
        event = {
            "event_type": "audit",
            "action": action,
            "resource_type": resource_type,
            "resource_id": resource_id,
            "user_id": user_id or _user_id.get(),
            "success": success,
            "timestamp": datetime.utcnow().isoformat() + "Z",
        }
        
        if details:
            event["details"] = details
        
        self.logger.info("Audit event", **event)
    
    def log_ledger_transaction(
        self,
        transaction_id: str,
        transaction_type: str,
        from_account: str,
        to_account: str,
        amount: float,
        user_id: Optional[str] = None,
        success: bool = True
    ) -> None:
        """Log a ledger transaction audit event."""
        self.log(
            action="ledger_transaction",
            resource_type="transaction",
            resource_id=transaction_id,
            user_id=user_id,
            details={
                "transaction_type": transaction_type,
                "from_account": from_account,
                "to_account": to_account,
                "amount": amount,
            },
            success=success
        )


# Global audit logger instance
_audit_logger: Optional[AuditLogger] = None


def get_audit_logger() -> AuditLogger:
    """Get the global audit logger instance."""
    global _audit_logger
    if _audit_logger is None:
        _audit_logger = AuditLogger()
    return _audit_logger


# ============================================================================
# Exports
# ============================================================================

__all__ = [
    # Setup
    'setup_logging',
    'get_logger',
    'LogConfig',
    'LogLevel',
    
    # Context
    'set_request_context',
    'clear_request_context',
    'get_request_context',
    
    # Decorators
    'log_execution_time',
    'log_entry_exit',
    
    # Builder
    'StructuredLogBuilder',
    'log_builder',
    
    # Audit
    'AuditLogger',
    'get_audit_logger',
]

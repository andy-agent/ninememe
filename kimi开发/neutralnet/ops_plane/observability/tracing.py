"""
NeutralNet Distributed Tracing Module

Provides request tracing, database query tracing, and external call tracing
with OpenTelemetry integration.

Technical Stack: OpenTelemetry + Tempo
"""

import os
import time
import logging
from typing import Optional, Dict, Any, List, Callable, Union
from contextlib import contextmanager
from functools import wraps
from dataclasses import dataclass
from enum import Enum

from opentelemetry import trace
from opentelemetry.trace import (
    Span, SpanKind, Status, StatusCode, Tracer,
    get_current_span, set_span_in_context
)
from opentelemetry.context import Context

from .telemetry import get_tracer, span_context, set_baggage, get_baggage

logger = logging.getLogger(__name__)


class SpanAttributes:
    """Standard span attribute names following OpenTelemetry semantic conventions."""
    
    # HTTP Attributes
    HTTP_METHOD = "http.method"
    HTTP_URL = "http.url"
    HTTP_TARGET = "http.target"
    HTTP_HOST = "http.host"
    HTTP_SCHEME = "http.scheme"
    HTTP_STATUS_CODE = "http.status_code"
    HTTP_RESPONSE_CONTENT_LENGTH = "http.response_content_length"
    HTTP_REQUEST_CONTENT_LENGTH = "http.request_content_length"
    HTTP_USER_AGENT = "http.user_agent"
    HTTP_ROUTE = "http.route"
    
    # Database Attributes
    DB_SYSTEM = "db.system"
    DB_CONNECTION_STRING = "db.connection_string"
    DB_USER = "db.user"
    DB_STATEMENT = "db.statement"
    DB_OPERATION = "db.operation"
    DB_SQL_TABLE = "db.sql.table"
    DB_RESPONSE_RETURNED_ROWS = "db.response.returned_rows"
    
    # RPC Attributes
    RPC_SYSTEM = "rpc.system"
    RPC_SERVICE = "rpc.service"
    RPC_METHOD = "rpc.method"
    
    # Messaging Attributes
    MESSAGING_SYSTEM = "messaging.system"
    MESSAGING_DESTINATION = "messaging.destination"
    MESSAGING_OPERATION = "messaging.operation"
    
    # General Attributes
    PEER_SERVICE = "peer.service"
    PEER_ADDRESS = "peer.address"
    
    # Custom Attributes
    COMPONENT = "component"
    ERROR_TYPE = "error.type"
    ERROR_MESSAGE = "error.message"
    ERROR_STACK = "error.stack"
    
    # Business Attributes
    SESSION_ID = "session.id"
    USER_ID = "user.id"
    TENANT_ID = "tenant.id"
    REQUEST_ID = "request.id"
    LEDGER_ACCOUNT = "ledger.account"
    LEDGER_TRANSACTION_ID = "ledger.transaction.id"
    REGISTRY_NODE_ID = "registry.node.id"


class DatabaseSystems:
    """Database system identifiers."""
    POSTGRESQL = "postgresql"
    MONGODB = "mongodb"
    REDIS = "redis"
    SQLITE = "sqlite"


class RPCSystems:
    """RPC system identifiers."""
    GRPC = "grpc"
    THRIFT = "thrift"


@dataclass
class TraceConfig:
    """Configuration for tracing."""
    enabled: bool = True
    sample_rate: float = 1.0
    max_attributes: int = 128
    max_events: int = 128
    max_links: int = 32
    max_attribute_value_length: int = 4096


class TracingManager:
    """
    Centralized tracing manager for NeutralNet.
    
    Provides methods for creating and managing spans across
    different types of operations.
    """
    
    _instance: Optional['TracingManager'] = None
    
    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
            cls._instance._initialized = False
        return cls._instance
    
    def __init__(self):
        if self._initialized:
            return
        
        self.config = TraceConfig()
        self._tracer = get_tracer()
        self._initialized = True
        logger.info("Tracing manager initialized")
    
    def get_tracer(self) -> Tracer:
        """Get the configured tracer."""
        return self._tracer
    
    # ========================================================================
    # HTTP Request Tracing
    # ========================================================================
    
    def start_http_span(
        self,
        method: str,
        url: str,
        target: Optional[str] = None,
        host: Optional[str] = None,
        scheme: str = "http",
        user_agent: Optional[str] = None,
        route: Optional[str] = None,
        parent_context: Optional[Context] = None
    ) -> Span:
        """
        Start a span for an HTTP request.
        
        Args:
            method: HTTP method
            url: Full request URL
            target: Request target (path + query)
            host: Host header value
            scheme: URL scheme
            user_agent: User agent string
            route: Matched route pattern
            parent_context: Parent span context
            
        Returns:
            Created span
        """
        attributes = {
            SpanAttributes.HTTP_METHOD: method,
            SpanAttributes.HTTP_URL: url,
            SpanAttributes.HTTP_SCHEME: scheme,
        }
        
        if target:
            attributes[SpanAttributes.HTTP_TARGET] = target
        if host:
            attributes[SpanAttributes.HTTP_HOST] = host
        if user_agent:
            attributes[SpanAttributes.HTTP_USER_AGENT] = user_agent
        if route:
            attributes[SpanAttributes.HTTP_ROUTE] = route
        
        span = self._tracer.start_span(
            name=f"{method} {route or target or url}",
            kind=SpanKind.SERVER,
            attributes=attributes,
            context=parent_context
        )
        
        return span
    
    def end_http_span(
        self,
        span: Span,
        status_code: int,
        response_size: Optional[int] = None,
        error: Optional[Exception] = None
    ) -> None:
        """
        End an HTTP span with response information.
        
        Args:
            span: The span to end
            status_code: HTTP status code
            response_size: Response body size
            error: Exception if request failed
        """
        span.set_attribute(SpanAttributes.HTTP_STATUS_CODE, status_code)
        
        if response_size is not None:
            span.set_attribute(SpanAttributes.HTTP_RESPONSE_CONTENT_LENGTH, response_size)
        
        if error:
            span.set_status(Status(StatusCode.ERROR, str(error)))
            span.record_exception(error)
        elif status_code >= 400:
            span.set_status(Status(StatusCode.ERROR, f"HTTP {status_code}"))
        else:
            span.set_status(Status(StatusCode.OK))
        
        span.end()
    
    # ========================================================================
    # Database Query Tracing
    # ========================================================================
    
    @contextmanager
    def trace_db_query(
        self,
        system: str,
        statement: str,
        operation: Optional[str] = None,
        table: Optional[str] = None,
        user: Optional[str] = None,
        connection_string: Optional[str] = None
    ):
        """
        Context manager for tracing database queries.
        
        Args:
            system: Database system (postgresql, mongodb, redis, etc.)
            statement: SQL statement or query
            operation: Operation type (SELECT, INSERT, UPDATE, DELETE)
            table: Table/collection name
            user: Database user
            connection_string: Connection string (sanitized)
            
        Example:
            with tracing_manager.trace_db_query(
                system="postgresql",
                statement="SELECT * FROM users",
                operation="SELECT",
                table="users"
            ):
                result = db.execute(query)
        """
        attributes = {
            SpanAttributes.DB_SYSTEM: system,
            SpanAttributes.DB_STATEMENT: statement[:1000],  # Truncate long queries
        }
        
        if operation:
            attributes[SpanAttributes.DB_OPERATION] = operation
        if table:
            attributes[SpanAttributes.DB_SQL_TABLE] = table
        if user:
            attributes[SpanAttributes.DB_USER] = user
        if connection_string:
            # Sanitize connection string (remove password)
            sanitized = self._sanitize_connection_string(connection_string)
            attributes[SpanAttributes.DB_CONNECTION_STRING] = sanitized
        
        span_name = f"{system} {operation or 'QUERY'}"
        if table:
            span_name += f" {table}"
        
        with self._tracer.start_as_current_span(
            name=span_name,
            kind=SpanKind.CLIENT,
            attributes=attributes
        ) as span:
            start_time = time.time()
            try:
                yield span
                span.set_status(Status(StatusCode.OK))
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise
            finally:
                duration = time.time() - start_time
                span.set_attribute("db.duration_ms", duration * 1000)
    
    def _sanitize_connection_string(self, conn_str: str) -> str:
        """Remove sensitive information from connection string."""
        # Simple sanitization - remove password if present
        import re
        return re.sub(r':[^@/]+@', ':***@', conn_str)
    
    # ========================================================================
    # External Call Tracing
    # ========================================================================
    
    @contextmanager
    def trace_external_call(
        self,
        service: str,
        method: str,
        url: Optional[str] = None,
        headers: Optional[Dict[str, str]] = None
    ):
        """
        Context manager for tracing external service calls.
        
        Args:
            service: External service name
            method: Method being called
            url: Target URL
            headers: Request headers (for context propagation)
            
        Example:
            with tracing_manager.trace_external_call(
                service="payment-gateway",
                method="process_payment",
                url="https://api.payment.com/v1/charges"
            ) as span:
                response = requests.post(url, json=data)
        """
        attributes = {
            SpanAttributes.PEER_SERVICE: service,
            SpanAttributes.RPC_METHOD: method,
        }
        
        if url:
            attributes[SpanAttributes.PEER_ADDRESS] = url
        
        span_name = f"{service}.{method}"
        
        with self._tracer.start_as_current_span(
            name=span_name,
            kind=SpanKind.CLIENT,
            attributes=attributes
        ) as span:
            # Inject trace context into headers for propagation
            if headers is not None:
                from opentelemetry.propagate import inject
                inject(headers)
            
            try:
                yield span
                span.set_status(Status(StatusCode.OK))
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise
    
    # ========================================================================
    # Message Queue Tracing
    # ========================================================================
    
    @contextmanager
    def trace_messaging(
        self,
        system: str,
        destination: str,
        operation: str,  # publish, receive, process
        message_id: Optional[str] = None
    ):
        """
        Context manager for tracing messaging operations.
        
        Args:
            system: Messaging system (kafka, rabbitmq, etc.)
            destination: Queue/topic name
            operation: Operation type (publish, receive, process)
            message_id: Message identifier
        """
        attributes = {
            SpanAttributes.MESSAGING_SYSTEM: system,
            SpanAttributes.MESSAGING_DESTINATION: destination,
            SpanAttributes.MESSAGING_OPERATION: operation,
        }
        
        if message_id:
            attributes["messaging.message_id"] = message_id
        
        span_name = f"{system} {operation} {destination}"
        
        with self._tracer.start_as_current_span(
            name=span_name,
            kind=SpanKind.PRODUCER if operation == "publish" else SpanKind.CONSUMER,
            attributes=attributes
        ) as span:
            try:
                yield span
                span.set_status(Status(StatusCode.OK))
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise
    
    # ========================================================================
    # Business Operation Tracing
    # ========================================================================
    
    @contextmanager
    def trace_ledger_operation(
        self,
        operation: str,
        account_id: Optional[str] = None,
        transaction_id: Optional[str] = None
    ):
        """
        Context manager for tracing ledger operations.
        
        Args:
            operation: Operation type (credit, debit, transfer, query)
            account_id: Account identifier
            transaction_id: Transaction identifier
        """
        attributes = {
            SpanAttributes.COMPONENT: "ledger",
            "ledger.operation": operation,
        }
        
        if account_id:
            attributes[SpanAttributes.LEDGER_ACCOUNT] = account_id
        if transaction_id:
            attributes[SpanAttributes.LEDGER_TRANSACTION_ID] = transaction_id
        
        span_name = f"ledger.{operation}"
        
        with self._tracer.start_as_current_span(
            name=span_name,
            kind=SpanKind.INTERNAL,
            attributes=attributes
        ) as span:
            try:
                yield span
                span.set_status(Status(StatusCode.OK))
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise
    
    @contextmanager
    def trace_registry_operation(
        self,
        operation: str,
        node_id: Optional[str] = None
    ):
        """
        Context manager for tracing registry operations.
        
        Args:
            operation: Operation type (lookup, register, deregister, heartbeat)
            node_id: Node identifier
        """
        attributes = {
            SpanAttributes.COMPONENT: "registry",
            "registry.operation": operation,
        }
        
        if node_id:
            attributes[SpanAttributes.REGISTRY_NODE_ID] = node_id
        
        span_name = f"registry.{operation}"
        
        with self._tracer.start_as_current_span(
            name=span_name,
            kind=SpanKind.INTERNAL,
            attributes=attributes
        ) as span:
            try:
                yield span
                span.set_status(Status(StatusCode.OK))
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise
    
    # ========================================================================
    # Span Utilities
    # ========================================================================
    
    def add_event(
        self,
        name: str,
        attributes: Optional[Dict[str, Any]] = None,
        timestamp: Optional[int] = None
    ) -> None:
        """Add an event to the current span."""
        span = get_current_span()
        if span and span.is_recording():
            if timestamp:
                span.add_event(name, attributes, timestamp)
            else:
                span.add_event(name, attributes)
    
    def set_attribute(self, key: str, value: Any) -> None:
        """Set an attribute on the current span."""
        span = get_current_span()
        if span and span.is_recording():
            span.set_attribute(key, value)
    
    def set_error(self, error: Exception) -> None:
        """Mark current span as error."""
        span = get_current_span()
        if span and span.is_recording():
            span.set_status(Status(StatusCode.ERROR, str(error)))
            span.record_exception(error)
    
    def get_current_trace_id(self) -> Optional[str]:
        """Get the current trace ID."""
        span = get_current_span()
        if span:
            ctx = span.get_span_context()
            if ctx.is_valid:
                return format(ctx.trace_id, "032x")
        return None
    
    def get_current_span_id(self) -> Optional[str]:
        """Get the current span ID."""
        span = get_current_span()
        if span:
            ctx = span.get_span_context()
            if ctx.is_valid:
                return format(ctx.span_id, "016x")
        return None


# Global tracing manager instance
_tracing_manager: Optional[TracingManager] = None


def get_tracing_manager() -> TracingManager:
    """Get the global tracing manager instance."""
    global _tracing_manager
    if _tracing_manager is None:
        _tracing_manager = TracingManager()
    return _tracing_manager


# ============================================================================
# Decorators
# ============================================================================

def trace_operation(
    operation_name: Optional[str] = None,
    component: str = "unknown",
    attributes: Optional[Dict[str, Any]] = None
):
    """
    Decorator to trace function execution.
    
    Args:
        operation_name: Name of the operation (defaults to function name)
        component: Component name
        attributes: Additional span attributes
        
    Example:
        @trace_operation(component="ledger", attributes={"operation": "credit"})
        async def credit_account(account_id: str, amount: float):
            ...
    """
    def decorator(func: Callable) -> Callable:
        @wraps(func)
        async def async_wrapper(*args, **kwargs):
            manager = get_tracing_manager()
            name = operation_name or func.__name__
            
            span_attrs = {
                SpanAttributes.COMPONENT: component,
                "function.name": func.__name__,
                "function.module": func.__module__,
            }
            
            if attributes:
                span_attrs.update(attributes)
            
            with manager.get_tracer().start_as_current_span(
                name=name,
                kind=SpanKind.INTERNAL,
                attributes=span_attrs
            ) as span:
                try:
                    result = await func(*args, **kwargs)
                    span.set_status(Status(StatusCode.OK))
                    return result
                except Exception as e:
                    span.set_status(Status(StatusCode.ERROR, str(e)))
                    span.record_exception(e)
                    raise
        
        @wraps(func)
        def sync_wrapper(*args, **kwargs):
            manager = get_tracing_manager()
            name = operation_name or func.__name__
            
            span_attrs = {
                SpanAttributes.COMPONENT: component,
                "function.name": func.__name__,
                "function.module": func.__module__,
            }
            
            if attributes:
                span_attrs.update(attributes)
            
            with manager.get_tracer().start_as_current_span(
                name=name,
                kind=SpanKind.INTERNAL,
                attributes=span_attrs
            ) as span:
                try:
                    result = func(*args, **kwargs)
                    span.set_status(Status(StatusCode.OK))
                    return result
                except Exception as e:
                    span.set_status(Status(StatusCode.ERROR, str(e)))
                    span.record_exception(e)
                    raise
        
        return async_wrapper if hasattr(func, "__code__") and func.__code__.co_flags & 0x80 else sync_wrapper
    return decorator


# ============================================================================
# Exports
# ============================================================================

__all__ = [
    # Manager
    'TracingManager',
    'get_tracing_manager',
    'TraceConfig',
    
    # Attributes
    'SpanAttributes',
    'DatabaseSystems',
    'RPCSystems',
    
    # Decorators
    'trace_operation',
]

"""
NeutralNet Observability Middleware Module

Provides FastAPI middleware for:
- Request logging
- Metrics collection
- Trace propagation
- Error tracking

Technical Stack: FastAPI + OpenTelemetry + Prometheus
"""

import os
import time
import uuid
import logging
from typing import Optional, Callable, Dict, Any, List
from functools import wraps

from fastapi import Request, Response
from fastapi.middleware.base import BaseHTTPMiddleware
from starlette.middleware.base import RequestResponseEndpoint
from starlette.types import ASGIApp

from opentelemetry import trace
from opentelemetry.trace import Status, StatusCode

from .logging import get_logger, set_request_context, clear_request_context
from .metrics import get_metrics_collector, Timer
from .telemetry import get_tracer, propagate_context, extract_context

logger = get_logger("middleware")


class RequestLoggingMiddleware(BaseHTTPMiddleware):
    """
    Middleware for logging HTTP requests with structured output.
    
    Logs request details, response details, and timing information.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        exclude_paths: Optional[List[str]] = None,
        log_request_body: bool = False,
        log_response_body: bool = False,
        max_body_size: int = 1024
    ):
        super().__init__(app)
        self.exclude_paths = exclude_paths or ["/health", "/metrics", "/favicon.ico"]
        self.log_request_body = log_request_body
        self.log_response_body = log_response_body
        self.max_body_size = max_body_size
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        # Skip excluded paths
        if any(request.url.path.startswith(path) for path in self.exclude_paths):
            return await call_next(request)
        
        # Generate request ID
        request_id = request.headers.get("X-Request-ID") or str(uuid.uuid4())
        
        # Set request context for logging
        user_id = request.headers.get("X-User-ID")
        session_id = request.headers.get("X-Session-ID")
        set_request_context(request_id=request_id, user_id=user_id, session_id=session_id)
        
        # Start timing
        start_time = time.time()
        
        # Log request
        request_log = {
            "event": "request_started",
            "request_id": request_id,
            "method": request.method,
            "path": request.url.path,
            "query": str(request.query_params),
            "client_ip": request.client.host if request.client else None,
            "user_agent": request.headers.get("user-agent"),
        }
        
        if self.log_request_body:
            try:
                body = await request.body()
                if body:
                    request_log["body"] = body[:self.max_body_size].decode("utf-8", errors="ignore")
            except Exception:
                pass
        
        logger.info("Request started", **request_log)
        
        # Process request
        try:
            response = await call_next(request)
            
            # Calculate duration
            duration = time.time() - start_time
            
            # Log response
            response_log = {
                "event": "request_completed",
                "request_id": request_id,
                "method": request.method,
                "path": request.url.path,
                "status_code": response.status_code,
                "duration_ms": round(duration * 1000, 3),
                "content_length": response.headers.get("content-length"),
            }
            
            # Determine log level based on status code
            if response.status_code >= 500:
                logger.error("Request failed", **response_log)
            elif response.status_code >= 400:
                logger.warning("Request warning", **response_log)
            else:
                logger.info("Request completed", **response_log)
            
            # Add request ID to response headers
            response.headers["X-Request-ID"] = request_id
            
            return response
            
        except Exception as e:
            duration = time.time() - start_time
            logger.error(
                "Request error",
                event="request_error",
                request_id=request_id,
                method=request.method,
                path=request.url.path,
                duration_ms=round(duration * 1000, 3),
                error=str(e),
                error_type=type(e).__name__
            )
            raise
        finally:
            clear_request_context()


class MetricsCollectionMiddleware(BaseHTTPMiddleware):
    """
    Middleware for collecting HTTP request metrics.
    
    Collects counters, histograms for request duration, sizes, and error rates.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        exclude_paths: Optional[List[str]] = None,
        service_name: str = "neutralnet"
    ):
        super().__init__(app)
        self.exclude_paths = exclude_paths or ["/health", "/metrics"]
        self.service_name = service_name
        self.metrics = get_metrics_collector()
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        # Skip excluded paths
        if any(request.url.path.startswith(path) for path in self.exclude_paths):
            return await call_next(request)
        
        # Start timing
        start_time = time.time()
        
        # Get request size
        request_size = None
        if "content-length" in request.headers:
            try:
                request_size = int(request.headers["content-length"])
            except ValueError:
                pass
        
        # Process request
        try:
            response = await call_next(request)
            
            # Calculate duration
            duration = time.time() - start_time
            
            # Get response size
            response_size = None
            if "content-length" in response.headers:
                try:
                    response_size = int(response.headers["content-length"])
                except ValueError:
                    pass
            
            # Get route pattern (if available from FastAPI)
            route = request.url.path
            if hasattr(request.state, "route"):
                route = request.state.route
            
            # Record metrics
            self.metrics.record_http_request(
                method=request.method,
                route=route,
                status_code=response.status_code,
                duration=duration,
                request_size=request_size,
                response_size=response_size
            )
            
            return response
            
        except Exception as e:
            duration = time.time() - start_time
            
            # Record error metrics
            self.metrics.record_http_request(
                method=request.method,
                route=request.url.path,
                status_code=500,
                duration=duration,
                request_size=request_size,
                error_type=type(e).__name__
            )
            
            raise


class TracePropagationMiddleware(BaseHTTPMiddleware):
    """
    Middleware for propagating trace context across requests.
    
    Extracts trace context from incoming requests and propagates it to outgoing calls.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        exclude_paths: Optional[List[str]] = None
    ):
        super().__init__(app)
        self.exclude_paths = exclude_paths or ["/health", "/metrics"]
        self.tracer = get_tracer()
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        # Skip excluded paths
        if any(request.url.path.startswith(path) for path in self.exclude_paths):
            return await call_next(request)
        
        # Extract trace context from request headers
        carrier = dict(request.headers)
        context = extract_context(carrier)
        
        # Create span for the request
        route = request.url.path
        span_name = f"{request.method} {route}"
        
        with self.tracer.start_as_current_span(
            span_name,
            context=context,
            kind=trace.SpanKind.SERVER,
            attributes={
                "http.method": request.method,
                "http.url": str(request.url),
                "http.target": request.url.path,
                "http.host": request.headers.get("host"),
                "http.scheme": request.url.scheme,
                "http.user_agent": request.headers.get("user-agent"),
            }
        ) as span:
            # Add request ID as baggage
            request_id = request.headers.get("X-Request-ID")
            if request_id:
                from .telemetry import set_baggage
                set_baggage("request_id", request_id)
            
            # Process request
            try:
                response = await call_next(request)
                
                # Add response attributes to span
                span.set_attribute("http.status_code", response.status_code)
                
                if response.status_code >= 400:
                    span.set_status(Status(StatusCode.ERROR, f"HTTP {response.status_code}"))
                else:
                    span.set_status(Status(StatusCode.OK))
                
                # Add trace context to response headers
                response.headers["X-Trace-ID"] = format(
                    span.get_span_context().trace_id, "032x"
                )
                response.headers["X-Span-ID"] = format(
                    span.get_span_context().span_id, "016x"
                )
                
                return response
                
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise


class ErrorTrackingMiddleware(BaseHTTPMiddleware):
    """
    Middleware for tracking and logging errors.
    
    Captures unhandled exceptions and records them for monitoring.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        exclude_paths: Optional[List[str]] = None,
        include_stacktrace: bool = True
    ):
        super().__init__(app)
        self.exclude_paths = exclude_paths or ["/health", "/metrics"]
        self.include_stacktrace = include_stacktrace
        self.metrics = get_metrics_collector()
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        try:
            return await call_next(request)
        except Exception as e:
            # Skip excluded paths
            if any(request.url.path.startswith(path) for path in self.exclude_paths):
                raise
            
            # Log error
            error_data = {
                "event": "unhandled_exception",
                "method": request.method,
                "path": request.url.path,
                "error_type": type(e).__name__,
                "error_message": str(e),
            }
            
            if self.include_stacktrace:
                import traceback
                error_data["stacktrace"] = traceback.format_exc()
            
            logger.error("Unhandled exception", **error_data)
            
            # Record error metric
            self.metrics.record_error(
                error_type=type(e).__name__,
                component="api",
                severity="error"
            )
            
            raise


class SecurityHeadersMiddleware(BaseHTTPMiddleware):
    """
    Middleware for adding security headers to responses.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        headers: Optional[Dict[str, str]] = None
    ):
        super().__init__(app)
        self.headers = headers or {
            "X-Content-Type-Options": "nosniff",
            "X-Frame-Options": "DENY",
            "X-XSS-Protection": "1; mode=block",
            "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
            "Referrer-Policy": "strict-origin-when-cross-origin",
        }
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        response = await call_next(request)
        
        for header, value in self.headers.items():
            response.headers[header] = value
        
        return response


class RateLimitMiddleware(BaseHTTPMiddleware):
    """
    Middleware for basic rate limiting.
    
    Simple in-memory rate limiting. For production, use Redis-backed rate limiting.
    """
    
    def __init__(
        self,
        app: ASGIApp,
        requests_per_minute: int = 60,
        exclude_paths: Optional[List[str]] = None
    ):
        super().__init__(app)
        self.requests_per_minute = requests_per_minute
        self.exclude_paths = exclude_paths or ["/health", "/metrics"]
        self._requests: Dict[str, List[float]] = {}
    
    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint
    ) -> Response:
        # Skip excluded paths
        if any(request.url.path.startswith(path) for path in self.exclude_paths):
            return await call_next(request)
        
        # Get client identifier
        client_id = request.headers.get("X-Forwarded-For") or \
                    (request.client.host if request.client else "unknown")
        
        # Check rate limit
        now = time.time()
        window_start = now - 60  # 1 minute window
        
        # Clean old requests
        if client_id in self._requests:
            self._requests[client_id] = [
                ts for ts in self._requests[client_id] if ts > window_start
            ]
        
        # Check limit
        request_count = len(self._requests.get(client_id, []))
        if request_count >= self.requests_per_minute:
            logger.warning(
                "Rate limit exceeded",
                client_id=client_id,
                path=request.url.path,
                request_count=request_count
            )
            from starlette.responses import JSONResponse
            return JSONResponse(
                status_code=429,
                content={"detail": "Rate limit exceeded"}
            )
        
        # Record request
        if client_id not in self._requests:
            self._requests[client_id] = []
        self._requests[client_id].append(now)
        
        return await call_next(request)


class CORSMiddlewareConfig:
    """Configuration for CORS middleware."""
    
    def __init__(
        self,
        allow_origins: List[str] = None,
        allow_methods: List[str] = None,
        allow_headers: List[str] = None,
        allow_credentials: bool = False,
        max_age: int = 600
    ):
        self.allow_origins = allow_origins or ["*"]
        self.allow_methods = allow_methods or ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
        self.allow_headers = allow_headers or ["*"]
        self.allow_credentials = allow_credentials
        self.max_age = max_age


# ============================================================================
# Middleware Registration Helper
# ============================================================================

def setup_observability_middleware(
    app,
    enable_request_logging: bool = True,
    enable_metrics: bool = True,
    enable_tracing: bool = True,
    enable_error_tracking: bool = True,
    enable_security_headers: bool = True,
    enable_rate_limit: bool = False,
    request_logging_config: Optional[Dict[str, Any]] = None,
    metrics_config: Optional[Dict[str, Any]] = None,
    tracing_config: Optional[Dict[str, Any]] = None,
    cors_config: Optional[CORSMiddlewareConfig] = None
):
    """
    Setup all observability middleware for a FastAPI application.
    
    Args:
        app: FastAPI application instance
        enable_request_logging: Enable request logging middleware
        enable_metrics: Enable metrics collection middleware
        enable_tracing: Enable trace propagation middleware
        enable_error_tracking: Enable error tracking middleware
        enable_security_headers: Enable security headers middleware
        enable_rate_limit: Enable rate limiting middleware
        request_logging_config: Configuration for request logging
        metrics_config: Configuration for metrics collection
        tracing_config: Configuration for tracing
        cors_config: Configuration for CORS
    """
    # Add CORS middleware first (if configured)
    if cors_config:
        from fastapi.middleware.cors import CORSMiddleware
        app.add_middleware(
            CORSMiddleware,
            allow_origins=cors_config.allow_origins,
            allow_methods=cors_config.allow_methods,
            allow_headers=cors_config.allow_headers,
            allow_credentials=cors_config.allow_credentials,
            max_age=cors_config.max_age
        )
    
    # Add trace propagation middleware (early to capture full request)
    if enable_tracing:
        config = tracing_config or {}
        app.add_middleware(TracePropagationMiddleware, **config)
    
    # Add request logging middleware
    if enable_request_logging:
        config = request_logging_config or {}
        app.add_middleware(RequestLoggingMiddleware, **config)
    
    # Add metrics collection middleware
    if enable_metrics:
        config = metrics_config or {}
        app.add_middleware(MetricsCollectionMiddleware, **config)
    
    # Add error tracking middleware
    if enable_error_tracking:
        app.add_middleware(ErrorTrackingMiddleware)
    
    # Add security headers middleware
    if enable_security_headers:
        app.add_middleware(SecurityHeadersMiddleware)
    
    # Add rate limiting middleware
    if enable_rate_limit:
        app.add_middleware(RateLimitMiddleware)
    
    logger.info("Observability middleware setup complete")


# ============================================================================
# Decorators for Manual Instrumentation
# ============================================================================

def track_request(
    route: Optional[str] = None,
    log_level: str = "INFO"
):
    """
    Decorator to track function execution as a request.
    
    Args:
        route: Route identifier (defaults to function name)
        log_level: Log level for success messages
    """
    def decorator(func: Callable) -> Callable:
        @wraps(func)
        async def async_wrapper(*args, **kwargs):
            metrics = get_metrics_collector()
            start_time = time.time()
            
            try:
                result = await func(*args, **kwargs)
                duration = time.time() - start_time
                
                # Log success
                getattr(logger, log_level.lower())(
                    f"Function {func.__name__} executed successfully",
                    function=func.__name__,
                    duration_ms=round(duration * 1000, 3)
                )
                
                return result
            except Exception as e:
                duration = time.time() - start_time
                logger.error(
                    f"Function {func.__name__} failed",
                    function=func.__name__,
                    duration_ms=round(duration * 1000, 3),
                    error=str(e)
                )
                raise
        
        return async_wrapper
    return decorator


# ============================================================================
# Exports
# ============================================================================

__all__ = [
    # Middleware classes
    'RequestLoggingMiddleware',
    'MetricsCollectionMiddleware',
    'TracePropagationMiddleware',
    'ErrorTrackingMiddleware',
    'SecurityHeadersMiddleware',
    'RateLimitMiddleware',
    
    # Config
    'CORSMiddlewareConfig',
    
    # Setup
    'setup_observability_middleware',
    
    # Decorators
    'track_request',
]

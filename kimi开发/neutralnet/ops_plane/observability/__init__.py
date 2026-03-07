"""
NeutralNet Observability Module

This module provides comprehensive observability capabilities for NeutralNet:
- OpenTelemetry integration for distributed tracing
- Metrics collection with Prometheus
- Structured logging with Loki
- Health checks and monitoring
- Middleware for automatic instrumentation

Usage:
    from ops-plane.observability import (
        setup_telemetry,
        get_metrics_collector,
        get_logger,
        get_health_registry,
        setup_observability_middleware,
    )
    
    # Initialize telemetry
    setup_telemetry(service_name="neutralnet-api")
    
    # Get logger
    logger = get_logger("my_module")
    
    # Get metrics collector
    metrics = get_metrics_collector()
    
    # Setup middleware
    setup_observability_middleware(app)
"""

from .telemetry import (
    setup_telemetry,
    auto_instrument,
    instrument_fastapi,
    instrument_redis,
    instrument_mongodb,
    instrument_aiohttp,
    get_tracer,
    get_meter,
    shutdown_telemetry,
    traced,
    span_context,
    set_baggage,
    get_baggage,
    get_all_baggage,
    propagate_context,
    extract_context,
    add_event,
    set_span_error,
    TelemetryConfig,
)

from .metrics import (
    MetricsCollector,
    MetricNames,
    MetricUnits,
    MetricConfig,
    get_metrics_collector,
    record_http_request,
    record_session_created,
    record_session_closed,
    record_ledger_transaction,
    record_registry_lookup,
    record_error,
    timed_operation,
    Timer,
)

from .logging import (
    setup_logging,
    get_logger,
    LogConfig,
    LogLevel,
    set_request_context,
    clear_request_context,
    get_request_context,
    log_execution_time,
    log_entry_exit,
    StructuredLogBuilder,
    log_builder,
    AuditLogger,
    get_audit_logger,
)

from .tracing import (
    TracingManager,
    get_tracing_manager,
    TraceConfig,
    SpanAttributes,
    DatabaseSystems,
    RPCSystems,
    trace_operation,
)

from .health import (
    HealthStatus,
    ProbeType,
    HealthCheckResult,
    HealthConfig,
    HealthCheck,
    HealthRegistry,
    get_health_registry,
    create_health_router,
    register_health_check,
    mark_startup_complete,
    check_basic_liveness,
    check_startup_status,
    create_database_check,
    create_redis_check,
    create_memory_check,
    create_disk_check,
)

from .middleware import (
    RequestLoggingMiddleware,
    MetricsCollectionMiddleware,
    TracePropagationMiddleware,
    ErrorTrackingMiddleware,
    SecurityHeadersMiddleware,
    RateLimitMiddleware,
    CORSMiddlewareConfig,
    setup_observability_middleware,
    track_request,
)

__version__ = "1.0.0"
__all__ = [
    # Telemetry
    "setup_telemetry",
    "auto_instrument",
    "instrument_fastapi",
    "instrument_redis",
    "instrument_mongodb",
    "instrument_aiohttp",
    "get_tracer",
    "get_meter",
    "shutdown_telemetry",
    "traced",
    "span_context",
    "set_baggage",
    "get_baggage",
    "get_all_baggage",
    "propagate_context",
    "extract_context",
    "add_event",
    "set_span_error",
    "TelemetryConfig",
    
    # Metrics
    "MetricsCollector",
    "MetricNames",
    "MetricUnits",
    "MetricConfig",
    "get_metrics_collector",
    "record_http_request",
    "record_session_created",
    "record_session_closed",
    "record_ledger_transaction",
    "record_registry_lookup",
    "record_error",
    "timed_operation",
    "Timer",
    
    # Logging
    "setup_logging",
    "get_logger",
    "LogConfig",
    "LogLevel",
    "set_request_context",
    "clear_request_context",
    "get_request_context",
    "log_execution_time",
    "log_entry_exit",
    "StructuredLogBuilder",
    "log_builder",
    "AuditLogger",
    "get_audit_logger",
    
    # Tracing
    "TracingManager",
    "get_tracing_manager",
    "TraceConfig",
    "SpanAttributes",
    "DatabaseSystems",
    "RPCSystems",
    "trace_operation",
    
    # Health
    "HealthStatus",
    "ProbeType",
    "HealthCheckResult",
    "HealthConfig",
    "HealthCheck",
    "HealthRegistry",
    "get_health_registry",
    "create_health_router",
    "register_health_check",
    "mark_startup_complete",
    "check_basic_liveness",
    "check_startup_status",
    "create_database_check",
    "create_redis_check",
    "create_memory_check",
    "create_disk_check",
    
    # Middleware
    "RequestLoggingMiddleware",
    "MetricsCollectionMiddleware",
    "TracePropagationMiddleware",
    "ErrorTrackingMiddleware",
    "SecurityHeadersMiddleware",
    "RateLimitMiddleware",
    "CORSMiddlewareConfig",
    "setup_observability_middleware",
    "track_request",
]

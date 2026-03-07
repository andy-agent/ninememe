"""
NeutralNet OpenTelemetry Integration Module

Provides automatic instrumentation, custom spans, and baggage propagation
for distributed tracing across the NeutralNet system.

Technical Stack: OpenTelemetry + Prometheus + Grafana + Loki + Tempo
"""

import os
import logging
from contextlib import contextmanager
from typing import Optional, Dict, Any, Callable
from functools import wraps

from opentelemetry import trace, baggage
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.sdk.resources import Resource, SERVICE_NAME, SERVICE_VERSION, DEPLOYMENT_ENVIRONMENT
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.exporter.prometheus import PrometheusMetricReader
from opentelemetry.sdk.metrics import MeterProvider
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.instrumentation.redis import RedisInstrumentor
from opentelemetry.instrumentation.pymongo import PymongoInstrumentor
from opentelemetry.instrumentation.aiohttp_client import AioHttpClientInstrumentor
from opentelemetry.trace import Status, StatusCode
from opentelemetry.propagate import set_global_textmap, extract, inject
from opentelemetry.propagators.composite import CompositePropagator
from opentelemetry.propagators.b3 import B3Format
from opentelemetry.trace.propagation.tracecontext import TraceContextTextMapPropagator

# Configure logging
logger = logging.getLogger(__name__)

# Global tracer instance
_tracer: Optional[trace.Tracer] = None
_meter = None


class TelemetryConfig:
    """Configuration for OpenTelemetry setup."""
    
    SERVICE_NAME = os.getenv("OTEL_SERVICE_NAME", "neutralnet")
    SERVICE_VERSION = os.getenv("OTEL_SERVICE_VERSION", "1.0.0")
    ENVIRONMENT = os.getenv("OTEL_ENVIRONMENT", "development")
    OTEL_ENDPOINT = os.getenv("OTEL_EXPORTER_OTLP_ENDPOINT", "http://otel-collector:4317")
    OTEL_TIMEOUT = int(os.getenv("OTEL_EXPORTER_OTLP_TIMEOUT", "10000"))
    ENABLE_TRACING = os.getenv("OTEL_TRACES_ENABLED", "true").lower() == "true"
    ENABLE_METRICS = os.getenv("OTEL_METRICS_ENABLED", "true").lower() == "true"
    SAMPLING_RATE = float(os.getenv("OTEL_TRACES_SAMPLER_ARG", "1.0"))


def create_resource() -> Resource:
    """Create OpenTelemetry resource with service attributes."""
    return Resource.create({
        SERVICE_NAME: TelemetryConfig.SERVICE_NAME,
        SERVICE_VERSION: TelemetryConfig.SERVICE_VERSION,
        DEPLOYMENT_ENVIRONMENT: TelemetryConfig.ENVIRONMENT,
        "service.namespace": "neutralnet",
        "service.instance.id": os.getenv("HOSTNAME", "unknown"),
        "host.name": os.getenv("HOSTNAME", "unknown"),
    })


def setup_telemetry(
    service_name: Optional[str] = None,
    service_version: Optional[str] = None,
    environment: Optional[str] = None
) -> trace.Tracer:
    """
    Initialize OpenTelemetry with automatic instrumentation.
    
    Args:
        service_name: Name of the service
        service_version: Version of the service
        environment: Deployment environment
        
    Returns:
        Configured tracer instance
    """
    global _tracer, _meter
    
    # Update config if provided
    if service_name:
        TelemetryConfig.SERVICE_NAME = service_name
    if service_version:
        TelemetryConfig.SERVICE_VERSION = service_version
    if environment:
        TelemetryConfig.ENVIRONMENT = environment
    
    # Create resource
    resource = create_resource()
    
    # Setup propagators for distributed tracing (W3C Trace Context + B3)
    set_global_textmap(CompositePropagator([
        TraceContextTextMapPropagator(),
        B3Format()
    ]))
    
    # Configure tracer provider
    if TelemetryConfig.ENABLE_TRACING:
        provider = TracerProvider(
            resource=resource,
            sampler=trace.ParentBasedTraceIdRatioSampler(TelemetryConfig.SAMPLING_RATE)
        )
        
        # Add OTLP exporter for Tempo
        try:
            otlp_exporter = OTLPSpanExporter(
                endpoint=TelemetryConfig.OTEL_ENDPOINT,
                timeout=TelemetryConfig.OTEL_TIMEOUT
            )
            provider.add_span_processor(BatchSpanProcessor(otlp_exporter))
            logger.info(f"OTLP exporter configured: {TelemetryConfig.OTEL_ENDPOINT}")
        except Exception as e:
            logger.warning(f"Failed to configure OTLP exporter: {e}")
        
        trace.set_tracer_provider(provider)
        _tracer = trace.get_tracer(TelemetryConfig.SERVICE_NAME, TelemetryConfig.SERVICE_VERSION)
        logger.info(f"Tracing enabled for {TelemetryConfig.SERVICE_NAME}")
    
    # Configure metrics provider
    if TelemetryConfig.ENABLE_METRICS:
        reader = PrometheusMetricReader()
        metrics_provider = MeterProvider(resource=resource, metric_readers=[reader])
        from opentelemetry import metrics
        metrics.set_meter_provider(metrics_provider)
        _meter = metrics.get_meter(TelemetryConfig.SERVICE_NAME, TelemetryConfig.SERVICE_VERSION)
        logger.info("Metrics enabled with Prometheus reader")
    
    return _tracer


def instrument_fastapi(app):
    """Instrument FastAPI application with OpenTelemetry."""
    if TelemetryConfig.ENABLE_TRACING:
        FastAPIInstrumentor.instrument_app(
            app,
            tracer_provider=trace.get_tracer_provider(),
            excluded_urls="/health,/metrics"  # Exclude health and metrics endpoints
        )
        logger.info("FastAPI instrumented")


def instrument_redis():
    """Instrument Redis client with OpenTelemetry."""
    if TelemetryConfig.ENABLE_TRACING:
        RedisInstrumentor().instrument()
        logger.info("Redis instrumented")


def instrument_mongodb():
    """Instrument MongoDB client with OpenTelemetry."""
    if TelemetryConfig.ENABLE_TRACING:
        PymongoInstrumentor().instrument()
        logger.info("MongoDB instrumented")


def instrument_aiohttp():
    """Instrument aiohttp client with OpenTelemetry."""
    if TelemetryConfig.ENABLE_TRACING:
        AioHttpClientInstrumentor().instrument()
        logger.info("aiohttp client instrumented")


def auto_instrument(app=None):
    """
    Apply all automatic instrumentations.
    
    Args:
        app: FastAPI application instance (optional)
    """
    setup_telemetry()
    
    if app:
        instrument_fastapi(app)
    
    instrument_redis()
    instrument_mongodb()
    instrument_aiohttp()
    
    logger.info("Auto-instrumentation complete")


def get_tracer(name: Optional[str] = None) -> trace.Tracer:
    """Get the global tracer instance."""
    global _tracer
    if _tracer is None:
        _tracer = trace.get_tracer(name or TelemetryConfig.SERVICE_NAME)
    return _tracer


def get_meter():
    """Get the global meter instance."""
    global _meter
    if _meter is None:
        from opentelemetry import metrics
        _meter = metrics.get_meter(TelemetryConfig.SERVICE_NAME)
    return _meter


# ============================================================================
# Custom Span Decorators and Context Managers
# ============================================================================

def traced(
    span_name: Optional[str] = None,
    attributes: Optional[Dict[str, Any]] = None,
    kind: trace.SpanKind = trace.SpanKind.INTERNAL
):
    """
    Decorator to create a custom span for function execution.
    
    Args:
        span_name: Name of the span (defaults to function name)
        attributes: Additional attributes to add to the span
        kind: Span kind (INTERNAL, SERVER, CLIENT, PRODUCER, CONSUMER)
        
    Example:
        @traced(span_name="process_payment", attributes={"currency": "USD"})
        async def process_payment(amount: float):
            ...
    """
    def decorator(func: Callable) -> Callable:
        @wraps(func)
        async def async_wrapper(*args, **kwargs):
            tracer = get_tracer()
            name = span_name or func.__name__
            
            with tracer.start_as_current_span(name, kind=kind) as span:
                # Add function attributes
                span.set_attribute("function.name", func.__name__)
                span.set_attribute("function.module", func.__module__)
                
                # Add custom attributes
                if attributes:
                    for key, value in attributes.items():
                        span.set_attribute(f"custom.{key}", value)
                
                # Add arguments as attributes (safely)
                for i, arg in enumerate(args):
                    if isinstance(arg, (str, int, float, bool)):
                        span.set_attribute(f"arg.{i}", arg)
                
                for key, value in kwargs.items():
                    if isinstance(value, (str, int, float, bool)):
                        span.set_attribute(f"kwarg.{key}", value)
                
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
            tracer = get_tracer()
            name = span_name or func.__name__
            
            with tracer.start_as_current_span(name, kind=kind) as span:
                span.set_attribute("function.name", func.__name__)
                span.set_attribute("function.module", func.__module__)
                
                if attributes:
                    for key, value in attributes.items():
                        span.set_attribute(f"custom.{key}", value)
                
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


@contextmanager
def span_context(
    name: str,
    attributes: Optional[Dict[str, Any]] = None,
    kind: trace.SpanKind = trace.SpanKind.INTERNAL
):
    """
    Context manager for creating custom spans.
    
    Example:
        with span_context("database_query", {"table": "users"}) as span:
            result = db.execute(query)
            span.set_attribute("rows_returned", len(result))
    """
    tracer = get_tracer()
    with tracer.start_as_current_span(name, kind=kind) as span:
        if attributes:
            for key, value in attributes.items():
                span.set_attribute(key, value)
        try:
            yield span
            span.set_status(Status(StatusCode.OK))
        except Exception as e:
            span.set_status(Status(StatusCode.ERROR, str(e)))
            span.record_exception(e)
            raise


# ============================================================================
# Baggage Propagation
# ============================================================================

def set_baggage(key: str, value: str) -> None:
    """
    Set baggage item for propagation across service boundaries.
    
    Args:
        key: Baggage key
        value: Baggage value
        
    Example:
        set_baggage("user_id", "12345")
        set_baggage("tenant_id", "acme-corp")
    """
    baggage.set_baggage(key, value)


def get_baggage(key: str) -> Optional[str]:
    """
    Get baggage item from current context.
    
    Args:
        key: Baggage key
        
    Returns:
        Baggage value or None
    """
    value = baggage.get_baggage(key)
    return value


def get_all_baggage() -> Dict[str, str]:
    """Get all baggage items from current context."""
    return dict(baggage.get_all())


def propagate_context(carrier: Dict[str, str]) -> Dict[str, str]:
    """
    Inject current trace context into carrier for propagation.
    
    Args:
        carrier: Dictionary to inject context into (e.g., HTTP headers)
        
    Returns:
        Updated carrier with trace context
    """
    inject(carrier)
    return carrier


def extract_context(carrier: Dict[str, str]) -> trace.SpanContext:
    """
    Extract trace context from carrier.
    
    Args:
        carrier: Dictionary containing trace context (e.g., HTTP headers)
        
    Returns:
        Extracted span context
    """
    return extract(carrier)


# ============================================================================
# Span Event Helpers
# ============================================================================

def add_event(
    span: trace.Span,
    name: str,
    attributes: Optional[Dict[str, Any]] = None,
    timestamp: Optional[int] = None
) -> None:
    """
    Add an event to a span.
    
    Args:
        span: The span to add event to
        name: Event name
        attributes: Event attributes
        timestamp: Optional timestamp in nanoseconds
    """
    if timestamp:
        span.add_event(name, attributes, timestamp)
    else:
        span.add_event(name, attributes)


def set_span_error(span: trace.Span, exception: Exception) -> None:
    """Mark span as error and record exception."""
    span.set_status(Status(StatusCode.ERROR, str(exception)))
    span.record_exception(exception)


# ============================================================================
# Shutdown
# ============================================================================

def shutdown_telemetry():
    """Gracefully shutdown telemetry providers."""
    try:
        provider = trace.get_tracer_provider()
        if hasattr(provider, 'shutdown'):
            provider.shutdown()
            logger.info("Tracer provider shutdown complete")
    except Exception as e:
        logger.warning(f"Error during tracer shutdown: {e}")


# ============================================================================
# Convenience Exports
# ============================================================================

__all__ = [
    # Setup
    'setup_telemetry',
    'auto_instrument',
    'instrument_fastapi',
    'instrument_redis',
    'instrument_mongodb',
    'instrument_aiohttp',
    'get_tracer',
    'get_meter',
    'shutdown_telemetry',
    
    # Span decorators and context
    'traced',
    'span_context',
    
    # Baggage
    'set_baggage',
    'get_baggage',
    'get_all_baggage',
    'propagate_context',
    'extract_context',
    
    # Events
    'add_event',
    'set_span_error',
    
    # Config
    'TelemetryConfig',
]

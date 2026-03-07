"""
NeutralNet Metrics Collection Module

Provides comprehensive metrics collection for:
- Request counters and latency histograms
- Error rate tracking
- Business metrics (ledger, sessions, registry)

Technical Stack: OpenTelemetry Metrics + Prometheus
"""

import os
import time
import logging
from typing import Optional, Dict, Any, List
from contextlib import contextmanager
from dataclasses import dataclass
from enum import Enum

from opentelemetry import metrics
from opentelemetry.metrics import Counter, Histogram, UpDownCounter, ObservableGauge

logger = logging.getLogger(__name__)

# Service name for metric naming
SERVICE_NAME = os.getenv("OTEL_SERVICE_NAME", "neutralnet")


class MetricNames:
    """Standardized metric names following Prometheus naming conventions."""
    
    # HTTP Request Metrics
    HTTP_REQUESTS_TOTAL = "http_requests_total"
    HTTP_REQUEST_DURATION = "http_request_duration_seconds"
    HTTP_REQUEST_SIZE = "http_request_size_bytes"
    HTTP_RESPONSE_SIZE = "http_response_size_bytes"
    
    # Error Metrics
    ERRORS_TOTAL = "errors_total"
    ERROR_RATE = "error_rate"
    
    # Business Metrics - Sessions
    SESSIONS_ACTIVE = "sessions_active"
    SESSIONS_CREATED_TOTAL = "sessions_created_total"
    SESSIONS_CLOSED_TOTAL = "sessions_closed_total"
    SESSION_DURATION = "session_duration_seconds"
    
    # Business Metrics - Ledger
    LEDGER_TRANSACTIONS_TOTAL = "ledger_transactions_total"
    LEDGER_TRANSACTION_DURATION = "ledger_transaction_duration_seconds"
    LEDGER_BALANCE = "ledger_balance"
    LEDGER_ENTRIES_TOTAL = "ledger_entries_total"
    
    # Business Metrics - Registry
    REGISTRY_NODES_TOTAL = "registry_nodes_total"
    REGISTRY_NODES_ACTIVE = "registry_nodes_active"
    REGISTRY_LOOKUP_DURATION = "registry_lookup_duration_seconds"
    REGISTRY_UPDATES_TOTAL = "registry_updates_total"
    
    # Circuit Breaker Metrics
    CIRCUIT_BREAKER_STATE = "circuit_breaker_state"
    CIRCUIT_BREAKER_FAILURES = "circuit_breaker_failures_total"
    CIRCUIT_BREAKER_SUCCESSES = "circuit_breaker_successes_total"
    
    # System Metrics
    SYSTEM_UPTIME = "system_uptime_seconds"
    SYSTEM_MEMORY_USAGE = "system_memory_usage_bytes"
    SYSTEM_CPU_USAGE = "system_cpu_usage_percent"


class MetricUnits:
    """Standard metric units."""
    SECONDS = "s"
    BYTES = "By"
    COUNT = "1"
    PERCENT = "%"


@dataclass
class MetricConfig:
    """Configuration for metric collection."""
    enabled: bool = True
    export_interval_ms: int = 60000
    histogram_buckets: List[float] = None
    
    def __post_init__(self):
        if self.histogram_buckets is None:
            # Default histogram buckets for latency (in seconds)
            self.histogram_buckets = [
                0.005, 0.01, 0.025, 0.05, 0.075, 0.1, 0.25, 0.5,
                0.75, 1.0, 2.5, 5.0, 7.5, 10.0, 25.0, 50.0, 75.0, 100.0
            ]


class MetricsCollector:
    """
    Centralized metrics collector for NeutralNet.
    
    Provides methods for recording various types of metrics
    with automatic labeling and aggregation.
    """
    
    _instance: Optional['MetricsCollector'] = None
    
    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
            cls._instance._initialized = False
        return cls._instance
    
    def __init__(self):
        if self._initialized:
            return
            
        self.config = MetricConfig()
        self._meter = metrics.get_meter(SERVICE_NAME)
        self._counters: Dict[str, Counter] = {}
        self._histograms: Dict[str, Histogram] = {}
        self._up_down_counters: Dict[str, UpDownCounter] = {}
        self._gauges: Dict[str, ObservableGauge] = {}
        self._initialized = True
        
        self._initialize_metrics()
        logger.info("Metrics collector initialized")
    
    def _initialize_metrics(self):
        """Initialize all standard metrics."""
        
        # HTTP Request Counter
        self._counters[MetricNames.HTTP_REQUESTS_TOTAL] = self._meter.create_counter(
            name=MetricNames.HTTP_REQUESTS_TOTAL,
            description="Total number of HTTP requests",
            unit=MetricUnits.COUNT
        )
        
        # HTTP Request Duration Histogram
        self._histograms[MetricNames.HTTP_REQUEST_DURATION] = self._meter.create_histogram(
            name=MetricNames.HTTP_REQUEST_DURATION,
            description="HTTP request duration in seconds",
            unit=MetricUnits.SECONDS
        )
        
        # HTTP Request Size
        self._histograms[MetricNames.HTTP_REQUEST_SIZE] = self._meter.create_histogram(
            name=MetricNames.HTTP_REQUEST_SIZE,
            description="HTTP request size in bytes",
            unit=MetricUnits.BYTES
        )
        
        # HTTP Response Size
        self._histograms[MetricNames.HTTP_RESPONSE_SIZE] = self._meter.create_histogram(
            name=MetricNames.HTTP_RESPONSE_SIZE,
            description="HTTP response size in bytes",
            unit=MetricUnits.BYTES
        )
        
        # Error Counter
        self._counters[MetricNames.ERRORS_TOTAL] = self._meter.create_counter(
            name=MetricNames.ERRORS_TOTAL,
            description="Total number of errors",
            unit=MetricUnits.COUNT
        )
        
        # Session Metrics
        self._up_down_counters[MetricNames.SESSIONS_ACTIVE] = self._meter.create_up_down_counter(
            name=MetricNames.SESSIONS_ACTIVE,
            description="Number of active sessions",
            unit=MetricUnits.COUNT
        )
        
        self._counters[MetricNames.SESSIONS_CREATED_TOTAL] = self._meter.create_counter(
            name=MetricNames.SESSIONS_CREATED_TOTAL,
            description="Total number of sessions created",
            unit=MetricUnits.COUNT
        )
        
        self._counters[MetricNames.SESSIONS_CLOSED_TOTAL] = self._meter.create_counter(
            name=MetricNames.SESSIONS_CLOSED_TOTAL,
            description="Total number of sessions closed",
            unit=MetricUnits.COUNT
        )
        
        self._histograms[MetricNames.SESSION_DURATION] = self._meter.create_histogram(
            name=MetricNames.SESSION_DURATION,
            description="Session duration in seconds",
            unit=MetricUnits.SECONDS
        )
        
        # Ledger Metrics
        self._counters[MetricNames.LEDGER_TRANSACTIONS_TOTAL] = self._meter.create_counter(
            name=MetricNames.LEDGER_TRANSACTIONS_TOTAL,
            description="Total number of ledger transactions",
            unit=MetricUnits.COUNT
        )
        
        self._histograms[MetricNames.LEDGER_TRANSACTION_DURATION] = self._meter.create_histogram(
            name=MetricNames.LEDGER_TRANSACTION_DURATION,
            description="Ledger transaction duration in seconds",
            unit=MetricUnits.SECONDS
        )
        
        self._counters[MetricNames.LEDGER_ENTRIES_TOTAL] = self._meter.create_counter(
            name=MetricNames.LEDGER_ENTRIES_TOTAL,
            description="Total number of ledger entries",
            unit=MetricUnits.COUNT
        )
        
        # Registry Metrics
        self._up_down_counters[MetricNames.REGISTRY_NODES_ACTIVE] = self._meter.create_up_down_counter(
            name=MetricNames.REGISTRY_NODES_ACTIVE,
            description="Number of active registry nodes",
            unit=MetricUnits.COUNT
        )
        
        self._histograms[MetricNames.REGISTRY_LOOKUP_DURATION] = self._meter.create_histogram(
            name=MetricNames.REGISTRY_LOOKUP_DURATION,
            description="Registry lookup duration in seconds",
            unit=MetricUnits.SECONDS
        )
        
        self._counters[MetricNames.REGISTRY_UPDATES_TOTAL] = self._meter.create_counter(
            name=MetricNames.REGISTRY_UPDATES_TOTAL,
            description="Total number of registry updates",
            unit=MetricUnits.COUNT
        )
        
        # Circuit Breaker Metrics
        self._counters[MetricNames.CIRCUIT_BREAKER_FAILURES] = self._meter.create_counter(
            name=MetricNames.CIRCUIT_BREAKER_FAILURES,
            description="Total number of circuit breaker failures",
            unit=MetricUnits.COUNT
        )
        
        self._counters[MetricNames.CIRCUIT_BREAKER_SUCCESSES] = self._meter.create_counter(
            name=MetricNames.CIRCUIT_BREAKER_SUCCESSES,
            description="Total number of circuit breaker successes",
            unit=MetricUnits.COUNT
        )
    
    # =========================================================================
    # HTTP Request Metrics
    # =========================================================================
    
    def record_http_request(
        self,
        method: str,
        route: str,
        status_code: int,
        duration: float,
        request_size: Optional[int] = None,
        response_size: Optional[int] = None,
        error_type: Optional[str] = None
    ) -> None:
        """
        Record HTTP request metrics.
        
        Args:
            method: HTTP method (GET, POST, etc.)
            route: Request route/path
            status_code: HTTP status code
            duration: Request duration in seconds
            request_size: Request body size in bytes
            response_size: Response body size in bytes
            error_type: Type of error if request failed
        """
        labels = {
            "method": method,
            "route": route,
            "status_code": str(status_code),
            "status_class": f"{status_code // 100}xx"
        }
        
        # Record request counter
        self._counters[MetricNames.HTTP_REQUESTS_TOTAL].add(1, labels)
        
        # Record duration
        self._histograms[MetricNames.HTTP_REQUEST_DURATION].record(duration, labels)
        
        # Record sizes if provided
        if request_size is not None:
            self._histograms[MetricNames.HTTP_REQUEST_SIZE].record(request_size, labels)
        if response_size is not None:
            self._histograms[MetricNames.HTTP_RESPONSE_SIZE].record(response_size, labels)
        
        # Record error if status code indicates failure
        if status_code >= 400:
            error_labels = {**labels, "error_type": error_type or "http_error"}
            self._counters[MetricNames.ERRORS_TOTAL].add(1, error_labels)
    
    # =========================================================================
    # Session Metrics
    # =========================================================================
    
    def record_session_created(self, session_type: str = "default") -> None:
        """Record session creation."""
        self._counters[MetricNames.SESSIONS_CREATED_TOTAL].add(1, {"session_type": session_type})
        self._up_down_counters[MetricNames.SESSIONS_ACTIVE].add(1, {"session_type": session_type})
    
    def record_session_closed(
        self,
        duration: float,
        session_type: str = "default",
        close_reason: str = "normal"
    ) -> None:
        """
        Record session closure.
        
        Args:
            duration: Session duration in seconds
            session_type: Type of session
            close_reason: Reason for closure (normal, timeout, error)
        """
        labels = {"session_type": session_type, "close_reason": close_reason}
        self._counters[MetricNames.SESSIONS_CLOSED_TOTAL].add(1, labels)
        self._up_down_counters[MetricNames.SESSIONS_ACTIVE].add(-1, {"session_type": session_type})
        self._histograms[MetricNames.SESSION_DURATION].record(duration, labels)
    
    # =========================================================================
    # Ledger Metrics
    # =========================================================================
    
    def record_ledger_transaction(
        self,
        transaction_type: str,
        duration: float,
        success: bool = True,
        entries_count: int = 1
    ) -> None:
        """
        Record ledger transaction metrics.
        
        Args:
            transaction_type: Type of transaction (credit, debit, transfer)
            duration: Transaction duration in seconds
            success: Whether transaction succeeded
            entries_count: Number of ledger entries
        """
        labels = {
            "transaction_type": transaction_type,
            "success": str(success).lower()
        }
        
        self._counters[MetricNames.LEDGER_TRANSACTIONS_TOTAL].add(1, labels)
        self._histograms[MetricNames.LEDGER_TRANSACTION_DURATION].record(duration, labels)
        self._counters[MetricNames.LEDGER_ENTRIES_TOTAL].add(entries_count, labels)
    
    def record_ledger_balance(self, account_id: str, balance: float, currency: str = "NNC") -> None:
        """
        Record ledger balance (for tracking, not actual balance storage).
        
        Args:
            account_id: Account identifier
            balance: Current balance
            currency: Currency code
        """
        # This would typically use an ObservableGauge
        # For now, we log it as it requires async callback
        logger.debug(f"Ledger balance recorded: {account_id}={balance} {currency}")
    
    # =========================================================================
    # Registry Metrics
    # =========================================================================
    
    def record_registry_node_added(self, node_type: str = "default") -> None:
        """Record registry node addition."""
        self._up_down_counters[MetricNames.REGISTRY_NODES_ACTIVE].add(1, {"node_type": node_type})
        self._counters[MetricNames.REGISTRY_UPDATES_TOTAL].add(1, {"update_type": "add", "node_type": node_type})
    
    def record_registry_node_removed(self, node_type: str = "default") -> None:
        """Record registry node removal."""
        self._up_down_counters[MetricNames.REGISTRY_NODES_ACTIVE].add(-1, {"node_type": node_type})
        self._counters[MetricNames.REGISTRY_UPDATES_TOTAL].add(1, {"update_type": "remove", "node_type": node_type})
    
    def record_registry_lookup(self, duration: float, cache_hit: bool = False) -> None:
        """
        Record registry lookup metrics.
        
        Args:
            duration: Lookup duration in seconds
            cache_hit: Whether lookup was served from cache
        """
        labels = {"cache_hit": str(cache_hit).lower()}
        self._histograms[MetricNames.REGISTRY_LOOKUP_DURATION].record(duration, labels)
    
    # =========================================================================
    # Circuit Breaker Metrics
    # =========================================================================
    
    def record_circuit_breaker_failure(self, circuit_name: str) -> None:
        """Record circuit breaker failure."""
        self._counters[MetricNames.CIRCUIT_BREAKER_FAILURES].add(1, {"circuit_name": circuit_name})
    
    def record_circuit_breaker_success(self, circuit_name: str) -> None:
        """Record circuit breaker success."""
        self._counters[MetricNames.CIRCUIT_BREAKER_SUCCESSES].add(1, {"circuit_name": circuit_name})
    
    # =========================================================================
    # Error Metrics
    # =========================================================================
    
    def record_error(
        self,
        error_type: str,
        component: str,
        severity: str = "error"
    ) -> None:
        """
        Record error occurrence.
        
        Args:
            error_type: Type of error (exception class, error code)
            component: Component where error occurred
            severity: Error severity (error, warning, critical)
        """
        labels = {
            "error_type": error_type,
            "component": component,
            "severity": severity
        }
        self._counters[MetricNames.ERRORS_TOTAL].add(1, labels)
    
    # =========================================================================
    # Custom Metrics
    # =========================================================================
    
    def create_counter(
        self,
        name: str,
        description: str,
        unit: str = MetricUnits.COUNT
    ) -> Counter:
        """Create a custom counter metric."""
        if name not in self._counters:
            self._counters[name] = self._meter.create_counter(
                name=name,
                description=description,
                unit=unit
            )
        return self._counters[name]
    
    def create_histogram(
        self,
        name: str,
        description: str,
        unit: str = MetricUnits.SECONDS
    ) -> Histogram:
        """Create a custom histogram metric."""
        if name not in self._histograms:
            self._histograms[name] = self._meter.create_histogram(
                name=name,
                description=description,
                unit=unit
            )
        return self._histograms[name]


# Global metrics collector instance
_metrics_collector: Optional[MetricsCollector] = None


def get_metrics_collector() -> MetricsCollector:
    """Get the global metrics collector instance."""
    global _metrics_collector
    if _metrics_collector is None:
        _metrics_collector = MetricsCollector()
    return _metrics_collector


# ============================================================================
# Convenience Functions
# ============================================================================

def record_http_request(*args, **kwargs) -> None:
    """Convenience function to record HTTP request metrics."""
    get_metrics_collector().record_http_request(*args, **kwargs)


def record_session_created(*args, **kwargs) -> None:
    """Convenience function to record session creation."""
    get_metrics_collector().record_session_created(*args, **kwargs)


def record_session_closed(*args, **kwargs) -> None:
    """Convenience function to record session closure."""
    get_metrics_collector().record_session_closed(*args, **kwargs)


def record_ledger_transaction(*args, **kwargs) -> None:
    """Convenience function to record ledger transaction."""
    get_metrics_collector().record_ledger_transaction(*args, **kwargs)


def record_registry_lookup(*args, **kwargs) -> None:
    """Convenience function to record registry lookup."""
    get_metrics_collector().record_registry_lookup(*args, **kwargs)


def record_error(*args, **kwargs) -> None:
    """Convenience function to record error."""
    get_metrics_collector().record_error(*args, **kwargs)


# ============================================================================
# Timing Context Manager
# ============================================================================

@contextmanager
def timed_operation(
    operation_type: str,
    component: str,
    record_metric: Optional[callable] = None
):
    """
    Context manager for timing operations.
    
    Example:
        with timed_operation("database_query", "ledger"):
            result = db.execute(query)
    """
    start_time = time.time()
    try:
        yield
    finally:
        duration = time.time() - start_time
        if record_metric:
            record_metric(operation_type, component, duration)


class Timer:
    """Timer class for manual timing of operations."""
    
    def __init__(self):
        self.start_time: Optional[float] = None
        self.duration: Optional[float] = None
    
    def start(self) -> 'Timer':
        """Start the timer."""
        self.start_time = time.time()
        return self
    
    def stop(self) -> float:
        """Stop the timer and return duration."""
        if self.start_time is None:
            raise RuntimeError("Timer not started")
        self.duration = time.time() - self.start_time
        return self.duration
    
    def __enter__(self) -> 'Timer':
        self.start()
        return self
    
    def __exit__(self, *args):
        self.stop()


# ============================================================================
# Exports
# ============================================================================

__all__ = [
    'MetricsCollector',
    'MetricNames',
    'MetricUnits',
    'MetricConfig',
    'get_metrics_collector',
    'record_http_request',
    'record_session_created',
    'record_session_closed',
    'record_ledger_transaction',
    'record_registry_lookup',
    'record_error',
    'timed_operation',
    'Timer',
]

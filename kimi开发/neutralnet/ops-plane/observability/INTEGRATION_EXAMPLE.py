"""
NeutralNet Observability Integration Example

This example demonstrates how to integrate the observability module
into a FastAPI application.
"""

from fastapi import FastAPI, Request, HTTPException
from fastapi.responses import JSONResponse
from contextlib import asynccontextmanager
import asyncio

# Import observability components
from ops-plane.observability import (
    # Telemetry
    setup_telemetry,
    shutdown_telemetry,
    traced,
    set_baggage,
    get_baggage,
    span_context,
    
    # Metrics
    get_metrics_collector,
    record_http_request,
    record_ledger_transaction,
    record_session_created,
    record_session_closed,
    Timer,
    
    # Logging
    setup_logging,
    get_logger,
    set_request_context,
    clear_request_context,
    get_audit_logger,
    
    # Tracing
    get_tracing_manager,
    trace_operation,
    SpanAttributes,
    
    # Health
    create_health_router,
    register_health_check,
    HealthCheckResult,
    HealthStatus,
    mark_startup_complete,
    
    # Middleware
    setup_observability_middleware,
)


# Setup logging first
setup_logging()
logger = get_logger("example_app")


# Application lifespan manager
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan events."""
    # Startup
    logger.info("Application starting up")
    
    # Initialize telemetry
    setup_telemetry(
        service_name="neutralnet-api",
        service_version="1.0.0",
        environment="development"
    )
    
    # Register custom health checks
    await register_custom_health_checks()
    
    # Mark startup complete
    mark_startup_complete()
    logger.info("Application startup complete")
    
    yield
    
    # Shutdown
    logger.info("Application shutting down")
    shutdown_telemetry()


# Create FastAPI application
app = FastAPI(
    title="NeutralNet API",
    description="NeutralNet API with full observability",
    version="1.0.0",
    lifespan=lifespan
)

# Setup observability middleware
setup_observability_middleware(
    app,
    enable_request_logging=True,
    enable_metrics=True,
    enable_tracing=True,
    enable_error_tracking=True,
    enable_security_headers=True,
)

# Add health endpoints
app.include_router(create_health_router())

# Get metrics collector
metrics = get_metrics_collector()
audit_logger = get_audit_logger()
tracing = get_tracing_manager()


async def register_custom_health_checks():
    """Register custom health checks."""
    
    async def check_database() -> HealthCheckResult:
        """Check database connectivity."""
        # Simulate database check
        await asyncio.sleep(0.01)
        return HealthCheckResult(
            name="database",
            status=HealthStatus.HEALTHY,
            message="Database connection is healthy"
        )
    
    async def check_cache() -> HealthCheckResult:
        """Check cache connectivity."""
        # Simulate cache check
        await asyncio.sleep(0.01)
        return HealthCheckResult(
            name="cache",
            status=HealthStatus.HEALTHY,
            message="Cache connection is healthy"
        )
    
    register_health_check(
        name="database",
        check_func=check_database,
        probe_types=["readiness", "liveness"],
        critical=True
    )
    
    register_health_check(
        name="cache",
        check_func=check_cache,
        probe_types=["readiness"],
        critical=False
    )


# ============================================================================
# Example Endpoints
# ============================================================================

@app.get("/")
async def root():
    """Root endpoint."""
    logger.info("Root endpoint called")
    return {"message": "Welcome to NeutralNet API", "version": "1.0.0"}


@app.get("/health")
async def health():
    """Health check endpoint."""
    return {"status": "healthy"}


@app.post("/sessions")
@traced(span_name="create_session", attributes={"operation": "create"})
async def create_session(request: Request):
    """Create a new session."""
    # Set request context
    request_id = request.headers.get("X-Request-ID", "unknown")
    user_id = request.headers.get("X-User-ID", "anonymous")
    set_request_context(request_id=request_id, user_id=user_id)
    
    try:
        # Simulate session creation
        with Timer() as timer:
            await asyncio.sleep(0.1)  # Simulate work
        
        # Record metrics
        record_session_created(session_type="user")
        
        # Log audit event
        audit_logger.log(
            action="session_create",
            resource_type="session",
            resource_id="session-123",
            user_id=user_id
        )
        
        logger.info(
            "Session created",
            session_id="session-123",
            user_id=user_id,
            duration_ms=timer.duration * 1000
        )
        
        return {"session_id": "session-123", "status": "created"}
        
    finally:
        clear_request_context()


@app.delete("/sessions/{session_id}")
@traced(span_name="close_session")
async def close_session(session_id: str, request: Request):
    """Close a session."""
    # Simulate session closure
    await asyncio.sleep(0.05)
    
    # Record metrics
    record_session_closed(
        duration=300.0,  # 5 minutes
        session_type="user",
        close_reason="normal"
    )
    
    logger.info("Session closed", session_id=session_id)
    
    return {"session_id": session_id, "status": "closed"}


@app.post("/ledger/transactions")
@traced(span_name="ledger_transaction", attributes={"component": "ledger"})
async def create_transaction(request: Request):
    """Create a ledger transaction."""
    import time
    
    start_time = time.time()
    
    try:
        # Simulate transaction processing
        with tracing.trace_ledger_operation(
            operation="transfer",
            account_id="account-123",
            transaction_id="tx-456"
        ):
            await asyncio.sleep(0.2)  # Simulate work
        
        duration = time.time() - start_time
        
        # Record metrics
        record_ledger_transaction(
            transaction_type="transfer",
            duration=duration,
            success=True,
            entries_count=2
        )
        
        # Log audit event
        audit_logger.log_ledger_transaction(
            transaction_id="tx-456",
            transaction_type="transfer",
            from_account="account-123",
            to_account="account-789",
            amount=100.0,
            user_id="user-001",
            success=True
        )
        
        return {
            "transaction_id": "tx-456",
            "status": "completed",
            "amount": 100.0
        }
        
    except Exception as e:
        duration = time.time() - start_time
        record_ledger_transaction(
            transaction_type="transfer",
            duration=duration,
            success=False
        )
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/ledger/balance/{account_id}")
@trace_operation(component="ledger", attributes={"operation": "query"})
async def get_balance(account_id: str):
    """Get account balance."""
    # Simulate database query with tracing
    with tracing.trace_db_query(
        system="postgresql",
        statement="SELECT balance FROM accounts WHERE id = $1",
        operation="SELECT",
        table="accounts"
    ):
        await asyncio.sleep(0.05)
    
    return {"account_id": account_id, "balance": 1000.0, "currency": "NNC"}


@app.get("/registry/nodes")
async def list_nodes(request: Request):
    """List registry nodes."""
    import time
    
    start_time = time.time()
    
    # Simulate registry lookup
    await asyncio.sleep(0.03)
    
    duration = time.time() - start_time
    
    # Record metrics
    from ops-plane.observability.metrics import get_metrics_collector
    metrics = get_metrics_collector()
    metrics.record_registry_lookup(duration=duration, cache_hit=True)
    
    return {
        "nodes": [
            {"id": "node-1", "status": "active"},
            {"id": "node-2", "status": "active"},
        ]
    }


@app.get("/error")
async def trigger_error():
    """Endpoint that triggers an error (for testing)."""
    try:
        # Simulate an error
        raise ValueError("Simulated error for testing")
    except Exception as e:
        # Record error metric
        from ops-plane.observability.metrics import get_metrics_collector
        metrics = get_metrics_collector()
        metrics.record_error(
            error_type="ValueError",
            component="api",
            severity="error"
        )
        raise HTTPException(status_code=500, detail=str(e))


# ============================================================================
# Custom Metrics Example
# ==========================================================================

@app.get("/metrics/custom")
async def custom_metrics_example():
    """Example of using custom metrics."""
    
    # Create custom counter
    custom_counter = metrics.create_counter(
        name="custom_operations_total",
        description="Total number of custom operations",
        unit="1"
    )
    
    # Increment counter
    custom_counter.add(1, {"operation_type": "example"})
    
    # Create custom histogram
    custom_histogram = metrics.create_histogram(
        name="custom_operation_duration_seconds",
        description="Duration of custom operations",
        unit="s"
    )
    
    # Record value
    import time
    start = time.time()
    await asyncio.sleep(0.05)
    custom_histogram.record(time.time() - start, {"operation_type": "example"})
    
    return {"status": "custom metrics recorded"}


# ============================================================================
# Run the application
# ============================================================================

if __name__ == "__main__":
    import uvicorn
    
    uvicorn.run(
        "INTEGRATION_EXAMPLE:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )

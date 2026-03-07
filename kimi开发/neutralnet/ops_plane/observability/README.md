# NeutralNet Observability Module

Phase 2: Observability Foundation - Week 3-5

## Overview

This module provides comprehensive observability capabilities for NeutralNet, implementing FR-013 (Operations Dashboard & Alerts) and NFR-001 to NFR-007 (Reliability Requirements).

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          NeutralNet Application                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐         │
│  │   Telemetry │  │   Metrics   │  │   Logging   │  │   Tracing   │         │
│  │   Module    │  │   Module    │  │   Module    │  │   Module    │         │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘         │
│         └─────────────────┴─────────────────┴─────────────────┘              │
│                                    │                                         │
│                         ┌──────────┴──────────┐                              │
│                         │  OTel Collector     │                              │
│                         └──────────┬──────────┘                              │
└────────────────────────────────────┼─────────────────────────────────────────┘
                                     │
         ┌───────────────────────────┼───────────────────────────┐
         │                           │                           │
┌────────┴────────┐      ┌───────────┴────────┐     ┌───────────┴────────┐
│   Prometheus    │      │       Loki         │     │       Tempo        │
│   (Metrics)     │      │      (Logs)        │     │    (Traces)        │
└────────┬────────┘      └────────────────────┘     └────────────────────┘
         │
┌────────┴────────┐
│     Grafana     │
│ (Visualization) │
└─────────────────┘
```

## Components

### 1. OpenTelemetry Integration (`telemetry.py`)

- **Auto-instrumentation**: FastAPI, Redis, MongoDB, aiohttp
- **Custom spans**: `@traced` decorator, `span_context` manager
- **Baggage propagation**: Cross-service context propagation
- **Trace context**: W3C Trace Context + B3 format support

```python
from ops-plane.observability import setup_telemetry, traced, set_baggage

# Initialize telemetry
setup_telemetry(service_name="neutralnet-api")

# Use decorator for automatic tracing
@traced(span_name="process_payment")
async def process_payment(amount: float):
    set_baggage("transaction_id", "tx-123")
    # ...
```

### 2. Metrics Collection (`metrics.py`)

- **HTTP metrics**: Request count, duration, size, error rate
- **Business metrics**: Sessions, ledger transactions, registry
- **Circuit breaker metrics**: State, failures, successes
- **Custom metrics**: Create counters, histograms on demand

```python
from ops-plane.observability import (
    get_metrics_collector,
    record_http_request,
    record_ledger_transaction,
)

metrics = get_metrics_collector()

# Record HTTP request
record_http_request(
    method="POST",
    route="/api/payments",
    status_code=200,
    duration=0.150
)

# Record ledger transaction
record_ledger_transaction(
    transaction_type="transfer",
    duration=0.100,
    success=True
)
```

### 3. Structured Logging (`logging.py`)

- **JSON format**: Structured output for log aggregation
- **Context injection**: Request ID, user ID, trace ID
- **Log levels**: DEBUG, INFO, WARNING, ERROR, CRITICAL
- **Audit logging**: Specialized logger for compliance

```python
from ops-plane.observability import setup_logging, get_logger, set_request_context

setup_logging()
logger = get_logger("my_module")

# Set request context
set_request_context(request_id="req-123", user_id="user-456")

# Log with structured output
logger.info("Payment processed", amount=100.0, currency="USD")
```

### 4. Distributed Tracing (`tracing.py`)

- **HTTP tracing**: Request/response span creation
- **Database tracing**: Query performance tracking
- **External call tracing**: Service dependency mapping
- **Business operation tracing**: Ledger, registry operations

```python
from ops-plane.observability import get_tracing_manager

tracing = get_tracing_manager()

# Trace database query
with tracing.trace_db_query(
    system="postgresql",
    statement="SELECT * FROM users",
    operation="SELECT",
    table="users"
):
    result = await db.execute(query)
```

### 5. Health Checks (`health.py`)

- **Liveness probe**: `/health/live` - Is the service running?
- **Readiness probe**: `/health/ready` - Is the service ready?
- **Startup probe**: `/health/startup` - Has startup completed?
- **Custom checks**: Register application-specific health checks

```python
from ops-plane.observability import (
    create_health_router,
    register_health_check,
    HealthCheckResult,
    HealthStatus,
)

# Add health endpoints to FastAPI app
app.include_router(create_health_router())

# Register custom health check
async def check_database():
    return HealthCheckResult(
        name="database",
        status=HealthStatus.HEALTHY
    )

register_health_check("database", check_database)
```

### 6. Middleware (`middleware.py`)

- **Request logging**: Automatic request/response logging
- **Metrics collection**: HTTP metrics auto-collection
- **Trace propagation**: Context propagation across requests
- **Error tracking**: Automatic error capture and reporting

```python
from fastapi import FastAPI
from ops-plane.observability import setup_observability_middleware

app = FastAPI()

# Setup all observability middleware
setup_observability_middleware(app)
```

## Grafana Dashboards

### 1. System Overview (`neutralnet-overview.json`)

- Service status, CPU/Memory/Disk usage
- HTTP request rate, error rate, latency
- Error tracking by type and component

### 2. Sessions (`neutralnet-sessions.json`)

- Active sessions count
- Session creation/closure rate
- Session duration analysis
- Close reason distribution

### 3. Ledger (`neutralnet-ledger.json`)

- Transaction rate and failure rate
- Transaction latency by type
- Ledger consistency status
- WAL lag and replication lag

### 4. Circuit Breaker (`neutralnet-circuit.json`)

- Circuit breaker states
- Success/failure rates
- Circuit health metrics
- Active alerts

## Deployment

### Quick Start

```bash
cd ops-plane/observability

# Start observability stack
docker-compose -f docker-compose.observability.yml up -d

# Verify services
docker-compose -f docker-compose.observability.yml ps
```

### Access Points

| Service | URL | Description |
|---------|-----|-------------|
| Grafana | http://localhost:3000 | Visualization dashboards |
| Prometheus | http://localhost:9090 | Metrics collection |
| Alertmanager | http://localhost:9093 | Alert routing |
| Tempo | http://localhost:3200 | Distributed tracing |
| Loki | http://localhost:3100 | Log aggregation |

### Configuration

Create `.env` file:

```bash
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=secure-password
SLACK_WEBHOOK_URL=https://hooks.slack.com/...
PAGERDUTY_SERVICE_KEY=your-key
```

## Alert Rules

### P0 - Critical (Immediate Response)

- `InstanceDown`: Service instance is not responding
- `HighErrorRate`: Error rate above 5%
- `LedgerInconsistencyDetected`: Ledger has become inconsistent
- `ServiceUnavailable`: Main service is down

### P1 - High (Urgent Response)

- `HighLatency`: P95 latency above 500ms
- `CircuitBreakerOpen`: Circuit breaker has opened
- `HighLedgerTransactionFailureRate`: Failure rate above 1%
- `PostgreSQLDown`: Database is not responding

### P2 - Medium (Standard Response)

- `HighMemoryUsage`: Memory usage above 80%
- `HighRegistryLookupLatency`: Lookup latency above 100ms
- `AbnormalSessionDuration`: Session duration abnormally long

## Integration Example

See `INTEGRATION_EXAMPLE.py` for a complete working example.

```python
from fastapi import FastAPI
from ops-plane.observability import (
    setup_telemetry,
    setup_observability_middleware,
    create_health_router,
)

app = FastAPI()

# Initialize telemetry
setup_telemetry(service_name="neutralnet-api")

# Setup middleware
setup_observability_middleware(app)

# Add health endpoints
app.include_router(create_health_router())
```

## Metrics Reference

### HTTP Metrics

| Metric | Type | Description |
|--------|------|-------------|
| `http_requests_total` | Counter | Total HTTP requests |
| `http_request_duration_seconds` | Histogram | Request duration |
| `http_request_size_bytes` | Histogram | Request size |
| `http_response_size_bytes` | Histogram | Response size |
| `errors_total` | Counter | Total errors |

### Session Metrics

| Metric | Type | Description |
|--------|------|-------------|
| `sessions_active` | Gauge | Active sessions |
| `sessions_created_total` | Counter | Sessions created |
| `sessions_closed_total` | Counter | Sessions closed |
| `session_duration_seconds` | Histogram | Session duration |

### Ledger Metrics

| Metric | Type | Description |
|--------|------|-------------|
| `ledger_transactions_total` | Counter | Total transactions |
| `ledger_transaction_duration_seconds` | Histogram | Transaction duration |
| `ledger_entries_total` | Counter | Total ledger entries |

### Circuit Breaker Metrics

| Metric | Type | Description |
|--------|------|-------------|
| `circuit_breaker_state` | Gauge | Circuit state (0=closed, 1=open, 2=half-open) |
| `circuit_breaker_failures_total` | Counter | Total failures |
| `circuit_breaker_successes_total` | Counter | Total successes |

## Requirements

### Python Dependencies

```
opentelemetry-api>=1.20.0
opentelemetry-sdk>=1.20.0
opentelemetry-instrumentation-fastapi>=0.41b0
opentelemetry-exporter-otlp>=1.20.0
structlog>=23.0.0
python-json-logger>=2.0.7
psutil>=5.9.0
```

### Infrastructure

- Docker Engine 20.10+
- Docker Compose 2.0+
- 4GB+ RAM
- 20GB+ disk space

## File Structure

```
ops-plane/observability/
├── __init__.py                      # Module exports
├── telemetry.py                     # OpenTelemetry integration
├── metrics.py                       # Metrics collection
├── logging.py                       # Structured logging
├── tracing.py                       # Distributed tracing
├── health.py                        # Health checks
├── middleware.py                    # FastAPI middleware
├── INTEGRATION_EXAMPLE.py           # Usage example
├── README.md                        # This file
├── DEPLOYMENT.md                    # Deployment guide
├── docker-compose.observability.yml # Infrastructure stack
├── config/                          # Configuration files
│   ├── prometheus.yml
│   ├── prometheus-rules.yml
│   ├── grafana-datasources.yml
│   ├── grafana-dashboards.yml
│   ├── loki-config.yml
│   ├── promtail-config.yml
│   ├── tempo-config.yml
│   ├── otel-collector-config.yml
│   └── alertmanager.yml
└── grafana-dashboards/              # Dashboard definitions
    ├── neutralnet-overview.json
    ├── neutralnet-sessions.json
    ├── neutralnet-ledger.json
    └── neutralnet-circuit.json
```

## Compliance

### NFR-001: Availability > 99%
- Monitored via `up` metric and success rate tracking

### NFR-002: P95 Latency < 200ms (same zone)
- Monitored via `http_request_duration_seconds` histogram

### NFR-003: Ledger Consistency 100%
- Monitored via `ledger_consistency_status` metric

### NFR-004: RTO <= 15 minutes
- Health checks enable quick failure detection

### NFR-005: Key Path Tracing > 95%
- OpenTelemetry auto-instrumentation coverage

### NFR-006: Multi-environment Support
- Environment labels on all metrics/traces/logs

### NFR-007: No Single Point of Failure
- Distributed tracing across all components

## Support

- Documentation: https://wiki.neutralnet.io/observability
- Slack: #sre-support
- Email: sre@neutralnet.io

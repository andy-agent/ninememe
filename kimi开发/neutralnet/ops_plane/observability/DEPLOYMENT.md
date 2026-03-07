# NeutralNet Observability - Deployment Guide

This document provides deployment instructions for the NeutralNet observability stack.

## Overview

The observability stack includes:
- **Prometheus**: Metrics collection and storage
- **Grafana**: Visualization dashboards
- **Loki**: Log aggregation
- **Tempo**: Distributed tracing
- **OpenTelemetry Collector**: Telemetry data collection
- **Alertmanager**: Alert routing and management

## Prerequisites

- Docker Engine 20.10+
- Docker Compose 2.0+
- 4GB+ RAM available
- 20GB+ disk space

## Quick Start

```bash
# Navigate to observability directory
cd ops-plane/observability

# Start the observability stack
docker-compose -f docker-compose.observability.yml up -d

# Verify services are running
docker-compose -f docker-compose.observability.yml ps
```

## Access Points

| Service | URL | Default Credentials |
|---------|-----|---------------------|
| Grafana | http://localhost:3000 | admin/admin |
| Prometheus | http://localhost:9090 | - |
| Alertmanager | http://localhost:9093 | - |
| Tempo | http://localhost:3200 | - |
| Loki | http://localhost:3100 | - |
| OTel Collector | http://localhost:55679 | zpages |

## Configuration

### Environment Variables

Create a `.env` file in the observability directory:

```bash
# Grafana
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=your-secure-password
GRAFANA_ROOT_URL=http://localhost:3000

# Alertmanager
SLACK_WEBHOOK_URL=https://hooks.slack.com/services/YOUR/WEBHOOK/URL
PAGERDUTY_SERVICE_KEY=your-pagerduty-key
ALERTMANAGER_EXTERNAL_URL=http://localhost:9093
```

### Grafana Dashboards

Dashboards are automatically provisioned from `grafana-dashboards/`:
- `neutralnet-overview.json`: System overview
- `neutralnet-sessions.json`: Session monitoring
- `neutralnet-ledger.json`: Ledger monitoring
- `neutralnet-circuit.json`: Circuit breaker monitoring

### Prometheus Rules

Alert rules are defined in `config/prometheus-rules.yml`:
- P0 Critical: Instance down, high error rate, ledger inconsistency
- P1 High: High latency, circuit breaker open, database issues
- P2 Medium: Resource warnings, degradation alerts

## Integration with NeutralNet Application

### 1. Install Dependencies

Add to `requirements.txt`:

```
opentelemetry-api>=1.20.0
opentelemetry-sdk>=1.20.0
opentelemetry-instrumentation-fastapi>=0.41b0
opentelemetry-instrumentation-redis>=0.41b0
opentelemetry-instrumentation-pymongo>=0.41b0
opentelemetry-exporter-otlp>=1.20.0
opentelemetry-exporter-prometheus>=0.41b0
structlog>=23.0.0
python-json-logger>=2.0.7
```

### 2. Initialize Observability in Application

```python
from fastapi import FastAPI
from ops-plane.observability import (
    setup_telemetry,
    setup_observability_middleware,
    get_logger,
    create_health_router,
)

# Create FastAPI app
app = FastAPI()

# Initialize telemetry
setup_telemetry(
    service_name="neutralnet-api",
    service_version="1.0.0",
    environment="production"
)

# Setup middleware
setup_observability_middleware(app)

# Add health endpoints
app.include_router(create_health_router())

# Get logger
logger = get_logger("main")

@app.on_event("startup")
async def startup():
    logger.info("Application starting up")

@app.on_event("shutdown")
async def shutdown():
    from ops-plane.observability import shutdown_telemetry
    shutdown_telemetry()
```

### 3. Environment Variables for Application

```bash
# OpenTelemetry
OTEL_SERVICE_NAME=neutralnet-api
OTEL_SERVICE_VERSION=1.0.0
OTEL_ENVIRONMENT=production
OTEL_EXPORTER_OTLP_ENDPOINT=http://otel-collector:4317
OTEL_TRACES_ENABLED=true
OTEL_METRICS_ENABLED=true
OTEL_TRACES_SAMPLER_ARG=1.0

# Logging
LOG_LEVEL=INFO
LOG_FORMAT=json
LOG_INCLUDE_TRACE=true

# Health checks
HEALTH_DETAILED_RESPONSE=true
```

## Verification

### 1. Check Service Health

```bash
# Prometheus
curl http://localhost:9090/-/healthy

# Grafana
curl http://localhost:3000/api/health

# Alertmanager
curl http://localhost:9093/-/healthy

# Tempo
curl http://localhost:3200/ready

# Loki
curl http://localhost:3100/ready
```

### 2. Verify Metrics Collection

```bash
# Check if application metrics are being scraped
curl http://localhost:9090/api/v1/targets

# Query a metric
curl 'http://localhost:9090/api/v1/query?query=up'
```

### 3. Test Log Collection

```bash
# Send a test log
curl -X POST http://localhost:3100/loki/api/v1/push \
  -H "Content-Type: application/json" \
  -d '{
    "streams": [{
      "stream": {"job": "test"},
      "values": [["'$(date +%s%N)'", "test log message"]]
    }]
  }'
```

### 4. Test Tracing

Send a request to your application and check Tempo:

```bash
# Query traces
curl 'http://localhost:3200/api/search?q={service.name="neutralnet-api"}'
```

## Troubleshooting

### Services Not Starting

```bash
# Check logs
docker-compose -f docker-compose.observability.yml logs -f

# Check specific service
docker-compose -f docker-compose.observability.yml logs -f prometheus
```

### No Metrics in Prometheus

1. Verify application is exposing metrics:
   ```bash
   curl http://your-app:8000/metrics
   ```

2. Check Prometheus targets:
   - Open http://localhost:9090/targets
   - Verify all targets are UP

### No Logs in Loki

1. Check Promtail configuration:
   ```bash
   docker-compose -f docker-compose.observability.yml logs promtail
   ```

2. Verify log file paths are accessible

### No Traces in Tempo

1. Verify OTel Collector is receiving spans:
   ```bash
   curl http://localhost:55679/debug/tracez
   ```

2. Check application is exporting traces:
   - Verify `OTEL_EXPORTER_OTLP_ENDPOINT` is set correctly
   - Check application logs for export errors

## Maintenance

### Backup

```bash
# Backup Prometheus data
docker run --rm -v neutralnet_prometheus-data:/data -v $(pwd):/backup alpine tar czf /backup/prometheus-backup.tar.gz -C /data .

# Backup Grafana dashboards
cp -r grafana-dashboards grafana-dashboards-backup
```

### Cleanup

```bash
# Stop all services
docker-compose -f docker-compose.observability.yml down

# Remove volumes (WARNING: deletes all data)
docker-compose -f docker-compose.observability.yml down -v
```

### Upgrade

```bash
# Pull latest images
docker-compose -f docker-compose.observability.yml pull

# Recreate containers
docker-compose -f docker-compose.observability.yml up -d
```

## Security Considerations

1. **Change default passwords** in production
2. **Enable HTTPS** for external access
3. **Restrict network access** to observability services
4. **Use secrets management** for sensitive configuration
5. **Regularly update** images to latest versions

## Performance Tuning

### Prometheus

- Adjust retention: `--storage.tsdb.retention.time=30d`
- Limit memory: `--storage.tsdb.max-block-duration=2h`

### Grafana

- Enable caching for dashboards
- Use read-only users for viewing

### Loki

- Adjust chunk size based on log volume
- Configure appropriate retention

### Tempo

- Tune block duration for query performance
- Configure appropriate retention

## Support

For issues and questions:
- Documentation: https://wiki.neutralnet.io/observability
- Slack: #sre-support
- Email: sre@neutralnet.io

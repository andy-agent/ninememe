#!/bin/bash
# NeutralNet Health Check Script
# 健康检查脚本

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Defaults
ENVIRONMENT=""
TIMEOUT=300
NAMESPACE="neutralnet"
VERBOSE=false

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Health check for NeutralNet services.

OPTIONS:
    -e, --environment       Environment (dev|staging|prod) [required]
    -t, --timeout           Timeout in seconds (default: 300)
    -n, --namespace         Kubernetes namespace (default: neutralnet)
    -v, --verbose           Verbose output
    -h, --help              Show this help

EXAMPLES:
    $0 -e prod
    $0 -e prod -t 600 -v
EOF
}

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_verbose() { [[ "$VERBOSE" == true ]] && echo -e "${YELLOW}[DEBUG]${NC} $1" || true; }

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -e|--environment) ENVIRONMENT="$2"; shift 2 ;;
            -t|--timeout) TIMEOUT="$2"; shift 2 ;;
            -n|--namespace) NAMESPACE="$2"; shift 2 ;;
            -v|--verbose) VERBOSE=true; shift ;;
            -h|--help) usage; exit 0 ;;
            *) log_error "Unknown option: $1"; usage; exit 1 ;;
        esac
    done
}

validate_args() {
    if [[ -z "$ENVIRONMENT" ]]; then
        log_error "Environment is required"
        exit 1
    fi
}

check_kubernetes() {
    log_info "Checking Kubernetes cluster connectivity..."
    
    if ! kubectl cluster-info &>/dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        return 1
    fi
    
    log_info "Kubernetes cluster is accessible"
    return 0
}

check_pods() {
    log_info "Checking pod status..."
    
    local failed_pods=0
    local pods
    pods=$(kubectl get pods -n "$NAMESPACE" -o jsonpath='{.items[*].metadata.name}')
    
    for pod in $pods; do
        local status
        status=$(kubectl get pod "$pod" -n "$NAMESPACE" -o jsonpath='{.status.phase}')
        
        log_verbose "Pod $pod: $status"
        
        if [[ "$status" != "Running" && "$status" != "Succeeded" ]]; then
            log_error "Pod $pod is not running (status: $status)"
            failed_pods=$((failed_pods + 1))
        fi
        
        # Check container readiness
        local ready
        ready=$(kubectl get pod "$pod" -n "$NAMESPACE" -o jsonpath='{.status.containerStatuses[0].ready}')
        if [[ "$ready" != "true" ]]; then
            log_warn "Pod $pod container is not ready"
        fi
    done
    
    if [[ $failed_pods -gt 0 ]]; then
        log_error "$failed_pods pods are not healthy"
        return 1
    fi
    
    log_info "All pods are healthy"
    return 0
}

check_service_health() {
    local service=$1
    local endpoint=$2
    local port=${3:-8080}
    
    log_verbose "Checking health for $service at $endpoint:$port"
    
    local response
    local http_code
    
    response=$(kubectl exec deploy/gateway -n "$NAMESPACE" -- \
        curl -sf -o /dev/null -w "%{http_code}" \
        "http://${endpoint}:${port}/health" 2>/dev/null || echo "000")
    
    if [[ "$response" == "200" ]]; then
        log_verbose "Health check passed for $service"
        return 0
    else
        log_error "Health check failed for $service (HTTP $response)"
        return 1
    fi
}

check_services() {
    log_info "Checking service health endpoints..."
    
    local services=("gateway" "registry" "ledger")
    local failed=0
    
    for service in "${services[@]}"; do
        local cluster_ip
        cluster_ip=$(kubectl get svc "$service" -n "$NAMESPACE" -o jsonpath='{.spec.clusterIP}' 2>/dev/null || echo "")
        
        if [[ -z "$cluster_ip" ]]; then
            log_warn "Service $service not found"
            continue
        fi
        
        if ! check_service_health "$service" "$cluster_ip"; then
            failed=$((failed + 1))
        fi
    done
    
    if [[ $failed -gt 0 ]]; then
        log_error "$failed services failed health check"
        return 1
    fi
    
    log_info "All services are healthy"
    return 0
}

check_database() {
    log_info "Checking database connectivity..."
    
    # Check PostgreSQL
    if kubectl exec deploy/postgres-primary -n "$NAMESPACE" -- \
        pg_isready -U neutralnet &>/dev/null; then
        log_info "PostgreSQL is healthy"
    else
        log_error "PostgreSQL health check failed"
        return 1
    fi
    
    # Check Redis
    if kubectl exec deploy/redis-master -n "$NAMESPACE" -- \
        redis-cli ping | grep -q "PONG"; then
        log_info "Redis is healthy"
    else
        log_error "Redis health check failed"
        return 1
    fi
    
    return 0
}

check_metrics() {
    log_info "Checking metrics..."
    
    # Check success rate
    local success_rate
    success_rate=$(kubectl exec deploy/prometheus -n "$NAMESPACE" -- \
        wget -qO- 'http://localhost:9090/api/v1/query?query=sum(rate(http_requests_total{status=~"2.."}[5m]))/sum(rate(http_requests_total[5m]))' 2>/dev/null | \
        jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    if [[ "${success_rate%.*}" -lt 99 ]]; then
        log_warn "Success rate is below 99%: $success_rate"
    else
        log_info "Success rate is healthy: $success_rate"
    fi
    
    # Check latency
    local p95_latency
    p95_latency=$(kubectl exec deploy/prometheus -n "$NAMESPACE" -- \
        wget -qO- 'http://localhost:9090/api/v1/query?query=histogram_quantile(0.95,sum(rate(http_request_duration_seconds_bucket[5m]))by(le))' 2>/dev/null | \
        jq -r '.data.result[0].value[1]' 2>/dev/null || echo "999")
    
    if [[ "${p95_latency%.*}" -gt 200 ]]; then
        log_warn "P95 latency is above 200ms: ${p95_latency}ms"
    else
        log_info "P95 latency is healthy: ${p95_latency}ms"
    fi
}

wait_for_healthy() {
    local start_time=$(date +%s)
    local end_time=$((start_time + TIMEOUT))
    
    log_info "Waiting for services to become healthy (timeout: ${TIMEOUT}s)..."
    
    while [[ $(date +%s) -lt $end_time ]]; do
        local all_healthy=true
        
        if ! check_pods &>/dev/null; then
            all_healthy=false
        fi
        
        if ! check_services &>/dev/null; then
            all_healthy=false
        fi
        
        if [[ "$all_healthy" == true ]]; then
            log_info "All services are healthy!"
            return 0
        fi
        
        log_verbose "Services not yet healthy, retrying..."
        sleep 10
    done
    
    log_error "Timeout waiting for services to become healthy"
    return 1
}

main() {
    log_info "Starting NeutralNet health check"
    log_info "Environment: $ENVIRONMENT"
    
    parse_args "$@"
    validate_args
    
    # Setup kubectl
    aws eks update-kubeconfig --name "neutralnet-${ENVIRONMENT}" --region us-east-1 &>/dev/null || true
    
    # Run checks
    check_kubernetes
    
    if [[ $TIMEOUT -gt 0 ]]; then
        wait_for_healthy
    else
        check_pods
        check_services
        check_database
        check_metrics
    fi
    
    log_info "Health check completed successfully!"
}

main "$@"

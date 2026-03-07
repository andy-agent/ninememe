#!/bin/bash
# NeutralNet Local Environment Setup
# 本地环境搭建脚本

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() { echo -e "${BLUE}[STEP]${NC} $1"; }

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Setup NeutralNet local development environment.

OPTIONS:
    -f, --full              Full setup with all services
    -s, --skip-build        Skip Docker image build
    -d, --delete-data       Delete existing data volumes
    -h, --help              Show this help

EXAMPLES:
    $0                      Quick setup
    $0 -f                   Full setup
    $0 -d                   Reset with fresh data
EOF
}

FULL_SETUP=false
SKIP_BUILD=false
DELETE_DATA=false

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--full) FULL_SETUP=true; shift ;;
            -s|--skip-build) SKIP_BUILD=true; shift ;;
            -d|--delete-data) DELETE_DATA=true; shift ;;
            -h|--help) usage; exit 0 ;;
            *) log_error "Unknown option: $1"; usage; exit 1 ;;
        esac
    done
}

check_prerequisites() {
    log_step "Checking prerequisites..."
    
    local missing=()
    
    if ! command -v docker &>/dev/null; then
        missing+=("docker")
    fi
    
    if ! command -v docker-compose &>/dev/null; then
        missing+=("docker-compose")
    fi
    
    if ! command -v go &>/dev/null; then
        missing+=("go")
    fi
    
    if ! command -v kubectl &>/dev/null; then
        log_warn "kubectl not found (optional for local development)"
    fi
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_error "Missing prerequisites: ${missing[*]}"
        log_info "Please install the missing tools and try again"
        exit 1
    fi
    
    # Check Docker is running
    if ! docker info &>/dev/null; then
        log_error "Docker is not running"
        exit 1
    fi
    
    log_info "All prerequisites satisfied"
}

setup_directories() {
    log_step "Setting up directories..."
    
    mkdir -p "${PROJECT_ROOT}/data/postgres"
    mkdir -p "${PROJECT_ROOT}/data/redis"
    mkdir -p "${PROJECT_ROOT}/data/prometheus"
    mkdir -p "${PROJECT_ROOT}/data/grafana"
    mkdir -p "${PROJECT_ROOT}/data/loki"
    mkdir -p "${PROJECT_ROOT}/data/tempo"
    mkdir -p "${PROJECT_ROOT}/data/ledger/wal"
    mkdir -p "${PROJECT_ROOT}/data/ledger/snapshots"
    
    log_info "Directories created"
}

cleanup_existing() {
    if [[ "$DELETE_DATA" == true ]]; then
        log_step "Cleaning up existing data..."
        
        docker-compose down -v 2>/dev/null || true
        
        rm -rf "${PROJECT_ROOT}/data"
        
        log_info "Existing data cleaned up"
    fi
}

build_images() {
    if [[ "$SKIP_BUILD" == true ]]; then
        log_info "Skipping image build"
        return 0
    fi
    
    log_step "Building Docker images..."
    
    cd "$PROJECT_ROOT"
    
    # Build base image first
    docker build -t neutralnet/base:latest -f docker/Dockerfile.base .
    
    # Build service images
    local services=("registry" "gateway" "ledger" "sha-runtime" "relay")
    
    for service in "${services[@]}"; do
        log_info "Building $service image..."
        docker build -t "neutralnet/${service}:latest" -f "docker/Dockerfile.${service}" .
    done
    
    log_info "All images built successfully"
}

start_infrastructure() {
    log_step "Starting infrastructure services..."
    
    cd "$PROJECT_ROOT"
    
    # Start infrastructure services first
    docker-compose up -d postgres redis
    
    # Wait for services to be ready
    log_info "Waiting for PostgreSQL..."
    until docker-compose exec -T postgres pg_isready -U neutralnet &>/dev/null; do
        sleep 2
    done
    
    log_info "Waiting for Redis..."
    until docker-compose exec -T redis redis-cli ping | grep -q "PONG"; do
        sleep 2
    done
    
    log_info "Infrastructure services are ready"
}

start_monitoring() {
    log_step "Starting monitoring stack..."
    
    cd "$PROJECT_ROOT"
    
    docker-compose up -d prometheus grafana loki tempo jaeger
    
    log_info "Monitoring stack started"
    log_info "  - Prometheus: http://localhost:9090"
    log_info "  - Grafana: http://localhost:3000 (admin/admin)"
    log_info "  - Jaeger: http://localhost:16686"
}

start_services() {
    log_step "Starting NeutralNet services..."
    
    cd "$PROJECT_ROOT"
    
    if [[ "$FULL_SETUP" == true ]]; then
        docker-compose up -d
    else
        # Start core services only
        docker-compose up -d registry gateway ledger
    fi
    
    # Wait for services to be healthy
    log_info "Waiting for services to be healthy..."
    sleep 10
    
    local services=("registry" "gateway" "ledger")
    for service in "${services[@]}"; do
        local port
        case $service in
            registry) port=8081 ;;
            gateway) port=8080 ;;
            ledger) port=8082 ;;
        esac
        
        local retries=0
        while [[ $retries -lt 30 ]]; do
            if curl -sf "http://localhost:${port}/health" &>/dev/null; then
                log_info "$service is healthy"
                break
            fi
            retries=$((retries + 1))
            sleep 2
        done
        
        if [[ $retries -eq 30 ]]; then
            log_warn "$service health check timeout"
        fi
    done
}

print_summary() {
    echo ""
    echo "=============================================="
    log_info "NeutralNet Local Environment Setup Complete!"
    echo "=============================================="
    echo ""
    echo "Service Endpoints:"
    echo "  - API Gateway:    http://localhost:8080"
    echo "  - Registry:       http://localhost:8081"
    echo "  - Ledger:         http://localhost:8082"
    echo "  - SHA Runtime:    http://localhost:8083"
    echo "  - Relay:          http://localhost:8084"
    echo ""
    echo "Monitoring:"
    echo "  - Prometheus:     http://localhost:9090"
    echo "  - Grafana:        http://localhost:3000"
    echo "  - Jaeger UI:      http://localhost:16686"
    echo ""
    echo "Databases:"
    echo "  - PostgreSQL:     localhost:5432"
    echo "  - Redis:          localhost:6379"
    echo ""
    echo "Useful Commands:"
    echo "  - View logs:      docker-compose logs -f [service]"
    echo "  - Stop all:       docker-compose down"
    echo "  - Restart:        docker-compose restart [service]"
    echo ""
    echo "=============================================="
}

main() {
    echo "=============================================="
    echo "  NeutralNet Local Environment Setup"
    echo "=============================================="
    echo ""
    
    parse_args "$@"
    check_prerequisites
    cleanup_existing
    setup_directories
    build_images
    start_infrastructure
    start_monitoring
    start_services
    print_summary
}

main "$@"

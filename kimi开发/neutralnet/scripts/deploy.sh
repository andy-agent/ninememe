#!/bin/bash
# NeutralNet Deployment Script
# 部署脚本

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT=""
VERSION="latest"
CANARY_PERCENTAGE=0
NAMESPACE="neutralnet"
DRY_RUN=false
SKIP_HEALTH_CHECK=false

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Deploy NeutralNet services to specified environment.

OPTIONS:
    -e, --environment       Environment (dev|staging|prod) [required]
    -v, --version           Version to deploy (default: latest)
    -c, --canary-percentage Canary percentage 0-100 (default: 0)
    -n, --namespace         Kubernetes namespace (default: neutralnet)
    -d, --dry-run           Perform dry run without actual deployment
    -s, --skip-health-check Skip health check after deployment
    -h, --help              Show this help message

EXAMPLES:
    $0 -e dev -v v1.0.0
    $0 -e prod -v v1.0.0 -c 10
    $0 -e staging -v abc123 --dry-run
EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -e|--environment)
                ENVIRONMENT="$2"
                shift 2
                ;;
            -v|--version)
                VERSION="$2"
                shift 2
                ;;
            -c|--canary-percentage)
                CANARY_PERCENTAGE="$2"
                shift 2
                ;;
            -n|--namespace)
                NAMESPACE="$2"
                shift 2
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -s|--skip-health-check)
                SKIP_HEALTH_CHECK=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
}

validate_args() {
    if [[ -z "$ENVIRONMENT" ]]; then
        log_error "Environment is required"
        usage
        exit 1
    fi

    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        log_error "Invalid environment: $ENVIRONMENT"
        exit 1
    fi

    if [[ "$CANARY_PERCENTAGE" -lt 0 || "$CANARY_PERCENTAGE" -gt 100 ]]; then
        log_error "Canary percentage must be between 0 and 100"
        exit 1
    fi
}

setup_kubectl() {
    local cluster_name="neutralnet-${ENVIRONMENT}"
    
    log_info "Setting up kubectl for cluster: $cluster_name"
    
    if ! aws eks update-kubeconfig --name "$cluster_name" --region us-east-1 &>/dev/null; then
        log_error "Failed to update kubeconfig for cluster: $cluster_name"
        exit 1
    fi
    
    # Verify connection
    if ! kubectl cluster-info &>/dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    
    log_info "Successfully connected to cluster"
}

deploy_service() {
    local service=$1
    local image="ghcr.io/neutralnet/${service}:${VERSION}"
    
    log_info "Deploying service: $service (version: $VERSION)"
    
    # Create or update deployment
    local deployment_file="deployments/k8s/${service}.yaml"
    
    if [[ ! -f "$deployment_file" ]]; then
        log_warn "Deployment file not found: $deployment_file, using template"
        deployment_file="deployments/k8s/template.yaml"
    fi
    
    # Apply canary configuration if needed
    if [[ "$CANARY_PERCENTAGE" -gt 0 && "$CANARY_PERCENTAGE" -lt 100 ]]; then
        log_info "Deploying with canary: ${CANARY_PERCENTAGE}%"
        deployment_file=$(apply_canary_config "$deployment_file" "$service" "$CANARY_PERCENTAGE")
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_info "DRY RUN: kubectl apply -f $deployment_file"
        kubectl apply -f "$deployment_file" --dry-run=client -n "$NAMESPACE"
    else
        # Update image tag
        kubectl set image deployment/"$service" \
            "$service=$image" \
            -n "$NAMESPACE" \
            --record
        
        # Apply any configuration changes
        kubectl apply -f "$deployment_file" -n "$NAMESPACE"
        
        # Wait for rollout
        log_info "Waiting for rollout to complete..."
        if ! kubectl rollout status deployment/"$service" -n "$NAMESPACE" --timeout=300s; then
            log_error "Rollout failed for service: $service"
            return 1
        fi
    fi
    
    log_info "Service $service deployed successfully"
}

apply_canary_config() {
    local file=$1
    local service=$2
    local percentage=$3
    
    # Create temporary file with canary configuration
    local temp_file=$(mktemp)
    
    # Calculate replica counts
    local total_replicas=3
    local canary_replicas=$((total_replicas * percentage / 100))
    [[ $canary_replicas -lt 1 ]] && canary_replicas=1
    local stable_replicas=$((total_replicas - canary_replicas))
    
    cat > "$temp_file" << EOF
apiVersion: flagger.app/v1beta1
kind: Canary
metadata:
  name: ${service}
  namespace: ${NAMESPACE}
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: ${service}
  service:
    port: 8080
  analysis:
    interval: 30s
    threshold: 5
    maxWeight: ${percentage}
    stepWeight: 10
    metrics:
    - name: request-success-rate
      thresholdRange:
        min: 99
      interval: 1m
    - name: request-duration
      thresholdRange:
        max: 500
      interval: 1m
EOF
    
    echo "$temp_file"
}

run_database_migrations() {
    log_info "Running database migrations..."
    
    local db_host
    db_host=$(kubectl get secret db-credentials -n "$NAMESPACE" -o jsonpath='{.data.host}' | base64 -d)
    
    if [[ "$DRY_RUN" == true ]]; then
        log_info "DRY RUN: Would run migrations against $db_host"
        return 0
    fi
    
    # Run migrations using job
    kubectl apply -f deployments/k8s/migration-job.yaml -n "$NAMESPACE"
    
    # Wait for job completion
    log_info "Waiting for migrations to complete..."
    kubectl wait --for=condition=complete job/db-migration -n "$NAMESPACE" --timeout=300s
    
    log_info "Migrations completed successfully"
}

verify_deployment() {
    if [[ "$SKIP_HEALTH_CHECK" == true ]]; then
        log_warn "Skipping health check"
        return 0
    fi
    
    log_info "Running health checks..."
    
    local services=("gateway" "registry" "ledger")
    
    for service in "${services[@]}"; do
        local endpoint
        endpoint=$(kubectl get svc "$service" -n "$NAMESPACE" -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
        
        if [[ -z "$endpoint" ]]; then
            endpoint=$(kubectl get svc "$service" -n "$NAMESPACE" -o jsonpath='{.spec.clusterIP}')
        fi
        
        log_info "Checking health for $service at $endpoint"
        
        local retries=0
        local max_retries=30
        
        while [[ $retries -lt $max_retries ]]; do
            if kubectl exec deploy/gateway -n "$NAMESPACE" -- curl -sf "http://${endpoint}:8080/health" &>/dev/null; then
                log_info "Health check passed for $service"
                break
            fi
            
            retries=$((retries + 1))
            log_warn "Health check failed for $service, retrying ($retries/$max_retries)..."
            sleep 10
        done
        
        if [[ $retries -eq $max_retries ]]; then
            log_error "Health check failed for $service after $max_retries retries"
            return 1
        fi
    done
    
    log_info "All health checks passed"
}

record_deployment() {
    local deployment_id=$(date +%s)
    
    log_info "Recording deployment: $deployment_id"
    
    # Create deployment record in ConfigMap for rollback
    kubectl create configmap "deployment-${deployment_id}" \
        --from-literal=version="$VERSION" \
        --from-literal=environment="$ENVIRONMENT" \
        --from-literal=timestamp="$(date -Iseconds)" \
        --from-literal=canary_percentage="$CANARY_PERCENTAGE" \
        -n "$NAMESPACE" \
        --dry-run=client -o yaml | kubectl apply -f -
    
    # Label as latest deployment
    kubectl label configmap "deployment-${deployment_id}" \
        neutralnet.io/latest-deployment=true \
        -n "$NAMESPACE" --overwrite
    
    # Remove latest label from previous deployments
    kubectl get configmap -n "$NAMESPACE" -l neutralnet.io/latest-deployment=true \
        --field-selector metadata.name!="deployment-${deployment_id}" \
        -o name | xargs -I {} kubectl label {} neutralnet.io/latest-deployment- -n "$NAMESPACE" 2>/dev/null || true
}

main() {
    log_info "Starting NeutralNet deployment"
    log_info "Environment: $ENVIRONMENT"
    log_info "Version: $VERSION"
    log_info "Canary: ${CANARY_PERCENTAGE}%"
    
    parse_args "$@"
    validate_args
    setup_kubectl
    
    # Run migrations first
    run_database_migrations
    
    # Deploy services
    local services=("registry" "gateway" "ledger" "sha-runtime")
    
    for service in "${services[@]}"; do
        deploy_service "$service"
    done
    
    # Verify deployment
    verify_deployment
    
    # Record deployment for rollback
    if [[ "$DRY_RUN" == false ]]; then
        record_deployment
    fi
    
    log_info "Deployment completed successfully!"
    
    if [[ "$CANARY_PERCENTAGE" -gt 0 && "$CANARY_PERCENTAGE" -lt 100 ]]; then
        log_warn "Canary deployment active at ${CANARY_PERCENTAGE}% - monitor metrics and promote when ready"
        log_info "To promote: ./scripts/deploy.sh -e $ENVIRONMENT -v $VERSION -c 100"
        log_info "To rollback: ./scripts/rollback.sh -e $ENVIRONMENT"
    fi
}

main "$@"

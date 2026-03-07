#!/bin/bash
# NeutralNet Rollback Script
# 回滚脚本

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Default values
ENVIRONMENT=""
SERVICE="all"
TO_VERSION=""
NAMESPACE="neutralnet"
DRY_RUN=false
IMMEDIATE=false

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Rollback NeutralNet services to previous version.

OPTIONS:
    -e, --environment       Environment (dev|staging|prod) [required]
    -s, --service           Service to rollback (default: all)
    -v, --version           Specific version to rollback to
    -n, --namespace         Kubernetes namespace (default: neutralnet)
    -d, --dry-run           Perform dry run
    -i, --immediate         Immediate rollback without confirmation
    -h, --help              Show this help

EXAMPLES:
    $0 -e prod
    $0 -e prod -s gateway
    $0 -e prod -v v1.0.0
EOF
}

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -e|--environment) ENVIRONMENT="$2"; shift 2 ;;
            -s|--service) SERVICE="$2"; shift 2 ;;
            -v|--version) TO_VERSION="$2"; shift 2 ;;
            -n|--namespace) NAMESPACE="$2"; shift 2 ;;
            -d|--dry-run) DRY_RUN=true; shift ;;
            -i|--immediate) IMMEDIATE=true; shift ;;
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

get_previous_version() {
    local service=$1
    
    # Get from deployment history
    local deployment
    deployment=$(kubectl get configmap -n "$NAMESPACE" -l neutralnet.io/latest-deployment=true -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
    
    if [[ -n "$deployment" ]]; then
        kubectl get configmap "$deployment" -n "$NAMESPACE" -o jsonpath='{.data.version}'
    else
        # Fallback to rollout history
        kubectl rollout history deployment/"$service" -n "$NAMESPACE" | tail -2 | head -1 | awk '{print $7}'
    fi
}

confirm_rollback() {
    if [[ "$IMMEDIATE" == true ]]; then
        return 0
    fi
    
    echo ""
    log_warn "ROLLBACK CONFIRMATION REQUIRED"
    echo "================================"
    echo "Environment: $ENVIRONMENT"
    echo "Service: $SERVICE"
    echo "Target Version: $TO_VERSION"
    echo ""
    read -p "Are you sure you want to proceed? (yes/no): " confirm
    
    if [[ "$confirm" != "yes" ]]; then
        log_info "Rollback cancelled"
        exit 0
    fi
}

rollback_service() {
    local service=$1
    local version=$2
    
    log_info "Rolling back $service to version: $version"
    
    if [[ "$DRY_RUN" == true ]]; then
        log_info "DRY RUN: kubectl rollout undo deployment/$service"
        return 0
    fi
    
    # If specific version provided, use it
    if [[ -n "$version" ]]; then
        kubectl set image deployment/"$service" \
            "$service=ghcr.io/neutralnet/${service}:${version}" \
            -n "$NAMESPACE" \
            --record
    else
        # Use kubectl rollback
        kubectl rollout undo deployment/"$service" -n "$NAMESPACE"
    fi
    
    # Wait for rollback to complete
    log_info "Waiting for rollback to complete..."
    if ! kubectl rollout status deployment/"$service" -n "$NAMESPACE" --timeout=300s; then
        log_error "Rollback failed for service: $service"
        return 1
    fi
    
    log_info "Rollback completed for $service"
}

notify_rollback() {
    local message="🔄 Rollback executed on $ENVIRONMENT"
    
    # Send to Slack if webhook configured
    if [[ -n "${SLACK_WEBHOOK_URL:-}" ]]; then
        curl -s -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\"$message\"}" \
            "$SLACK_WEBHOOK_URL" || true
    fi
    
    log_info "Rollback notification sent"
}

main() {
    log_info "Starting NeutralNet rollback"
    
    parse_args "$@"
    validate_args
    
    # Setup kubectl
    aws eks update-kubeconfig --name "neutralnet-${ENVIRONMENT}" --region us-east-1 &>/dev/null || true
    
    # Determine services to rollback
    local services=()
    if [[ "$SERVICE" == "all" ]]; then
        services=("gateway" "registry" "ledger" "sha-runtime")
    else
        services=("$SERVICE")
    fi
    
    # Get target version if not specified
    if [[ -z "$TO_VERSION" ]]; then
        log_info "No version specified, using previous deployment version"
        TO_VERSION=$(get_previous_version "${services[0]}")
    fi
    
    log_info "Target version: $TO_VERSION"
    
    # Confirm rollback
    confirm_rollback
    
    # Execute rollback
    for svc in "${services[@]}"; do
        rollback_service "$svc" "$TO_VERSION"
    done
    
    # Notify
    notify_rollback
    
    log_info "Rollback completed successfully!"
}

main "$@"

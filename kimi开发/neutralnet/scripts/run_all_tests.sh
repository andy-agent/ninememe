#!/bin/bash
# =============================================================================
# NeutralNet All Tests Runner
# =============================================================================
# Usage: ./scripts/run_all_tests.sh [options]
# Options:
#   -v, --verbose     Verbose output
#   -c, --coverage    Generate coverage report
#   -r, --regression  Run regression test suite only
#   -p, --performance Run performance tests
#   -h, --help        Show help
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default options
VERBOSE=""
COVERAGE=""
REGRESSION_ONLY=""
PERFORMANCE=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--verbose)
            VERBOSE="-v"
            shift
            ;;
        -c|--coverage)
            COVERAGE="--cov=neutralnet --cov-report=term-missing --cov-report=xml"
            shift
            ;;
        -r|--regression)
            REGRESSION_ONLY="true"
            shift
            ;;
        -p|--performance)
            PERFORMANCE="true"
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  -v, --verbose     Verbose output"
            echo "  -c, --coverage    Generate coverage report"
            echo "  -r, --regression  Run regression test suite only"
            echo "  -p, --performance Run performance tests"
            echo "  -h, --help        Show this help"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            exit 1
            ;;
    esac
done

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}  NeutralNet Complete Test Suite${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

# Create test results directory
mkdir -p test-results

# Track results
UNIT_RESULT=0
INTEGRATION_RESULT=0
CONTRACT_RESULT=0
E2E_RESULT=0

# =============================================================================
# Unit Tests
# =============================================================================
echo -e "${BLUE}----------------------------------------${NC}"
echo -e "${BLUE}  Running Unit Tests${NC}"
echo -e "${BLUE}----------------------------------------${NC}"
echo ""

if [ -n "$REGRESSION_ONLY" ]; then
    pytest tests/unit/ -m "regression" $VERBOSE $COVERAGE --tb=short 2>&1 | tee test-results/unit_tests.log || UNIT_RESULT=$?
else
    pytest tests/unit/ -m "unit" $VERBOSE $COVERAGE --tb=short 2>&1 | tee test-results/unit_tests.log || UNIT_RESULT=$?
fi

echo ""

# =============================================================================
# Integration Tests
# =============================================================================
echo -e "${BLUE}----------------------------------------${NC}"
echo -e "${BLUE}  Running Integration Tests${NC}"
echo -e "${BLUE}----------------------------------------${NC}"
echo ""

if [ -n "$REGRESSION_ONLY" ]; then
    pytest tests/integration/ -m "regression" $VERBOSE --tb=short 2>&1 | tee test-results/integration_tests.log || INTEGRATION_RESULT=$?
else
    pytest tests/integration/ -m "integration" $VERBOSE --tb=short 2>&1 | tee test-results/integration_tests.log || INTEGRATION_RESULT=$?
fi

echo ""

# =============================================================================
# Contract Tests
# =============================================================================
echo -e "${BLUE}----------------------------------------${NC}"
echo -e "${BLUE}  Running Contract Tests${NC}"
echo -e "${BLUE}----------------------------------------${NC}"
echo ""

pytest tests/contract/ -m "contract" $VERBOSE --tb=short 2>&1 | tee test-results/contract_tests.log || CONTRACT_RESULT=$?

echo ""

# =============================================================================
# E2E Tests (only in regression mode)
# =============================================================================
if [ -n "$REGRESSION_ONLY" ]; then
    echo -e "${BLUE}----------------------------------------${NC}"
    echo -e "${BLUE}  Running E2E Tests${NC}"
    echo -e "${BLUE}----------------------------------------${NC}"
    echo ""
    
    pytest tests/e2e/ -m "e2e or regression" $VERBOSE --tb=short 2>&1 | tee test-results/e2e_tests.log || E2E_RESULT=$?
    
    echo ""
fi

# =============================================================================
# Performance Tests (optional)
# =============================================================================
if [ -n "$PERFORMANCE" ]; then
    echo -e "${BLUE}----------------------------------------${NC}"
    echo -e "${BLUE}  Running Performance Tests${NC}"
    echo -e "${BLUE}----------------------------------------${NC}"
    echo ""
    
    pytest tests/performance/ -m "performance" $VERBOSE --tb=short 2>&1 | tee test-results/performance_tests.log || true
    
    echo ""
fi

# =============================================================================
# Summary
# =============================================================================
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}  Test Summary${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

if [ $UNIT_RESULT -eq 0 ]; then
    echo -e "${GREEN}  Unit Tests:        PASSED${NC}"
else
    echo -e "${RED}  Unit Tests:        FAILED${NC}"
fi

if [ $INTEGRATION_RESULT -eq 0 ]; then
    echo -e "${GREEN}  Integration Tests: PASSED${NC}"
else
    echo -e "${RED}  Integration Tests: FAILED${NC}"
fi

if [ $CONTRACT_RESULT -eq 0 ]; then
    echo -e "${GREEN}  Contract Tests:    PASSED${NC}"
else
    echo -e "${RED}  Contract Tests:    FAILED${NC}"
fi

if [ -n "$REGRESSION_ONLY" ]; then
    if [ $E2E_RESULT -eq 0 ]; then
        echo -e "${GREEN}  E2E Tests:         PASSED${NC}"
    else
        echo -e "${RED}  E2E Tests:         FAILED${NC}"
    fi
fi

echo ""

TOTAL_RESULT=$((UNIT_RESULT + INTEGRATION_RESULT + CONTRACT_RESULT + E2E_RESULT))

if [ $TOTAL_RESULT -eq 0 ]; then
    echo -e "${GREEN}  Overall: ALL TESTS PASSED${NC}"
else
    echo -e "${RED}  Overall: SOME TESTS FAILED${NC}"
fi

echo -e "${YELLOW}========================================${NC}"

# Generate test report
python scripts/generate_test_report.py --output test-results/report.html 2>/dev/null || true

exit $TOTAL_RESULT

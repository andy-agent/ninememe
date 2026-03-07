#!/bin/bash
# =============================================================================
# NeutralNet Phase 2 Test Execution Script
# =============================================================================
# This script runs all Phase 2 tests and generates coverage reports.
#
# Phase 2 Coverage:
# - FR-001: Node Registration and Discovery (TC-001~003)
# - FR-002: Explicit Tiered Routing (TC-010~012)
# - FR-003: Economic Handshake (TC-020~022)
# - FR-004: Session State Machine (TC-030~032)
#
# Usage:
#   ./scripts/run_phase2_tests.sh [options]
#
# Options:
#   --unit-only       Run only unit tests
#   --integration-only Run only integration tests
#   --contract-only   Run only contract tests
#   --coverage        Generate coverage report
#   --html            Generate HTML coverage report
#   --ci              CI mode (JUnit XML output)
#   --verbose         Verbose output
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Test configuration
TEST_DIR="$PROJECT_DIR/tests"
OUTPUT_DIR="$PROJECT_DIR/output"
COVERAGE_DIR="$OUTPUT_DIR/coverage"
REPORT_DIR="$OUTPUT_DIR/reports"

# Parse arguments
UNIT_ONLY=false
INTEGRATION_ONLY=false
CONTRACT_ONLY=false
COVERAGE=false
HTML_REPORT=false
CI_MODE=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --unit-only)
            UNIT_ONLY=true
            shift
            ;;
        --integration-only)
            INTEGRATION_ONLY=true
            shift
            ;;
        --contract-only)
            CONTRACT_ONLY=true
            shift
            ;;
        --coverage)
            COVERAGE=true
            shift
            ;;
        --html)
            HTML_REPORT=true
            COVERAGE=true
            shift
            ;;
        --ci)
            CI_MODE=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        --help)
            echo "NeutralNet Phase 2 Test Execution Script"
            echo ""
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --unit-only        Run only unit tests"
            echo "  --integration-only Run only integration tests"
            echo "  --contract-only    Run only contract tests"
            echo "  --coverage         Generate coverage report"
            echo "  --html             Generate HTML coverage report"
            echo "  --ci               CI mode (JUnit XML output)"
            echo "  --verbose          Verbose output"
            echo "  --help             Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Create output directories
mkdir -p "$OUTPUT_DIR"
mkdir -p "$COVERAGE_DIR"
mkdir -p "$REPORT_DIR"

# Build pytest arguments
PYTEST_ARGS=""

if [ "$VERBOSE" = true ]; then
    PYTEST_ARGS="$PYTEST_ARGS -v"
fi

if [ "$CI_MODE" = true ]; then
    PYTEST_ARGS="$PYTEST_ARGS --junitxml=$REPORT_DIR/junit.xml"
fi

if [ "$COVERAGE" = true ]; then
    PYTEST_ARGS="$PYTEST_ARGS --cov=control_plane --cov=economic_plane --cov=data_plane --cov=ops_plane"
    PYTEST_ARGS="$PYTEST_ARGS --cov-report=term-missing"
    PYTEST_ARGS="$PYTEST_ARGS --cov-report=xml:$COVERAGE_DIR/coverage.xml"
    
    if [ "$HTML_REPORT" = true ]; then
        PYTEST_ARGS="$PYTEST_ARGS --cov-report=html:$COVERAGE_DIR/html"
    fi
fi

# Print header
echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}  NeutralNet Phase 2 Test Execution${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo "Test Directory: $TEST_DIR"
echo "Output Directory: $OUTPUT_DIR"
echo ""

# Track test results
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Function to run tests
run_tests() {
    local test_path=$1
    local test_name=$2
    local markers=$3
    
    echo -e "${YELLOW}Running $test_name...${NC}"
    echo "Path: $test_path"
    echo "Markers: $markers"
    echo ""
    
    local cmd="python -m pytest $test_path $PYTEST_ARGS"
    if [ -n "$markers" ]; then
        cmd="$cmd -m '$markers'"
    fi
    
    if [ "$VERBOSE" = true ]; then
        echo "Command: $cmd"
        echo ""
    fi
    
    if eval "$cmd"; then
        echo -e "${GREEN}✓ $test_name passed${NC}"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo -e "${RED}✗ $test_name failed${NC}"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    echo ""
}

# Change to project directory
cd "$PROJECT_DIR"

# Run tests based on options
if [ "$UNIT_ONLY" = true ]; then
    echo -e "${BLUE}Running Unit Tests Only${NC}"
    echo ""
    run_tests "$TEST_DIR/unit" "Unit Tests" "unit"
elif [ "$INTEGRATION_ONLY" = true ]; then
    echo -e "${BLUE}Running Integration Tests Only${NC}"
    echo ""
    run_tests "$TEST_DIR/integration" "Integration Tests" "integration"
elif [ "$CONTRACT_ONLY" = true ]; then
    echo -e "${BLUE}Running Contract Tests Only${NC}"
    echo ""
    run_tests "$TEST_DIR/contract" "Contract Tests" "contract"
else
    # Run all Phase 2 tests
    echo -e "${BLUE}Running All Phase 2 Tests${NC}"
    echo ""
    
    # Unit Tests
    run_tests "$TEST_DIR/unit/test_state_machine.py" "State Machine Tests (TC-030~032)" "unit and tc030 or tc031 or tc032"
    run_tests "$TEST_DIR/unit/test_routing_score.py" "Routing Score Tests (TC-010~012)" "unit and tc010 or tc011 or tc012"
    run_tests "$TEST_DIR/unit/test_budget_validation.py" "Budget Validation Tests (TC-020~022)" "unit and tc020 or tc021 or tc022"
    
    # Integration Tests
    run_tests "$TEST_DIR/integration/test_discover_handshake_invoke.py" "Discover-Handshake-Invoke Integration" "integration"
    run_tests "$TEST_DIR/integration/test_session_lifecycle.py" "Session Lifecycle Integration" "integration"
    
    # Contract Tests
    run_tests "$TEST_DIR/contract/test_api_contract.py" "API Contract Tests" "contract"
fi

# Print summary
echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}  Test Execution Summary${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo "Total Test Suites: $TOTAL_TESTS"
echo -e "${GREEN}Passed: $PASSED_TESTS${NC}"
echo -e "${RED}Failed: $FAILED_TESTS${NC}"
echo ""

# Coverage summary
if [ "$COVERAGE" = true ]; then
    echo -e "${BLUE}Coverage Reports:${NC}"
    echo "  XML: $COVERAGE_DIR/coverage.xml"
    if [ "$HTML_REPORT" = true ]; then
        echo "  HTML: $COVERAGE_DIR/html/index.html"
    fi
    echo ""
fi

# CI reports
if [ "$CI_MODE" = true ]; then
    echo -e "${BLUE}CI Reports:${NC}"
    echo "  JUnit XML: $REPORT_DIR/junit.xml"
    echo ""
fi

# Exit with appropriate code
if [ $FAILED_TESTS -gt 0 ]; then
    echo -e "${RED}Phase 2 tests completed with failures${NC}"
    exit 1
else
    echo -e "${GREEN}Phase 2 tests completed successfully${NC}"
    exit 0
fi

#!/bin/bash
# =============================================================================
# NeutralNet Integration Tests Runner
# =============================================================================
# Usage: ./scripts/run_integration_tests.sh [options]
# Options:
#   -v, --verbose     Verbose output
#   -c, --coverage    Generate coverage report
#   -k, --keyword     Run tests matching keyword
#   -s, --sequential  Run tests sequentially (no parallel)
#   -h, --help        Show help
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default options
VERBOSE=""
COVERAGE=""
KEYWORD=""
PARALLEL="-n auto"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--verbose)
            VERBOSE="-v"
            shift
            ;;
        -c|--coverage)
            COVERAGE="--cov=neutralnet --cov-report=term-missing"
            shift
            ;;
        -k|--keyword)
            KEYWORD="-k $2"
            shift 2
            ;;
        -s|--sequential)
            PARALLEL=""
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  -v, --verbose     Verbose output"
            echo "  -c, --coverage    Generate coverage report"
            echo "  -k, --keyword     Run tests matching keyword"
            echo "  -s, --sequential  Run tests sequentially"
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
echo -e "${YELLOW}  NeutralNet Integration Tests${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

# Check if pytest is installed
if ! command -v pytest &> /dev/null; then
    echo -e "${RED}pytest not found. Installing...${NC}"
    pip install pytest pytest-asyncio pytest-xdist
fi

# Run integration tests
echo -e "${YELLOW}Running integration tests...${NC}"
echo ""

pytest tests/integration/ \
    -m integration \
    $VERBOSE \
    $COVERAGE \
    $KEYWORD \
    $PARALLEL \
    --tb=short \
    --strict-markers

TEST_RESULT=$?

echo ""
echo -e "${YELLOW}========================================${NC}"

if [ $TEST_RESULT -eq 0 ]; then
    echo -e "${GREEN}  All integration tests passed!${NC}"
else
    echo -e "${RED}  Some integration tests failed!${NC}"
fi

echo -e "${YELLOW}========================================${NC}"

exit $TEST_RESULT

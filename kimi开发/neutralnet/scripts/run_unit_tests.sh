#!/bin/bash
# =============================================================================
# NeutralNet Unit Tests Runner
# =============================================================================
# Usage: ./scripts/run_unit_tests.sh [options]
# Options:
#   -v, --verbose     Verbose output
#   -c, --coverage    Generate coverage report
#   -k, --keyword     Run tests matching keyword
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

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--verbose)
            VERBOSE="-v"
            shift
            ;;
        -c|--coverage)
            COVERAGE="--cov=neutralnet --cov-report=term-missing --cov-report=html:htmlcov"
            shift
            ;;
        -k|--keyword)
            KEYWORD="-k $2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  -v, --verbose     Verbose output"
            echo "  -c, --coverage    Generate coverage report"
            echo "  -k, --keyword     Run tests matching keyword"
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
echo -e "${YELLOW}  NeutralNet Unit Tests${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

# Check if pytest is installed
if ! command -v pytest &> /dev/null; then
    echo -e "${RED}pytest not found. Installing...${NC}"
    pip install pytest pytest-asyncio faker jsonschema
fi

# Run unit tests
echo -e "${YELLOW}Running unit tests...${NC}"
echo ""

pytest tests/unit/ \
    -m unit \
    $VERBOSE \
    $COVERAGE \
    $KEYWORD \
    --tb=short \
    --strict-markers \
    --ignore=tests/performance \
    --ignore=tests/chaos

TEST_RESULT=$?

echo ""
echo -e "${YELLOW}========================================${NC}"

if [ $TEST_RESULT -eq 0 ]; then
    echo -e "${GREEN}  All unit tests passed!${NC}"
else
    echo -e "${RED}  Some unit tests failed!${NC}"
fi

echo -e "${YELLOW}========================================${NC}"

exit $TEST_RESULT

#!/bin/bash
# NeutralNet Full Regression Test Suite
# TC-001 ~ TC-140

set -e

echo "================================"
echo "NeutralNet Regression Test Suite"
echo "================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Test counters
TOTAL=0
PASSED=0
FAILED=0

run_test() {
    local test_name=$1
    local test_file=$2

    echo "Running: $test_name"
    TOTAL=$((TOTAL + 1))

    if python -m pytest "$test_file" -v --tb=short > /tmp/test_output.txt 2>&1; then
        echo -e "${GREEN}✓ PASSED${NC}: $test_name"
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗ FAILED${NC}: $test_name"
        cat /tmp/test_output.txt
        FAILED=$((FAILED + 1))
    fi
    echo ""
}

echo "=== Phase 1-2: Core Components ==="
run_test "State Machine (TC-030~032)" "tests/unit/test_state_machine.py"
run_test "Routing (TC-010~012)" "tests/unit/test_routing.py"
run_test "Handshake (TC-020~022)" "tests/unit/test_handshake.py"

echo "=== Phase 3: Economic Plane ==="
run_test "Ledger (TC-060~062)" "tests/unit/test_ledger.py"
run_test "Settlement (TC-070~071)" "tests/unit/test_settlement.py"

echo "=== Phase 4-5: SHA, Appeal, SLA, Audit ==="
run_test "SLA (TC-100~101)" "tests/unit/test_sla.py"
run_test "Audit (TC-110~111)" "tests/unit/test_audit.py"

echo "================================"
echo "Test Summary"
echo "================================"
echo -e "Total:  $TOTAL"
echo -e "Passed: ${GREEN}$PASSED${NC}"
echo -e "Failed: ${RED}$FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi

# NeutralNet Test Suite

This directory contains the complete test suite for NeutralNet, organized by test type.

## Directory Structure

```
tests/
├── conftest.py              # pytest configuration and shared fixtures
├── pytest.ini               # pytest configuration file
├── requirements.txt         # Test dependencies
├── README.md                # This file
├── unit/                    # Unit tests
│   ├── test_state_machine.py
│   ├── test_routing_score.py
│   ├── test_budget_validation.py
│   ├── test_quota_calculation.py
│   ├── test_settlement_split.py
│   └── test_sla_calculation.py
├── integration/             # Integration tests
│   ├── test_discover_handshake_invoke.py
│   ├── test_session_lifecycle.py
│   └── test_ledger_consistency.py
├── contract/                # Contract tests
│   ├── test_api_contract.py
│   ├── test_error_codes.py
│   └── test_proto_compatibility.py
├── e2e/                     # End-to-end tests
│   └── test_full_workflow.py
├── performance/             # Performance tests
│   └── test_load.py
├── chaos/                   # Chaos tests
│   └── test_node_failures.py
├── fixtures/                # Test data fixtures
└── registry/                # Test case registry (TC definitions)
    ├── tc_fr001_node_discovery.py
    ├── tc_fr002_routing.py
    ├── tc_fr003_handshake.py
    ├── tc_fr004_state_machine.py
    ├── tc_fr005_sha_account.py
    ├── tc_fr006_adapter.py
    ├── tc_fr007_ledger.py
    ├── tc_fr008_settlement.py
    ├── tc_fr009_circuit_breaker.py
    ├── tc_fr010_appeal.py
    ├── tc_fr011_sla.py
    ├── tc_fr012_audit.py
    ├── tc_fr013_monitoring.py
    ├── tc_fr014_a2a.py
    └── tc_fr015_admin.py
```

## Running Tests

### Run All Unit Tests
```bash
./scripts/run_unit_tests.sh
```

### Run All Integration Tests
```bash
./scripts/run_integration_tests.sh
```

### Run All Tests
```bash
./scripts/run_all_tests.sh
```

### Run Regression Tests
```bash
./scripts/run_all_tests.sh --regression
```

### Run Tests with Coverage
```bash
./scripts/run_unit_tests.sh --coverage
```

### Run Tests by Keyword
```bash
pytest tests/unit/ -k "state_machine"
```

### Run Tests by FR Marker
```bash
pytest tests/ -m "fr004"  # Run FR-004 related tests
```

### Run Tests by TC Marker
```bash
pytest tests/ -m "tc030"  # Run TC-030 specific test
```

## Test Markers

### FR Markers
- `fr001` - `fr015`: Functional Requirement markers

### TC Markers
- `tc001` - `tc003`: FR-001 Node Registration
- `tc010` - `tc012`: FR-002 Routing
- `tc020` - `tc022`: FR-003 Handshake
- `tc030` - `tc032`: FR-004 State Machine
- `tc040` - `tc042`: FR-005 SHA Account
- `tc050` - `tc051`: FR-006 Adapter
- `tc060` - `tc062`: FR-007 Ledger
- `tc070` - `tc071`: FR-008 Settlement
- `tc080` - `tc082`: FR-009 Circuit Breaker
- `tc090` - `tc091`: FR-010 Appeal
- `tc100` - `tc101`: FR-011 SLA
- `tc110` - `tc111`: FR-012 Audit
- `tc120` - `tc121`: FR-013 Monitoring
- `tc130`: FR-014 A2A
- `tc140`: FR-015 Admin

### Test Type Markers
- `unit`: Unit tests
- `integration`: Integration tests
- `contract`: Contract tests
- `e2e`: End-to-end tests
- `performance`: Performance tests
- `chaos`: Chaos tests
- `regression`: Regression tests
- `slow`: Slow tests

## FR to TC Mapping

| FR | TC Range | Description |
|----|----------|-------------|
| FR-001 | TC-001~003 | Node Registration and Discovery |
| FR-002 | TC-010~012 | Explicit Tiered Routing |
| FR-003 | TC-020~022 | Economic Handshake |
| FR-004 | TC-030~032 | Session State Machine |
| FR-005 | TC-040~042 | SHA Account Pool Switching |
| FR-006 | TC-050~051 | Adapter Layer Consistency |
| FR-007 | TC-060~062 | Ledger Consistency |
| FR-008 | TC-070~071 | Settlement and Risk Pool |
| FR-009 | TC-080~082 | Circuit Breaker |
| FR-010 | TC-090~091 | Appeal Ticket System |
| FR-011 | TC-100~101 | SLA Calculation and Penalty |
| FR-012 | TC-110~111 | Audit Receipt Verification |
| FR-013 | TC-120~121 | Monitoring and Alerting |
| FR-014 | TC-130 | A2A Protocol Compatibility |
| FR-015 | TC-140 | Admin Panel Strategy Audit |

## Test Data

Test data is generated using Faker with a fixed seed (42) for reproducibility.
See `conftest.py` for available fixtures.

## Quality Gates

Before release, the following must pass:

1. **FR Coverage**: All FRs must have corresponding TCs
2. **TC Pass Rate**: 100% of P0 TCs must pass
3. **NFR Compliance**:
   - NFR-001: Success rate > 99%
   - NFR-002: P95 latency < 200ms
   - NFR-003: Ledger consistency 100%
   - NFR-006: 10k concurrent baseline

## Adding New Tests

1. Create test file in appropriate directory
2. Add FR/TC markers
3. Update TC registry if new TC
4. Run tests to verify
5. Update this README if needed

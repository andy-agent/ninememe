# Security Audit Run Summary

- generatedAt: 2026-03-04T04:11:38.904Z
- mode: baseline
- outDir: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z
- total: 12
- passed: 4
- failed: 6
- skipped: 2

## Steps
| Step | Status | Code | Duration(s) | Log |
|---|---:|---:|---:|---|
| forge-build | FAIL | 1 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-build.log |
| forge-test-all | FAIL | 1 | 1 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-all.log |
| forge-test-attacks | FAIL | 2 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-attacks.log |
| forge-test-defenses | FAIL | 2 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-defenses.log |
| forge-test-invariants | FAIL | 1 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-invariants.log |
| selector-collision-check | FAIL | 1 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/selector-collision-check.log |
| facet-storage-check | PASS | 0 | 3 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/facet-storage-check.log |
| slither-summary | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/slither-summary.log |
| slither-json | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/slither-json.log |
| mythril-scan | PASS | 0 | 3 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/mythril-scan.log |
| semgrep-solidity | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/semgrep-solidity.log |
| echidna-bond | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/echidna-bond.log |

## Failed
- forge-build: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-build.log
- forge-test-all: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-all.log
- forge-test-attacks: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-attacks.log
- forge-test-defenses: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-defenses.log
- forge-test-invariants: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/forge-test-invariants.log
- selector-collision-check: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/selector-collision-check.log

## Skipped
- semgrep-solidity: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/semgrep-solidity.log
- echidna-bond: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T041119Z/logs/echidna-bond.log
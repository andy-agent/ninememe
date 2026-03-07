# Security Audit Run Summary

- generatedAt: 2026-03-04T14:35:01.275Z
- mode: baseline
- outDir: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z
- total: 13
- passed: 11
- failed: 2
- skipped: 0

## Steps
| Step | Status | Code | Duration(s) | Log |
|---|---:|---:|---:|---|
| forge-build | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-build.log |
| forge-test-all | FAIL | 1 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-all.log |
| forge-test-attacks | FAIL | 1 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-attacks.log |
| forge-test-defenses | PASS | 0 | 1 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-defenses.log |
| forge-test-invariants | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-invariants.log |
| selector-collision-check | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/selector-collision-check.log |
| facet-storage-check | PASS | 0 | 5 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/facet-storage-check.log |
| dependency-scan | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/dependency-scan.log |
| slither-summary | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/slither-summary.log |
| slither-json | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/slither-json.log |
| mythril-scan | PASS | 0 | 5 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/mythril-scan.log |
| semgrep-solidity | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/semgrep-solidity.log |
| echidna-bond | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/echidna-bond.log |

## Failed
- forge-test-all: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-all.log
- forge-test-attacks: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/logs/forge-test-attacks.log
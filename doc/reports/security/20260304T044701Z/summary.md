# Security Audit Run Summary

- generatedAt: 2026-03-04T04:50:16.708Z
- mode: full
- outDir: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z
- total: 15
- passed: 14
- failed: 1
- skipped: 0

## Steps
| Step | Status | Code | Duration(s) | Log |
|---|---:|---:|---:|---|
| forge-build | PASS | 0 | 109 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/forge-build.log |
| forge-test-all | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/forge-test-all.log |
| forge-test-attacks | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/forge-test-attacks.log |
| forge-test-defenses | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/forge-test-defenses.log |
| forge-test-invariants | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/forge-test-invariants.log |
| selector-collision-check | PASS | 0 | 1 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/selector-collision-check.log |
| facet-storage-check | PASS | 0 | 4 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/facet-storage-check.log |
| slither-summary | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/slither-summary.log |
| slither-json | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/slither-json.log |
| mythril-scan | FAIL | 1 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/mythril-scan.log |
| semgrep-solidity | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/semgrep-solidity.log |
| echidna-bond | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/echidna-bond.log |
| sepolia-readonly-check | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/sepolia-readonly-check.log |
| fork-attack-reentrancy | PASS | 0 | 22 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/fork-attack-reentrancy.log |
| fork-attack-replay | PASS | 0 | 20 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/fork-attack-replay.log |

## Failed
- mythril-scan: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T044701Z/logs/mythril-scan.log
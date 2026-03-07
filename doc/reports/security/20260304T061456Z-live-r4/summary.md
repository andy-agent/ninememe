# Security Audit Run Summary

- generatedAt: 2026-03-04T06:19:16.626Z
- mode: live
- outDir: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4
- total: 20
- passed: 17
- failed: 1
- skipped: 2

## Steps
| Step | Status | Code | Duration(s) | Log |
|---|---:|---:|---:|---|
| forge-build | PASS | 0 | 14 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/forge-build.log |
| forge-test-all | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/forge-test-all.log |
| forge-test-attacks | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/forge-test-attacks.log |
| forge-test-defenses | PASS | 0 | 1 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/forge-test-defenses.log |
| forge-test-invariants | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/forge-test-invariants.log |
| selector-collision-check | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/selector-collision-check.log |
| facet-storage-check | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/facet-storage-check.log |
| dependency-scan | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/dependency-scan.log |
| slither-summary | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/slither-summary.log |
| slither-json | PASS | 0 | 7 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/slither-json.log |
| mythril-scan | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/mythril-scan.log |
| semgrep-solidity | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/semgrep-solidity.log |
| echidna-bond | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/echidna-bond.log |
| sepolia-readonly-check | PASS | 0 | 18 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-readonly-check.log |
| fork-attack-suite | PASS | 0 | 78 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/fork-attack-suite.log |
| fork-defense-suite | PASS | 0 | 57 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/fork-defense-suite.log |
| fork-invariant-bond | PASS | 0 | 8 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/fork-invariant-bond.log |
| sepolia-live-deploy | PASS | 0 | 52 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-live-deploy.log |
| sepolia-live-readonly-postdeploy | FAIL | 2 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-live-readonly-postdeploy.log |
| sepolia-live-verify | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-live-verify.log |

## Failed
- sepolia-live-readonly-postdeploy: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-live-readonly-postdeploy.log

## Skipped
- mythril-scan: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/mythril-scan.log
- sepolia-live-verify: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T061456Z-live-r4/logs/sepolia-live-verify.log
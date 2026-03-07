# Security Audit Run Summary

- generatedAt: 2026-03-04T06:14:32.183Z
- mode: live
- outDir: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3
- total: 20
- passed: 18
- failed: 0
- skipped: 2

## Steps
| Step | Status | Code | Duration(s) | Log |
|---|---:|---:|---:|---|
| forge-build | PASS | 0 | 126 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/forge-build.log |
| forge-test-all | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/forge-test-all.log |
| forge-test-attacks | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/forge-test-attacks.log |
| forge-test-defenses | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/forge-test-defenses.log |
| forge-test-invariants | PASS | 0 | 1 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/forge-test-invariants.log |
| selector-collision-check | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/selector-collision-check.log |
| facet-storage-check | PASS | 0 | 5 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/facet-storage-check.log |
| dependency-scan | PASS | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/dependency-scan.log |
| slither-summary | PASS | 0 | 8 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/slither-summary.log |
| slither-json | PASS | 0 | 9 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/slither-json.log |
| mythril-scan | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/mythril-scan.log |
| semgrep-solidity | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/semgrep-solidity.log |
| echidna-bond | PASS | 0 | 6 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/echidna-bond.log |
| sepolia-readonly-check | PASS | 0 | 17 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/sepolia-readonly-check.log |
| fork-attack-suite | PASS | 0 | 83 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/fork-attack-suite.log |
| fork-defense-suite | PASS | 0 | 53 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/fork-defense-suite.log |
| fork-invariant-bond | PASS | 0 | 8 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/fork-invariant-bond.log |
| sepolia-live-deploy | PASS | 0 | 43 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/sepolia-live-deploy.log |
| sepolia-live-readonly-postdeploy | PASS | 0 | 19 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/sepolia-live-readonly-postdeploy.log |
| sepolia-live-verify | SKIP | 0 | 0 | /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/sepolia-live-verify.log |

## Skipped
- mythril-scan: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/mythril-scan.log
- sepolia-live-verify: /Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T060808Z-live-r3/logs/sepolia-live-verify.log
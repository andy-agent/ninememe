# Checkpoint Report (Final)

- GeneratedAt: 2026-03-06T02:53:59Z
- Env: online-v6
- Chain: sepolia (11155111)
- ExpectedContract: 0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7
- ExpectedSelector: 0x197d71e6
- ExpectedTopic0: 0x1ee8bdf5e1f0b0883efd7b3aa8355b2d0ff9d3d17a9fe1da7f450388cbc4d826
- ExpectedBLSVerifier: 0x22b25c8fd916f1d6236b52c2abecda14e3ce5d78
- ExpectedZKVerifier: 0xa4a933d8e3399f06e27d9941c1b9051c2f346325
- ExpectedBLSCodehash: 0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96
- ExpectedZKCodehash: 0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac
- ExpectedAttester: 0x56f7924e04c21ff2f076fa6513809b8979797a2d
- BudgetCapEth: 0.03
- Confirmations: 2
- Result: false

## Artifacts
- preflight: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/preflight.json
- test plan: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/test-plan.md
- deploy/connect: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/deploy-or-connect.json
- verifier pinning: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/verifier-pinning.json
- e2e evidence: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/e2e-evidence.json
- repair log: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/repair-log.json
- progress audit: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/progress-audit.json
- risk gate: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/risk-gate.md
- 4-round report: N/A
- commercial report: N/A
- failure injection: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/t7-failure-injection.json
- redeploy result: /Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-4/post-rollback-connect/redeploy-result.json

## Verification Commands
1. `bash scripts/verify.sh --mode preflight`
2. `bash scripts/verify.sh --mode connect`
3. `bash scripts/verify.sh --mode full`

## Rollback Notes
1. Restore previous `BLOCKCHAIN_CONTRACT_ADDRESS` from service backup file.
2. Keep `BLOCKCHAIN_CONTRACT_MODE=diamond_submitBatchWithZK`.
3. Restart service: `systemctl restart token-neutralnet-core.service`.
4. Recheck: `GET https://v6.residential-agent.com/api/v1/blockchain/status`.

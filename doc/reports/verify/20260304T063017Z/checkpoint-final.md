# Checkpoint Report (Final)

- GeneratedAt: 2026-03-04T06:32:10Z
- Env: online-v6
- Chain: sepolia (11155111)
- ExpectedContract: 0xa9e445287dce9543221bd9c70a4b008502ed4364
- ExpectedSelector: 0x197d71e6
- ExpectedTopic0: 0x1ee8bdf5e1f0b0883efd7b3aa8355b2d0ff9d3d17a9fe1da7f450388cbc4d826
- BudgetCapEth: 0.03
- Confirmations: 2
- Result: true

## Artifacts
- preflight: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/preflight.json
- test plan: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/test-plan.md
- deploy/connect: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/deploy-or-connect.json
- e2e evidence: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/e2e-evidence.json
- repair log: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/repair-log.json
- progress audit: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/progress-audit.json
- risk gate: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/risk-gate.md
- 4-round report: /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260304T063028-verify-20260304T063017Z.json
- commercial report: /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-commercial-closure-20260304T063118-verify-20260304T063017Z.json
- failure injection: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/t7-failure-injection.json
- redeploy result: /Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/redeploy-result.json

## Verification Commands
1. `bash scripts/verify.sh --mode preflight`
2. `bash scripts/verify.sh --mode connect`
3. `bash scripts/verify.sh --mode full`

## Rollback Notes
1. Restore previous `BLOCKCHAIN_CONTRACT_ADDRESS` from service backup file.
2. Keep `BLOCKCHAIN_CONTRACT_MODE=diamond_submitBatchWithZK`.
3. Restart service: `systemctl restart token-neutralnet-core.service`.
4. Recheck: `GET https://v6.residential-agent.com/api/v1/blockchain/status`.

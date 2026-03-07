# Test Plan

- GeneratedAt: 2026-03-04T07:30:05Z
- Env: online-v6
- Chain: sepolia (11155111)
- Mode: preflight
- Confirmations: 2
- BudgetCapEth: 0.03
- DeployStrategy: connect-first
- AutoFix: true
- RedeployMode: on-mismatch

## Steps
1. Preflight: RPC/chain/fee/nonce/balance/health checks and budget gate.
2. Connect check: code/selector/status/mode/address consistency.
3. Deploy fallback (if needed): Foundry broadcast + online config switch + recheck.
4. Real E2E:
   - single closure path
   - 4-round user regression
   - 9-role commercial closure
   - ABI evidence consistency
   - financial reconciliation
   - failure injection (bad RPC degrade)
5. Failure loop: script/config retry -> optional redeploy -> rerun.
6. Deliverables: evidence JSON, repair log, progress audit, checkpoint report.

## Rollback Strategy
- Config rollback: restore previous systemd env and restart service.
- Address rollback: restore previous BLOCKCHAIN_CONTRACT_ADDRESS and rerun connect check.
- Deploy rollback: keep old contract address as safe fallback if new deploy validation fails.

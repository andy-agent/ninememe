# Test Plan

- GeneratedAt: 2026-03-06T02:53:26Z
- Env: online-v6
- Chain: sepolia (11155111)
- Mode: connect
- Confirmations: 2
- BudgetCapEth: 0.03
- DeployStrategy: connect-first
- AutoFix: false
- RedeployMode: never

## Steps
1. Preflight: RPC/chain/fee/nonce/balance/health checks and budget gate.
2. Connect check: code/selector/status/mode/address consistency.
   - includes verifier pinning checks (BLS/ZK address + runtime codehash + attester when configured).
   - blocks legacy A target unless explicitly allowed.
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

# Risk Gate

- GeneratedAt: 2026-03-05T14:56:04Z
- Reason: no destructive redeploy/config mutation was required in this run

## Risk Description
- This action may introduce irreversible operational impact on contract address/config.
- For testnet only; no real asset transfer is permitted.

## Alternative
- Keep current deployment and only re-run connect/e2e checks.

## Rollback Plan
1. Restore previous `BLOCKCHAIN_CONTRACT_ADDRESS` from service backup.
2. Restart `token-neutralnet-core.service`.
3. Re-run `--mode connect` to ensure recovery.

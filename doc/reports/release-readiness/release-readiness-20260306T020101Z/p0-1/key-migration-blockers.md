# P0-1 Key Migration Blockers (Runtime)

## Current runtime facts
- Service: token-neutralnet-core (active)
- Chain mode: diamond_submitBatchWithZK on Sepolia B contract
- RPC: Alchemy hosted endpoint (no unlocked local account support)
- Current tx publish path requires either:
  - BLOCKCHAIN_PRIVATE_KEY, or
  - eth_sendTransaction from unlocked account (BLOCKCHAIN_TX_FROM)

## Why private key cannot be removed immediately
1. Hosted RPC does not expose a local unlocked account.
2. Current backend has no external transaction signer/relayer integration.
3. If BLOCKCHAIN_PRIVATE_KEY is removed now, on-chain anchor tx submission fails and E2E chain closure breaks.

## Additional security drift currently observed
- BLOCKCHAIN_DIAMOND_SIGNER_CMD is still used (local command path).
- DIAMOND_SIGNER_URL / DIAMOND_SIGNER_TOKEN are empty.
- BLOCKCHAIN_DEPLOY_STAGE is testing, not ready.

## Required engineering delta to close P0-1
1. Introduce external tx signer/relayer (KMS/HSM/MPC backed) for transaction broadcast.
2. Switch signature input path to DIAMOND_SIGNER_URL + token/mTLS and remove local signer command.
3. Remove plaintext BLOCKCHAIN_PRIVATE_KEY from systemd environment.
4. Flip stage to ready and re-run release_readiness P0-1 gate.

## Evidence links
- server-policy-check.json
- server-env-sanitized.txt
- server-retest-b/deploy-or-connect.json

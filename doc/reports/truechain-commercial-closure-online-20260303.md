# True-Chain Commercial Closure Report (Online v6, 2026-03-03)

## Scope
- Target: `https://v6.residential-agent.com` (same-origin website + API)
- Goal: re-run true-chain closure with the same caliber after pushing `BLOCKCHAIN_*` to online backend
- Chain: Ethereum Sepolia (`11155111`)

## Deployment/Config Confirmation
- Service: `token-neutralnet-core.service`
- Status: `active (running)`
- Effective blockchain env (online):
  - `BLOCKCHAIN_ENABLED=true`
  - `BLOCKCHAIN_NETWORK=ethereum-sepolia`
  - `BLOCKCHAIN_DEPLOY_STAGE=testing`
  - `BLOCKCHAIN_RPC_URL=<configured>`
  - `BLOCKCHAIN_PRIVATE_KEY=<configured>`
  - `BLOCKCHAIN_CONTRACT_ADDRESS=0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F`
  - `BLOCKCHAIN_CONFIRMATIONS=1`
  - `BLOCKCHAIN_TIMEOUT_MS=120000`

## T0 Environment Gate (Online)
- `GET /api/v1/blockchain/status`:
  - `chainEnabled=true`
  - `txPublisher=configured`
  - `rpcReachable=true`
  - `chainId=11155111`
  - `publisherAddress=0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F`

## T3 Four-Round Real-Chain Regression (Primary)
- Command mode: `same-origin`
- Report JSON:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T125136-truechain-online-v6.json`
- Report MD:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T125136-truechain-online-v6.md`
- Summary:
  - `websiteChecksPassed=true`
  - `passedRounds=4/4`
  - each round requires `chainAnchor.status=confirmed`
  - each round verifies RPC receipt (`eth_getTransactionReceipt`) status `0x1`

Anchored txs (round 1~4):
- `0x589ebf0a4e071b0b8c06ff56f0c704672a965820fb3a6f42c4607ea490007aa1`
- `0xa38d24672980a226f57ec5b2933071e2f5bf9f0583dcfcaadb552d6ebcdd953b`
- `0xb595fef0f4da5b8c692552bc2fe05d69e00c07044ee1b20ffa172e1b2c6004e6`
- `0x230174e49f63b4cd822029d09450e8192d5c0027ce16827081adb877ee7a25d5`

## T4 Evidence Consistency (Online)
Cross-API check passed for 4/4 sessions:
- `/api/v1/blockchain/records?clientId=...`
- `/api/v1/blockchain/anchors?sessionId=...`
- `/api/v1/blockchain/receipts?sessionId=...`

All sessions: `anchor.status=confirmed` and tx hash matches across anchors/receipts.

Session mapping:
- `reg-user-free-20260303T125136` -> `d1af6b2a-7a8a-4db1-af63-1512220d0868`
- `reg-user-resi-20260303T125136` -> `cc6e610c-f918-4957-8188-258da4ab6149`
- `reg-user-sha-20260303T125136` -> `9692080a-ae68-49f2-9a72-91c7094a997e`
- `reg-user-alias-20260303T125136` -> `6acafb38-5d29-46e5-ac83-ed0082258aa7`

## T5 External Chain Verification
Using Alchemy Sepolia RPC receipts:
- all 4 tx `status=0x1`
- all 4 tx have valid `blockNumber`
- runtime chain id remains `11155111`

## T6 Settlement & Risk Pool Reconciliation
`GET /api/v1/blockchain/records?limit=200` summary:
- `usageNc=830`
- `settledNc=830`
- `riskPoolNc=42`

Consistency: `usageNc == settledNc` and risk pool accumulation present.

## T8 Frontend Regression Smoke
Website checks passed:
- `/`
- `/dashboard`
- `/dashboard/projects`
- `/login`
- `/register`

All returned HTTP `200` and contained expected `NeutralNet` markers.

## Conclusion
- Online v6 backend now runs with true-chain `BLOCKCHAIN_*` config.
- Same-caliber true-chain closure regression on online environment passed (`4/4`, anchors confirmed, RPC receipts verified).
- No blocking regression observed in website logic or API closure flow.

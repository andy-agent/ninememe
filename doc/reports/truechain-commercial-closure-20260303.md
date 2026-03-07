# True-Chain Commercial Closure Report (2026-03-03)

## Scope
- Goal: Execute T0~T9 in one pass for real-chain P0 commercial loop.
- Mode: split-origin regression
  - Website/UI checks: `https://v6.residential-agent.com`
  - API + true-chain anchor checks: local `neutralnet-core` on `http://127.0.0.1:3100`
  - Chain: Ethereum Sepolia (`11155111`)

## T0 Environment Gate
- Local chain status check passed:
  - `chainEnabled=true`
  - `txPublisher=configured`
  - `rpcReachable=true`
  - `chainId=11155111`
- Publisher wallet: `0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F`

## T1 Contract Baseline
- Executed:
  - `forge build`
  - `forge test -q`
- Result: pass (warnings only, no test failure).

## T2 Backend True-Chain Anchor Readiness
- Local `neutralnet-core` started with:
  - `BLOCKCHAIN_ENABLED=true`
  - `BLOCKCHAIN_NETWORK=ethereum-sepolia`
  - `BLOCKCHAIN_DEPLOY_STAGE=testing`
  - `BLOCKCHAIN_RPC_URL` set to Alchemy Sepolia RPC
  - `BLOCKCHAIN_PRIVATE_KEY` configured
- Status endpoint confirms true-chain ready.

## T3 Four-Round Real-Chain Regression (Primary)
- Report JSON:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123441-truechain-localapi-v6web.json`
- Report MD:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123441-truechain-localapi-v6web.md`
- Summary:
  - `websiteChecksPassed=true`
  - `passedRounds=4/4`
  - each round requires `chainAnchor.status=confirmed`
  - each round verifies RPC receipt status (`0x1`)

Anchored txs (round 1~4):
- `0x132b125ca10783890c20a7d7fc1c83d593c2eff4c3fc7144c93b3106b657048c`
- `0x39b96257e8db566e9eefdeabb73d75b9d05e4d777f7ead5bb1044e8b261a00c0`
- `0x3203277c11cbe8f360751acddfac5f8a4ce177c5b5df9dc523ad93d7fd806886`
- `0x5173ecccea5b488b7a37288fd4395bffb45fa9235f20132ae788c7f464a8453c`

## T4 Evidence Consistency
Cross-API consistency validated for each session:
- `/v1/audit/receipts/:sessionId`
- `/v1/blockchain/receipts`
- `/v1/blockchain/anchors`

Result: all 4 sessions `digestMatch=true`, `txMatch=true`, `status=confirmed`.

## T5 External Chain Verification
Using Sepolia RPC receipts (`cast receipt`):
- all 4 tx status = `1 (success)`
- all 4 have block number and gasUsed
- chain id from runtime/API = `11155111`

## T6 Settlement & Risk Pool Reconciliation
`GET /v1/blockchain/records?limit=200` summary:
- `usageNc=120`
- `settledNc=120`
- `riskPoolNc=6`

Consistency: usage and settlement aggregate are aligned; risk pool accumulation present.

## T7 Failure Injection (Bad RPC)
Isolated instance (`:3101`) with invalid RPC URL executed one full demo flow.

Observed:
- business flow still completed (`discover->handshake->invoke->close->settle`)
- close response contains `chainAnchor.status=failed`
- later anchor query stabilized to `failed` with timeout error

This validates graceful degradation under chain transport failure.

## T8 Frontend Regression Smoke
Website checks executed in both primary run and rerun:
- `/`
- `/dashboard`
- `/dashboard/projects`
- `/login`
- `/register`

Result: all checks passed (`websiteChecksPassed=true`).

## T9 Deliverables
- Script updated (true-chain enforcement in T3):
  - `/Users/cnyirui/git/projects/coin-vpn/scripts/run_v6_4round_regression.mjs`
- Primary full-run report:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123441-truechain-localapi-v6web.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123441-truechain-localapi-v6web.md`
- Red baseline (online chain disabled) report:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123322-red-v6-chain-off.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T123322-red-v6-chain-off.md`

## Re-Run Smoke (Requested)
- Rerun report JSON:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T124011-truechain-smoke-rerun.json`
- Rerun report MD:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T124011-truechain-smoke-rerun.md`
- Rerun summary:
  - `passedRounds=4/4`
  - `websiteChecksPassed=true`

Rerun anchored txs:
- `0x2f918559f1130e44101510e10a19d17e20775a78dd78441b22be0af1600d59df`
- `0xad50feb10723047820d3accdf567e6a380b3ad4d2b281c488f0cffe445ebcc7f`
- `0x3b32a7be28a5b11ea96192876a425b6b99d267ed636179402a64bb149e92e98d`
- `0x9acf697b7792aa74e6e00a86e1451de554455bb4a11dd71d72711c364c200faf`


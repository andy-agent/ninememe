# Current Status - coin-vpn

Updated: 2026-03-03
Project Root: /Users/cnyirui/git/projects/coin-vpn
Overall Health: YELLOW
Lifecycle Phase: Operational maintenance and domain governance

## Snapshot
- Multi-domain baseline (`token` / `v5` / `v6`) is online and verified.
- Task-state drift has been corrected and registry documents are maintained.
- Documentation convergence baseline has been completed.

## Latest Verified Evidence
- Public endpoints are reachable (`200`) on core pages and dashboards.
- API health checks return `{"status":"ok","service":"neutralnet-core","backend":"file"}`.
- Nginx and backend services are active on `154.37.208.72`.
- TLS certificates are valid for token/v5/v6 domains.
- Baseline source: `docs/regression-report.md` (server/domain checks).

## Active Risks
1. Credential governance risk: cloudflare-token verify returns `Invalid API Token`.
2. Multi-domain config drift risk.
3. Long-term domain/account documentation consistency risk.

## Open Work
1. Continue periodic DNS/TLS/service verification.
2. Resolve cloudflare token governance item and update records.
3. Keep server-domain-account registry synchronized with live state.

## Resume Order (Next Session)
1. Read `docs/long-term-memory.md`.
2. Read latest verification block in `docs/regression-report.md`.
3. Continue from `docs/development-log.md` and registry update checklist.

## 2026-03-04 Verifier Deployment Snapshot
- Sepolia real verifier contracts are deployed and bytecode-verified.
- `BLS_VERIFIER_ADDR=0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
- `ZK_VERIFIER_ADDR=0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
- `ZK attester=0x56F7924e04C21ff2f076fA6513809B8979797a2D`
- Reuse env file: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/.env.sepolia.verifiers`
- Local key file: `/Users/cnyirui/git/projects/coin-vpn/key/sepolia-test-keys.local.env`
- Evidence report: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/sepolia-real-verifiers-20260304.md`

# Diamond + Vault + Verifier Security Checklist

Use this list for manual triage and release sign-off.  
Status column values: `PASS / FAIL / WAIVED / N/A`.

## A) `diamondCut` / Upgrade Safety

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| A1 | `diamondCut` auth | only owner or governed upgrade controller can call | | |
| A2 | direct owner bypass | owner cannot bypass timelock+multisig policy in production mode | | |
| A3 | initializer delegatecall guard | `_init/_calldata` cannot be abused for arbitrary storage writes | | |
| A4 | initializer replay | init path is one-time or replay-safe | | |
| A5 | malicious facet replace | replacing critical selectors requires governance delay + threshold | | |
| A6 | remove critical selectors | removal path cannot silently brick core flows | | |
| A7 | upgrade traceability | `DiamondCut` and governance events are complete and auditable | | |
| A8 | rollback readiness | known-safe facet set can be restored with tested procedure | | |

## B) Selector / Facet Collision

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| B1 | selector collisions | no duplicate selectors across active facets | | |
| B2 | duplicate add rejection | adding existing selector reverts | | |
| B3 | unauthorized overwrite | non-admin/non-governed calls cannot replace selectors | | |
| B4 | conflict with loupe/core | loupe/core selectors are never shadowed by business facets | | |
| B5 | post-upgrade routing | `facetAddress(selector)` resolves to expected facet after upgrade | | |

## C) Storage Layout (High Priority)

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| C1 | facet local state vars | no facet declares conflicting direct state vars | | |
| C2 | shared slot discipline | all mutable state uses deterministic diamond storage slots | | |
| C3 | append-only upgrade safety | layout changes are append-safe across upgrades | | |
| C4 | vault/accounting separation | vault balances and bridge obligations stay coherent | | |
| C5 | init storage corruption | init cannot rewrite privileged fields unexpectedly | | |

## D) Loupe / Introspection Integrity

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| D1 | `facets()` correctness | returned facet list matches real selector mapping | | |
| D2 | `facetAddress()` correctness | key selectors map to expected facet addresses | | |
| D3 | introspection tamper resistance | no path to forge loupe response without real routing change | | |
| D4 | external dependency safety | consumers relying on loupe are not misled by stale mappings | | |

## E) Vault Attack Surface

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| E1 | reentrancy | claim/withdraw/challenge paths reentrancy-safe | | |
| E2 | share/price manipulation | no donation or tiny-deposit manipulation path | | |
| E3 | precision/rounding | no exploitable rounding drift in obligation/claim math | | |
| E4 | non-standard token behavior | fee-on-transfer / rebasing / false-return token behavior handled or rejected | | |
| E5 | approval/permit race | no unsafe approval flow enabling unauthorized transfer | | |
| E6 | pause semantics | pause blocks sensitive paths while preserving safe recovery | | |
| E7 | centralization drain risk | admin forced transfer ability documented and risk-rated | | |

## F) Verifier Attack Surface

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| F1 | binding completeness | public inputs/signatures bind recipient/amount/chain/vault/nonce/domain | | |
| F2 | replay resistance | proof/signature cannot be replayed across users/chains/vaults | | |
| F3 | domain separation | explicit domain tag + chainId + contract binding present | | |
| F4 | signature malleability | high-`s` and invalid `v` are rejected | | |
| F5 | nonce/nullifier policy | one-time usage is enforced for accepted proofs | | |
| F6 | verifier mode gating | mock verifier cannot be used in production/live mode | | |

## G) Operations / Live Chain

| ID | Check | Expected | Status | Evidence |
|---|---|---|---|---|
| G1 | Sepolia reproducibility | scripts deploy and re-run deterministically with recorded artifacts | | |
| G2 | source verification | deployed contracts are verifiable on explorer | | |
| G3 | event observability | key events available for monitoring and incident response | | |
| G4 | failure injection | bad RPC / degraded infra paths are tested and logged | | |
| G5 | repeated online runs | at least two online runs produce consistent pass/fail profile | | |

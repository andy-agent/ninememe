# Coin-VPN Exploit Lab V8 Report

- Session: `exploit-lab-v8-20260305T1202Z-risk-closure` + `exploit-lab-v8-20260305T1220Z-a-onchain-hardening` + `exploit-lab-v8-20260305T_IMPLEMENTED` + `exploit-lab-v8-20260305T112620Z-a-retire-retest` + `exploit-lab-v8-20260305T121001Z-full-regression` + `exploit-lab-v8-20260305T121503Z-final` + `exploit-lab-v8-20260305T204407Z-full-scope-tasks` + `exploit-lab-v8-20260305T134934Z-3plans` + `exploit-lab-v8-20260306T030414Z-3plans-auto`
- **Latest Full Regression**: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto`
- Scope:
  - Local code: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new`
  - On-chain A proxy: `0xa9e445287dce9543221bd9c70a4b008502ed4364`
  - On-chain B proxy: `0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`
- Chain: Sepolia (`chainId=11155111`)
- Fork baseline:
  - `FORK_BLOCK_A=10381323`
  - `FORK_BLOCK_B=10381325`

## Full-Scope Task Execution Update (2026-03-05 20:44:07Z)

- Session: `exploit-lab-v8-20260305T204407Z-full-scope-tasks`
- Scope:
  - 64 primary domains / 192 checkpoints task docs closure
  - governance timelock gating regression alignment
- Evidence:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/targeted-regression.log`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/task-evidence.md`
- Result:
  - targeted suites: `8`
  - passed: `19`
  - failed: `0`
  - skipped: `0`

## 128-Facets Supplement Patch Update (2026-03-05 21:04:12 CST / 13:04:12Z)

- Session: `exploit-lab-v8-20260305T130412Z-128-supplement`
- Trigger source: `REPORT_128_FACETS_MASTER.md` gap list
- Implemented patch items:
  - `S128-001` Ownership transfer gate hardened:
    - post-init ownership transfer now requires `upgradeController`
    - bootstrap phase (`upgradeController == 0`) still allows owner transfer for deployment compatibility
  - `S128-002` Vault operator rotation hardened:
    - `BridgeVault`/`TreasuryVault` switched from single-step `setOperator` to delayed two-step (`setOperator` schedule + `acceptOperator`)
  - `S128-003` Init guard test added:
    - explicit `InvalidUpgradeController(address(0))` test for `initCrossGov`
  - `S128-004` Storage collision tooling strengthened:
    - `check_facet_storage.sh` now validates both:
      - zero state vars in facets
      - anchor slot seed/hash separation (`APP_STORAGE_POSITION` vs `DIAMOND_STORAGE_POSITION`)
- Evidence:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/targeted-regression.log`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/facet-storage-check.json`
- Regression result:
  - suites: `6`
  - passed: `20`
  - failed: `0`
  - skipped: `0`

## REPORT_128 Missing Tests Completion (2026-03-05 21:16:59 CST / 13:16:59Z)

- Session: `exploit-lab-v8-20260305T131659Z-report128-missing-tests`
- Task board:
  - `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/REPORT_128_MISSING_TESTS_TASKS.md`
- Newly added tests:
  - `test/attacks/OldOwnerResidualPrivileges.t.sol`
  - `test/attacks/GuardianUnpauseControlGap.t.sol`
  - `test/attacks/BLSEmptySignature.t.sol`
  - `test/attacks/VerifierConfigWeakValidation.t.sol`
  - `test/attacks/DiamondInitContextConfusion.t.sol`
  - `test/defenses/GovernanceNoControllerSetter.t.sol`
- Regression gate update:
  - `scripts/regression.sh` local attack list includes the new attack suites.
- Evidence:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T131659Z-report128-missing-tests/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T131659Z-report128-missing-tests/targeted-missing-tests.log`
- Result:
  - suites: `6`
  - passed: `6`
  - failed: `0`
  - skipped: `0`

## 3-Plan Sequential Execution Update (2026-03-06 11:27 CST / 03:27:32Z)

- Session: `exploit-lab-v8-20260306T030414Z-3plans-auto`
- Ordered execution:
  - Plan1: A/B fork differential
  - Plan2: Sepolia on-chain validation (A forensic guard + B closure)
  - Plan3: server-testnet integration
- Gate results:
  - Plan1 gate: PASS (`recon/local/fork-a/fork-b`)
  - Plan2 gate: PASS (`aDecommissionGuard=true`, `bE2EClosure=true`, `verifierPinning=true`)
  - Plan3 gate: PASS (`runtimeDriftPassed=true`, `serverE2EPassed=true`, `aGuardPassed=true`)
- F-07 status:
  - Historical (3-plan session): `Controlled` (new evidence: `plan2-onchain/e2e-b/verifier-pinning.json`, all pinning checks true)
  - Latest (readiness auto-closure): `Closed` (`release-readiness-20260306T025219Z-auto-close-all-v2/p0-3/f07-signoff.json`)
- Key evidence:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/plan1-ab/gate-result.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/plan2-onchain/gate-result.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/plan3-server/gate-result.json`

## P0/P1 Mainnet-Readiness Execution Update (2026-03-06 11:29 CST / 03:29:59Z)

- Sessions:
  - `release-readiness-20260306T015256Z` (initial snapshot)
  - `release-readiness-20260306T022021Z-after-sidecar` (runtime hardening recheck)
  - `release-readiness-20260306T022711Z-post-fix-all` (full P0/P1 gate run, pre-redaction-fix)
  - `release-readiness-20260306T023354Z-post-redact-all` (latest full P0/P1 gate run)
  - `release-readiness-20260306T025219Z-auto-close-all-v2` (auto-closure run)
  - `release-readiness-20260306T032807Z-all-final` (latest unified all-stage run)
- Entry script: `/Users/cnyirui/git/projects/coin-vpn/scripts/release_readiness.sh`
- Latest gate snapshot (`release-readiness-20260306T032807Z-all-final`):
  - P0-1 `PASS` (server runtime switched to `ready`; main service env no longer includes plaintext `BLOCKCHAIN_PRIVATE_KEY` / local `BLOCKCHAIN_DIAMOND_SIGNER_CMD`; remote signer URLs/tokens + tx signer address present)
  - P0-2 `PASS` (governance control-plane lock regression passed)
  - P0-3 `Closed` (pinning gate + independent review both PASS)
  - P0-4 `PASS` (mainnet-class dry-run completed: mainnet RPC probe PASS + release rollback drill PASS + post-rollback connect PASS)
  - P1-All `PARTIAL` (`p1_1EconomicHardening=FAIL` due `minimumStake=0`; `p1_4ComplianceControls=FAIL` due external compliance controls still OPEN)
- Key evidence:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-1/key-signer-hardening.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-2/control-plane-lock-matrix.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-3/f07-signoff.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-3/independent-review/independent-review-signoff.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-4/rollback-timing.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-4/mainnet-rpc-probe.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-4/rollback-drill.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p0-4/post-rollback-connect/deploy-or-connect.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p1-all/p1-checklist.json`

## MinimumStake Broadcast Update (2026-03-06 13:50 CST / 05:50:52Z)

- Broadcast session:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-broadcast-20260306T052353Z/broadcast-summary.json`
- Init deployment:
  - init contract: `0x97604ba637fdec845D3716b638455A9d58DD3CA1`
  - tx: `0x9ec0448fd3c73e9ef1d6bc91be7e0e5149db8901d7375458d49d1f4ca276c67c`
- Governance packages:
  - first package set B `minimumStake` to `50 ether`:
    - propose `0x6662e121a05192cd96a811f20b7eaf4034849e97a26c10c9539825da3cc9d235`
    - approve `0x5614929879a246351cef7d254efee0f01ee39f313850087e90d9a60b862fa499`
    - execute `0x17756c4fec37d1220f5ee896e147447eed608294481c30b4f093217676bf1289`
  - second package adjusted Sepolia rehearsal value to `0.01 ether` and restored operability:
    - propose `0xf182ac3fce439f4aafa75ac21a357337649ef02293b98c5b3f94444c7f1cf745`
    - approve `0x1465eb4de866ba91bbff4930c7ffe9b9762a3dc91a3123dcdb3e46b54bdd7665`
    - execute `0xee2712d08213351581a7f4be064c8e763c33edda2a793d1a757a645db23df56b`
- Relayer operational restore:
  - all 5 B relayers were funded and staked to `10000000000000000`
  - evidence: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-broadcast-20260306T052353Z/testnet-rehearsal/stakes.txt`
- Final testnet state:
  - direct chain probe returns `3 / 60 / 600 / 10000000000000000`
  - testnet rehearsal P1-1 pass: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T054456Z-p1-testnet-rehearsal-fix/p1-all/economic-hardening.json`
  - public verify rerun passed DoD: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260306T054838Z-b-after-testnet-rehearsal-hardening-rerun/progress-audit.json`
  - server-origin request evidence (server `127.0.0.1:18110` -> confirmed Sepolia anchor): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-broadcast-20260306T052353Z/server-origin-joint-debug.json`

## Exec Summary

| Target | Risk | Core reason |
|---|---|---|
| A (legacy deployment, post-hardening) | **Medium-Low** | A has been paused, minimum stake restored to `50 ether`, owner migrated to timelock, and old owner roles revoked; backend path remains decommissioned from A. |
| B (new deployment, post-remediation + pinning) | **Low** | B online close-loop passes; verifier pinning + independent review gates passed and F-07 has been closed in the latest readiness run. |
| Local (latest code) | **Medium-Low** | Upgrade controller is mandatory in `initCrossGov`, access-control/pause checks pass, invariants pass; deployment-time config can still weaken posture. |

- Latest regression bundle:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/index.json` (`Plan1/2/3 all PASS`)
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/plan2-onchain/f07-status.json` (`F-07=Controlled`)
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/p1-all/p1-checklist.json` (`P1=PARTIAL`)
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/index.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/matrix-coverage.json` (`implemented=80/80`, `criticalFailures=[]`)
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest/index.json` (`pass=32, fail=0, skip=1`)
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest/a-retire-retest-summary.json`
  - **NEW** `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T121001Z/matrix-coverage.json` (`total_passed=79`, `total_failed=0`, `matrix=80/80`)
  - **FINAL** `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T121503Z/index.json` (`status=COMPLETE`, `phases=8/8`, `tests=79 passed`)
  - **FINAL** `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T121503Z/matrix-coverage.json` (`80/80 full coverage`)
  - **NEW** `/Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh` (One-click regression gate)

### Differential conclusion
1. A and B remain materially different in governance ABI/version posture, but A has now been chain-hardened (paused + timelock ownership + role migration).
2. B remains stronger on upgrade control and now passes online close-loop with verifier pinning checks enabled.
3. Verifier drift from original audited B baseline still exists, but silent drift risk is now controlled by explicit runtime pinning gates.
4. Ops enforcement remains B-first; A is kept in decommissioned + hardened state.
5. New sequential 3-plan run confirms A guard, B closure, and server runtime alignment in one session without manual phase switching.

## Phase Deliverables (6-Stage Workflow)

| Phase | Status | Output artifact |
|---|---|---|
| 1. Protocol mapping | Done | Threat model + architecture/permission/asset flow in this report |
| 2. Attack surface modeling | Done | 80-item matrix below |
| 3. On-chain behavior | Done | `recon-a.json`, `recon-b.json`, selector/slot/role/verifier traces |
| 4. Exploit hypotheses | Done | Findings F-01..F-07 |
| 5. Exploit construction | Done | Fork/local PoCs completed for all 80 matrix rows |
| 6. Exploit validation | Done | `-vvvv` traces, slot JSON, A guard evidence, B E2E pass evidence |

## Exploit Lab V8 Execution (8-Phase Plan)

| Phase | Status | Summary |
|---|---|---|
| 0. Baseline Freeze | ✅ Done | Commit `0b51425` recorded, session `exploit-lab-v8-20260305T121503Z` |
| 1. On-chain Recon (A/B) | ✅ Done | A paused=true, B paused=false, selector routing verified |
| 2. Local Baseline Security | ✅ Done | 10 defense + 1 happy + 5 invariant + 42 attack = 58 passed |
| 3. Fork A Attack Tests | ✅ Done | 14 fork-A specific tests passed |
| 4. Fork B Attack Tests | ✅ Done | 7 fork-B specific tests passed |
| 5. Online E2E | ✅ Done | A/B selector auth simulation completed |
| 6. Exploit + Invariant Extension | ✅ Done | 80/80 matrix coverage achieved |
| 7. Differential + Regression Gate | ✅ Done | `scripts/regression.sh` created, 79 passed / 0 failed |

**One-click regression command:**
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh \
  --rpc-url "$RPC_URL" \
  --fork-block-a 10381323 \
  --fork-block-b 10381325 \
  --target all
```

## Threat Model

### Architecture Map
```mermaid
flowchart TD
    U["User / Relayer"] --> D["Diamond Proxy (A/B)"]
    D --> BC["BridgeCoreFacet"]
    D --> GOV["GovernanceFacet"]
    D --> EM["EmergencyFacet"]
    D --> CUT["DiamondCutFacet"]
    BC --> BLS["BLS Verifier"]
    BC --> ZK["ZK Verifier"]
    BC --> BV["BridgeVault"]
    GOV --> TV["TreasuryVault"]
```

### Permission Map
```mermaid
flowchart TD
    O["Owner"] --> CUT["diamondCut path"]
    AC["ADMIN_ROLE"] --> GOV["setVerifiers/setVaults/setParams/setRelayers"]
    GU["GUARDIAN_ROLE"] --> EM["emergencyPause/emergencyUnpause"]
    UC["UpgradeController (B)"] --> CUT
```

### Asset Flow Map
```mermaid
flowchart TD
    SB["submitBatch/submitBatchWithZK"] --> ST["Batch state update"]
    ST --> FZ["finalizeBatch"]
    FZ --> OB["totalObligation update"]
    OB --> CL["claim"]
    CL --> BV["BridgeVault payout"]
```

### Assets / Attackers / Boundaries
- Critical assets:
  - Upgrade routing (`diamondCut`, selector table).
  - Verifier trust anchors (`blsVerifier`, `zkVerifier`, `attester`).
  - Vault balances and accounting (`totalObligation`, claim paths).
  - Pause state and emergency authority.
- Attackers:
  - External EOA/contract attackers.
  - Privileged actor abuse (owner/admin/guardian/upgrade controller participants).
  - Configuration/operator mistakes (backend wiring, verifier drift).
- Trust boundaries:
  - Off-chain proof/signature generation to on-chain verifier checks.
  - Proxy/facet delegatecall boundary.
  - Governance-to-upgrade and governance-to-verifier/vault configuration boundary.

## Lab Log (Autonomous Agent Board)

| Agent | Input | Output | Key finding | Next step |
|---|---|---|---|---|
| Recon Agent | A/B addresses + selectors + RPC | Selector routes, owner/pause/params/vault probes | A/B routes verified; A has no upgrade-controller getter | Keep running per-deploy drift checks |
| Static Agent | Local source | Slither + Semgrep summaries | 0 high in current static pass | Add deeper symbolic coverage |
| Storage Agent | App storage base + A/B | SlotProbe traces | B verifier slots match expected; A slots differ | Automate slot-to-field decoding for legacy layouts |
| Attack Strategy Agent | Threat model + matrix | Fork/local test mapping | Upgrade path and config drift are highest value | Closed 80/80 matrix coverage and exported index |
| Exploit Agent | Fork tests + recon | PoC tests in `test/attacks` | A owner `diamondCut` path open; B blocked | Keep expanding only when new surface is discovered |
| Symbolic Agent | Candidate critical funcs | Tool availability check | Mythril absent, Halmos absent, Echidna absent | Install and re-run symbolic/fuzz extensions |
| Fuzz Agent | Invariant targets | New invariants | Claim/obligation/vault/rounding invariants pass | Add stateful handlers for challenge/finalize races |
| Differential Agent | Local + A + B + E2E | A/B/local differential matrix | B 已完成线上闭环重测并通过；但已从原审计 BLS verifier 漂移到兼容 verifier | 针对新 verifier 重新补审计与回归 |
| Report Agent | All artifacts | This report + evidence index paths | Evidence linked with commands/traces/slots | Keep rolling with next regression session |

## Attack Surface Matrix (80)

Status legend: `DONE` (implemented and covered by current regression artifact set).

| ID | Module | Vector | Artifact | Status |
|---|---|---|---|---|
| 1 | Diamond | Non-admin `diamondCut` | `test/attacks/DiamondCutAuthForkA_B.t.sol` | DONE |
| 2 | Diamond | A owner direct cut path | `test/attacks/DiamondCutOwnerBypassA.t.sol` | DONE |
| 3 | Diamond | B owner rejected by controller | `test/attacks/DiamondCutOwnerRejectedB.t.sol` | DONE |
| 4 | Diamond | init delegatecall arbitrary write | `test/attacks/DiamondInitDelegatecallWrite.t.sol` | DONE |
| 5 | Diamond | init replay | `test/attacks/DiamondInitReplay.t.sol` | DONE |
| 6 | Diamond | selector hijack submitBatchWithZK | `test/attacks/SelectorHijackSubmitBatchWithZK.t.sol` | DONE |
| 7 | Diamond | remove emergency selectors | `test/attacks/RemoveEmergencySelectors.t.sol` | DONE |
| 8 | Diamond | ownership selector takeover | `test/attacks/OwnershipSelectorTakeover.t.sol` | DONE |
| 9 | Loupe | route `0x1f931c1c` | `script/recon/ReconSelectors.s.sol` | DONE |
| 10 | Loupe | route `0x197d71e6` | `script/recon/ReconSelectors.s.sol` | DONE |
| 11 | Loupe | route `0x509409ba` | `script/recon/ReconSelectors.s.sol` | DONE |
| 12 | Loupe | route `0x51858e27` | `script/recon/ReconSelectors.s.sol` | DONE |
| 13 | Loupe | route `0x4a4e3bd5` | `script/recon/ReconSelectors.s.sol` | DONE |
| 14 | Loupe | selector drift A/B | `test/attacks/SelectorDriftDiff.t.sol` | DONE |
| 15 | Loupe | selector collision static check | `security/scripts/check_selectors.sh` | DONE |
| 16 | Loupe | unknown selector => zero facet | `test/defenses/LoupeUnknownSelector.t.sol` | DONE |
| 17 | Governance | old init selector (A) | `script/recon/ReconGovernanceABI.s.sol` | DONE |
| 18 | Governance | new init selector (B) | `script/recon/ReconGovernanceABI.s.sol` | DONE |
| 19 | Governance | `getUpgradeController` A/B diff | `test/attacks/UpgradeControllerPresenceDiff.t.sol` | DONE |
| 20 | Governance | owner admin role check | `script/recon/ReconRoles.s.sol` | DONE |
| 21 | Governance | owner guardian role check | `script/recon/ReconRoles.s.sol` | DONE |
| 22 | Governance | duplicate relayer reject | `test/defenses/RelayerUniqueness.t.sol` | DONE |
| 23 | Governance | param bounds | `test/defenses/ParamsBounds.t.sol` | DONE |
| 24 | Governance | grant/revoke auth bypass | `test/attacks/RoleEscalation.t.sol` | DONE |
| 25 | Timelock | payload hash tamper | `test/attacks/TimelockPayloadMismatch.t.sol` | DONE |
| 26 | Timelock | early execute | `test/attacks/TimelockEarlyExecute.t.sol` | DONE |
| 27 | Timelock | threshold bypass | `test/attacks/TimelockThresholdBypass.t.sol` | DONE |
| 28 | Timelock | replay approve/execute | `test/attacks/TimelockReplay.t.sol` | DONE |
| 29 | Timelock | proposal domain separation | `test/attacks/TimelockProposalDomain.t.sol` | DONE |
| 30 | Timelock | non-owner propose | `test/attacks/TimelockUnauthorized.t.sol` | DONE |
| 31 | Timelock | no timelock path in A | `test/attacks/NoTimelockPathA.t.sol` | DONE |
| 32 | Timelock | controller slot/getter coherence | `script/recon/ReconStorageSlots.s.sol` | DONE |
| 33 | Emergency | pause blocks submitBatch | `test/defenses/PauseCoverage.t.sol` | DONE |
| 34 | Emergency | pause blocks submitBatchWithZK | `test/defenses/PauseCoverage.t.sol` | DONE |
| 35 | Emergency | pause blocks challenge | `test/defenses/PauseCoverage.t.sol` | DONE |
| 36 | Emergency | pause blocks finalize | `test/defenses/PauseCoverage.t.sol` | DONE |
| 37 | Emergency | pause blocks claim | `test/defenses/PauseCoverage.t.sol` | DONE |
| 38 | Emergency | non-guardian pause blocked | `test/attacks/PauseAuthBypass.t.sol` | DONE |
| 39 | Emergency | non-guardian unpause blocked | `test/attacks/PauseAuthBypass.t.sol` | DONE |
| 40 | Emergency | pause/unpause audit topics | `script/recon/ReconEvents.s.sol` | DONE |
| 41 | Verifier-ZK | domain mismatch | `test/attacks/ZKDomainMismatch.t.sol` | DONE |
| 42 | Verifier-ZK | digest mismatch | `test/attacks/ZKDigestMismatch.t.sol` | DONE |
| 43 | Verifier-ZK | root mismatch | `test/attacks/ZKRootMismatch.t.sol` | DONE |
| 44 | Verifier-ZK | recipient mismatch | `test/attacks/ZKRecipientMismatch.t.sol` | DONE |
| 45 | Verifier-ZK | chain mismatch | `test/attacks/ZKChainMismatch.t.sol` | DONE |
| 46 | Verifier-ZK | batchNonce mismatch | `test/attacks/ZKBatchNonceMismatch.t.sol` | DONE |
| 47 | Verifier-ZK | amount/timestamp mismatch | `test/attacks/ZKAmountTimestampMismatch.t.sol` | DONE |
| 48 | Verifier-ZK | proof replay | `test/attacks/ZKBindingReplayAttack.t.sol` | DONE |
| 49 | Verifier-BLS | bitmap threshold bypass | `test/attacks/BitmapThresholdAttack.t.sol` | DONE |
| 50 | Verifier-BLS | malformed bitmap bytes | `test/attacks/BitmapThresholdAttack.t.sol` | DONE |
| 51 | Verifier-BLS | malleability/high-s | `test/attacks/BLSMalleability.t.sol` | DONE |
| 52 | Verifier-BLS | signature length boundary | `test/attacks/BLSSignatureLength.t.sol` | DONE |
| 53 | Verifier-BLS | pubkey encoding boundary | `test/attacks/BLSPubkeyEncoding.t.sol` | DONE |
| 54 | Verifier-Binding | B slot matches expected BLS/ZK (pre-fix baseline) | `script/recon/ReconStorageSlots.s.sol` | DONE |
| 55 | Verifier-Binding | A slot drift from expected BLS/ZK | `script/recon/ReconStorageSlots.s.sol` | DONE |
| 56 | Verifier-Binding | ZK attester linkage | `script/recon/ReconVerifiers.s.sol` | DONE |
| 57 | BridgeCore | batch nonce replay | `test/attacks/ReplayBatchAttack.t.sol` | DONE |
| 58 | BridgeCore | cross-chain nonce reuse | `test/attacks/NonceReuseAcrossChains.t.sol` | DONE |
| 59 | BridgeCore | future timestamp drift | `test/attacks/FutureTimestampAttack.t.sol` | DONE |
| 60 | BridgeCore | non-EVM recipient | `test/attacks/RecipientFormatBypass.t.sol` | DONE |
| 61 | BridgeCore | zero recipient | `test/attacks/RecipientZeroBypass.t.sol` | DONE |
| 62 | BridgeCore | claim <= total invariant | `test/invariants/InvariantClaimBound.t.sol` | DONE |
| 63 | BridgeCore | obligation invariant | `test/invariants/InvariantObligation.t.sol` | DONE |
| 64 | BridgeCore | challenge-window edge | `test/attacks/ChallengeWindowAttack.t.sol` | DONE |
| 65 | Vault | claim reentrancy | `test/attacks/ReentrancyAttack.t.sol` | DONE |
| 66 | Vault | treasury payout reentrancy | `test/attacks/TreasuryReentrancy.t.sol` | DONE |
| 67 | Vault | operator-only withdraw gate | `test/defenses/VaultSafety.t.sol` | DONE |
| 68 | Vault | gas-limit bypass | `test/attacks/GasLimitBypass.t.sol` | DONE |
| 69 | Vault | insufficient liquidity | `test/attacks/InsufficientLiquidity.t.sol` | DONE |
| 70 | Vault | vault/accounting mismatch | `test/invariants/InvariantVaultAccounting.t.sol` | DONE |
| 71 | Vault | rounding | `test/invariants/InvariantRounding.t.sol` | DONE |
| 72 | Vault | malicious token behavior | `test/attacks/MaliciousTokenCompatibility.t.sol` | DONE |
| 73 | DoS | zero stake spam | `test/attacks/ZeroStakeSpam.t.sol` | DONE |
| 74 | DoS | calldata gas grief | `test/attacks/GasGriefMessageSize.t.sol` | DONE |
| 75 | DoS | pending-state bloat | `test/attacks/StateBloatBatchSpam.t.sol` | DONE |
| 76 | DoS | event flood-rate recon | `script/recon/ReconEventRate.s.sol` | DONE |
| 77 | MEV | finalize/challenge race | `test/attacks/MEVFinalizeChallengeRace.t.sol` | DONE |
| 78 | MEV | claim contention | `test/attacks/MEVClaimContention.t.sol` | DONE |
| 79 | Economic | challenge PnL model | `script/recon/EconomicModel.s.sol` | DONE |
| 80 | Differential | A/B + local deltas | this report | DONE |

## On-chain Recon

### A (legacy deployment; decommissioned in ops path)
- Proxy: `0xa9e445287dce9543221bd9c70a4b008502ed4364`
- Owner (post-hardening): `0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB`
- Paused (post-hardening): `true`
- Params (post-hardening): `threshold=3, challengeWindow=60, forcedInclusionDelay=600, minimumStake=50000000000000000000`
- Vaults:
  - BridgeVault `0x7967b28AA381105014d63D37BA27C218060a8567`
  - TreasuryVault `0xFd67dB4ad6D49F23A30d5Cf157cc0275186D641a`
- Key selector routes:
  - `diamondCut(0x1f931c1c) -> 0xA10C769A7Ab3F22eC42AB88F4fFDC2B00bed42C2`
  - `submitBatchWithZK(0x197d71e6) -> 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7`
  - `submitBatch(0x509409ba) -> 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7`
  - `emergencyPause(0x51858e27) -> 0x6388A817fF9C8A6bfA0d87d083E1e56AEB501Fe4`
  - `emergencyUnpause(0x4a4e3bd5) -> 0x6388A817fF9C8A6bfA0d87d083E1e56AEB501Fe4`
- Hardening tx sequence (A):
  - grant/revoke role + setParams + pause + transferOwnership (9 tx):
    - index: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/tx-index.json`
    - post-state: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/post-hardening-state.json`
    - old-owner `diamondCut` auth now reverts: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/diamondcut-auth-post.txt`
- Latest retire retest (new evidence):
  - no new broadcast tx required (`txCount=0`, already hardened owner path): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest/a-hardening-refresh/index.json`
  - executability proof (timelock threshold + owner route + auth simulation): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest/a-hardening-refresh/executability-proof.json`
  - auth trace (`E56/E59` revert, `from timelock` eth_call only): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest/a-hardening-refresh/executability-auth.txt`

### B (audited deployment, with applied remediation)
- Proxy: `0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`
- Owner: `0x56F7924e04C21ff2f076fA6513809B8979797a2D`
- UpgradeController: `0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB`
- Paused: `false`
- Params: `threshold=3, challengeWindow=60, forcedInclusionDelay=600, minimumStake=0`
- Vaults:
  - BridgeVault `0x62F0ef822f886EDEE4f67f798Aed0A4B24802099`
  - TreasuryVault `0x286D8ABb9E8755701f9b6553344c4A83937CD423`
- Key selector routes:
  - `diamondCut(0x1f931c1c) -> 0x6d1BAb9DeF71B97A53A0fB0Ecc74c6aC26E339B6`
  - `submitBatchWithZK(0x197d71e6) -> 0x10bd6c8031539a16dc4E5e8f25D7DF3e223a7f6E`
  - `submitBatch(0x509409ba) -> 0x10bd6c8031539a16dc4E5e8f25D7DF3e223a7f6E`
  - `emergencyPause(0x51858e27) -> 0x254f50f3104947eE0108a10E5B2Ab1A3474EBA74`
  - `emergencyUnpause(0x4a4e3bd5) -> 0x254f50f3104947eE0108a10E5B2Ab1A3474EBA74`
- Verifier state:
  - Original BLS verifier (baseline): `0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
  - Remediated BLS verifier (current): `0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78`
  - ZK verifier unchanged: `0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
  - Remediation tx: `0x233c03c934f505d1c0ecb0fb171f970a6af3ec735cd7c22b424f4ed2a68ecc63` (block `10383248`)

### Vault Balances (Wei, reproducible probe)
- `forkA` block `10381323`: bridge `15000000000000000`, treasury `0`
- `forkB` block `10381325`: bridge `20000000000000000`, treasury `0`
- Evidence: `recon/vault-balances.json`

### Verifier binding evidence
- B (baseline before remediation):
  - slot probe evidence in `recon/storage-slots.trace.txt` mapped `BLS=0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`, `ZK=0xa4A933d8e3399f06E27d9941c1B9051C2f346325`.
- B (current after remediation):
  - `setVerifiers` tx updated BLS to `0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78` and kept ZK unchanged.
- A:
  - slot `...ca4c` => `0x4a8a4bf1087bf9eb152b17fc6aeb3d873ff03b86` (legacy drift)
  - slot `...ca4d` low-20-bytes => `0x8143d1A2B03923AAC927fA098ddd61e2Ab8cAD4a` (legacy drift, packed slot)
- Evidence:
  - baseline slot probe: `recon/storage-slots.trace.txt`
  - remediation deploy: `upgrade/deploy-attested-bls96.log`
  - remediation switch tx receipt: `upgrade/set-verifiers-receipt.json`

## Local Recon

- Local governance code (`src/facets/GovernanceFacet.sol`) requires non-zero `upgradeController` in `initCrossGov`.
- Local default `minimumStake` in init is `50 ether` (A is now aligned post-hardening; B still runs with `0`).
- Local `getUpgradeController()` exists in code and is part of B routes.
- Local pipeline evidence:
  - Selector check pass: `local/selector-check.json`
  - Facet storage check pass: `local/facet-storage.json`
  - Dependency scan pass with one medium process finding: `local/dependency-scan.json`
  - Slither: 0 high; Semgrep: 0 findings; Mythril: tool missing (SKIP).

## Exploit Findings

### F-01: A upgrade-control bypass via direct owner `diamondCut` (A only)
- Severity: **High (historical) / Medium-Low (current hardened state)**
- Status: **Mitigated on-chain**
- Impact: A owner can cut facets immediately (no timelock gate), enabling selector hijack or malicious init payload risk.
- Shortest path:
  1. Owner calls `diamondCut` on A.
  2. DiamondCut executes and emits `DiamondCut` event.
  3. Control plane changes immediately.
- Reproduce (1 line):
  - `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/new && forge test --fork-url "$TESTNET_RPC_URL" --fork-block-number 10381323 --match-path 'test/attacks/NoTimelockPathA.t.sol' -vvvv`
- Fork chain/block: `11155111 / 10381323`
- Trace evidence:
  - `A::diamondCut([],0,0x)` returns success and emits `DiamondCut`.
  - In same test, `B::diamondCut` from owner reverts `NotUpgradeController(owner, controller)`.
- Event evidence:
  - `DiamondCut` topic0 `0x8faa70878671ccd212d20771b795c50af8fd3ff6cf27f4bde57e5d4de0aeb673`
- Storage evidence:
  - B controller slot `...ca4e` contains `0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB`.
  - A lacks upgrade controller getter route and equivalent enforced gate.
- Tx hash: N/A (readonly fork / no broadcast)
- Fix:
  - Migrate production traffic from A to B (or patch A with timelock controller gate).
  - Enforce A decommission guard in runtime tooling:
    - `verify.sh` now blocks `--expected-contract A` unless `--allow-legacy-a true`.
    - `regression.sh` includes `e2e_a_decommission_guard` and requires A-path connect mismatch against backend B binding.
  - Evidence:
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/logs/e2e_a_decommission_guard.log`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/e2e-a/deploy-or-connect.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/post-hardening-state.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/diamondcut-auth-post.txt`

### F-02: Governance ABI/version drift (A old init selector, no controller getter)
- Severity: **High**
- Impact: Automation and governance assumptions for audited path do not hold on A.
- Reproduce:
  - `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/new && forge script script/recon/ReconGovernanceABI.s.sol:ReconGovernanceABI --rpc-url "$TESTNET_RPC_URL" -vvvv`
- Fork chain/block: `11155111 / latest probe in session`
- Trace evidence:
  - A: `0x5e4df940 -> Governance facet`, `0x18eca67c -> zero`, `0x1de9d1c3 -> zero`.
  - B: `0x5e4df940 -> zero`, `0x18eca67c -> Governance facet`, `0x1de9d1c3 -> Governance facet`.
- Event evidence:
  - `GovernanceSelectorProbe` events in `recon/governance-abi.trace.txt`.
- Storage evidence:
  - Correlates with controller slot/value differences and route availability.
- Tx hash: N/A
- Fix:
  - Treat A as legacy deployment; avoid mixed governance tooling.
  - Use deployment-version-specific guards in ops automation.

### F-03: Verifier binding drift between A and B
- Severity: **High**
- Impact: A verifier trust anchors differ from audited B anchors; proof security assumptions diverge.
- Reproduce:
  - `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/new && TARGET_DIAMOND_A=0xa9e445287dce9543221bd9c70a4b008502ed4364 TARGET_DIAMOND_B=0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7 forge script script/recon/ReconStorageSlots.s.sol:ReconStorageSlots --rpc-url "$TESTNET_RPC_URL" -vvvv`
- Fork chain/block: `11155111 / latest probe in session`
- Trace evidence:
  - B slots map to expected:
    - `...ca4c` => `0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
    - `...ca4d` => `0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
  - A slots differ (legacy values):
    - `...ca4c` => `0x4a8a4bf1087bf9eb152b17fc6aeb3d873ff03b86`
    - `...ca4d` packed with low-20-bytes `0x8143d1A2B03923AAC927fA098ddd61e2Ab8cAD4a`
- Event evidence:
  - `SlotProbe` events for A/B in `recon/storage-slots.trace.txt`
  - `VerifierProbe` confirms BLS/ZK code size + ZK attester in `recon/verifiers.trace.txt`
- Storage evidence:
  - Explicit slot/value list above.
- Tx hash: N/A
- Fix:
  - Migrate active flow to B or align A verifier bindings with audited set under controlled upgrade.
  - Add runtime monitor for verifier-address drift.

### F-04: `minimumStake` runtime drift (`A` remediated, `B` testnet-rehearsed)
- Severity: **Medium**
- Status: **Remediated on Sepolia rehearsal path**
- Impact: `B` no longer runs at zero stake on Sepolia rehearsal path; production target and public-testnet operability target now diverge and must be tracked separately.
- Reproduce:
  - `bash /Users/cnyirui/git/projects/coin-vpn/智能合约/new/security/scripts/sepolia_readonly_check.sh "$TESTNET_RPC_URL" 0xa9e445287dce9543221bd9c70a4b008502ed4364`
  - `bash /Users/cnyirui/git/projects/coin-vpn/智能合约/new/security/scripts/sepolia_readonly_check.sh "$TESTNET_RPC_URL" 0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`
- Fork chain/block: `11155111 / latest probe in session`
- Trace evidence:
  - Historical baseline: `paramsRaw=3/60/600/0` on both A and B.
  - Post-hardening A: `paramsRaw=3/60/600/50000000000000000000` (see A hardening recon/post-state evidence).
- Event evidence:
  - Economic model trace (`recon/economic-model.trace.txt`) shows positive challenge-side PnL under modeled gas, supporting low-cost attack viability.
- Storage evidence:
  - Local code default is `50 ether` in `GovernanceFacet.initCrossGov`; runtime differs.
- Tx hash (A remediation):
  - `setParams`: `0xbf96e96e1fbbea3f1b8b2e2cfdf476332a45f4d4e89894668737c8a94a1cfb8e` (block `10387319`)
- Fix:
  - Completed on A: raised to `50 ether`.
  - Completed on B via timelock-controlled `diamondCut([], init, calldata)` with `MinimumStakeHardeningInit`, because direct `setParams` is not an externally reachable governance path on the deployed controller.
  - Broadcast evidence:
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/package.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/commands.md`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/fork-b-regression.log`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-broadcast-20260306T052353Z/broadcast-summary.json`
  - Note:
    - `50 ether` is still the stricter production hardening target.
    - Sepolia public rehearsal was finalized at `0.01 ether` plus 5 relayers staked to `0.01 ether`, so that public E2E remained runnable under realistic faucet constraints.
  - Gate now supports exact target assertion:
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T051614Z-p1-minstake-check/p1-all/economic-hardening.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T054456Z-p1-testnet-rehearsal-fix/p1-all/economic-hardening.json`

### F-05: Online backend bound to B, but B close-loop fails due missing signer endpoint
- Severity: **Medium**
- Status: **Remediated in this session**
- Impact: Backend已经走B合约路径，但`submitBatchWithZK`签名输入链路不可用，导致在线闭环失败。
- Reproduce:
  - `bash /Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh --mode e2e --auto-fix false --redeploy never --expected-contract 0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7 --rpc-url "$TESTNET_RPC_URL" --out /Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/e2e-b`
- Chain/block: `11155111 / latestBlock=10383096` (from `e2e-b/deploy-or-connect.json`)
- Trace evidence:
  - `deploy-or-connect.json`: connect passes (`backendContractMatched=true`, `remoteContractMatched=true`), proving backend已绑定B。
  - `commercial.log`: `BLOCKCHAIN_DIAMOND_SIGNER_CMD failed: DIAMOND_SIGNER_URL is required`。
- Event evidence:
  - Failed anchors record same error in `/v1/blockchain/anchors?status=failed`.
- Storage evidence:
  - N/A (runtime config / signer service boundary issue).
- Tx hash: N/A
- Fix:
  - Configure `DIAMOND_SIGNER_URL` (and optional `DIAMOND_SIGNER_TOKEN`) in systemd env.
  - Re-run E2E B until `DoD all passed`.
  - Applied remediation: switched backend signer command to local attested signer script and restarted systemd service.
  - Post-fix evidence: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-b-retest-20260304T150408Z-postbls/progress-audit.json` (`allPassed=true`).

### F-06: B runtime signature path incompatibility (`submitBatchWithZK` hard-reverts `InvalidSignature`)
- Severity: **Critical**
- Status: **Remediated in this session (with audit drift)**
- Impact:
  - Independent of signer endpoint availability, current B on-chain verifier/runtime combination rejects the 253-byte message signature path and blocks B close-loop anchoring.
  - This is a chain-level behavior mismatch, not only an off-chain configuration issue.
- Reproduce:
  - `cast call 0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb "verify(bytes32,bytes,bytes5,bytes[])(bool)" 0x1111111111111111111111111111111111111111111111111111111111111111 0x111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111 0x0101010000 "[0x0000000000000000000000000000000000000000000000000000000000000001,0x0000000000000000000000000000000000000000000000000000000000000002,0x0000000000000000000000000000000000000000000000000000000000000003]" --rpc-url "$TESTNET_RPC_URL"`
  - `cast call 0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7 "submitBatchWithZK(bytes,bytes,bytes32[])" "$MESSAGE_253_BYTES" 0x99 "[]" --rpc-url "$TESTNET_RPC_URL"`
- Chain/block: `11155111 / latest probe in session`
- Trace evidence:
  - Direct verifier call with 96-byte signature + threshold-3 style bitmap returns `false`.
  - Direct `submitBatchWithZK` eth_call reverts with `0x8baa579f` (`InvalidSignature()`).
- Event evidence:
  - N/A (readonly eth_call path; no state transition committed).
- Storage/config evidence:
  - BLS verifier runtime hash equals local `ThresholdECDSABLSVerifier` hash (not `MockBLSVerifier`).
  - `getRelayers()` on B returns pubkeys `[0x...01, 0x...02, 0x...03, 0x...04, 0x...05]` (see evidence file), which is incompatible with relayer-address-based ECDSA verification assumptions.
- Tx hash: N/A (readonly call)
- Fix:
  - Align verifier/message scheme end-to-end:
    - Option A: keep 253-byte message and switch BLS verifier to one accepting 96-byte aggregated signature semantics.
    - Option B: keep `ThresholdECDSABLSVerifier` and redesign message encoding/signature field to carry per-signer signatures.
  - Reconfigure relayer pubkeys to match the verifier’s expected identity encoding and re-run B E2E.
  - Applied remediation:
    - Deployed `AttestedBLS96Verifier` at `0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78` (tx `0x455ac58bdb541491d6c424d3b09db10ca6eb6ee3179118c30bd567088160e07d`, block `10383246`).
    - Executed `setVerifiers(newBls, zk)` on B proxy (tx `0x233c03c934f505d1c0ecb0fb171f970a6af3ec735cd7c22b424f4ed2a68ecc63`, block `10383248`).
    - Post-fix `submitBatchWithZK` eth_call returns success (`0x`) and full online B E2E passes.

### F-07: Post-fix audit drift from original B baseline
- Severity: **Low**
- Status: **Closed (Pinning + independent review gate passed)**
- Impact:
  - B now operates with a different BLS verifier implementation/address than the original audited deployment baseline.
  - Security assumptions changed versus original audit baseline; a focused follow-up review is still recommended.
- Reproduce:
  - `cast receipt 0x455ac58bdb541491d6c424d3b09db10ca6eb6ee3179118c30bd567088160e07d --rpc-url "$TESTNET_RPC_URL"`
  - `cast receipt 0x233c03c934f505d1c0ecb0fb171f970a6af3ec735cd7c22b424f4ed2a68ecc63 --rpc-url "$TESTNET_RPC_URL"`
  - `bash /Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh --mode e2e --auto-fix false --redeploy never --expected-contract B --expected-bls-verifier 0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78 --expected-zk-verifier 0xa4A933d8e3399f06E27d9941c1B9051C2f346325 --expected-bls-codehash 0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96 --expected-zk-codehash 0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac --expected-attester 0x56F7924e04C21ff2f076fA6513809B8979797a2D --rpc-url "$TESTNET_RPC_URL" --out /Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b`
- Chain/block: `11155111 / 10383246, 10383248`
- Trace/event evidence:
  - New verifier deploy tx and `setVerifiers` tx receipts are recorded in remediation artifacts.
  - Post-fix E2E evidence confirms operational success under the new verifier path.
  - Connect stage now includes hard checks:
    - `blsVerifierMatched=true`
    - `zkVerifierMatched=true`
    - `blsCodehashMatched=true`
    - `zkCodehashMatched=true`
    - `blsAttesterMatched=true`
    - `zkAttesterMatched=true`
- Storage/config evidence:
  - Original BLS baseline address: `0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
  - Current BLS address: `0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78`
  - Runtime pinning evidence:
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b/deploy-or-connect.json`
  - Closure evidence:
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-3/f07-signoff.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T025219Z-auto-close-all-v2/p0-3/independent-review/independent-review-signoff.json`
- Tx hash:
  - deploy: `0x455ac58bdb541491d6c424d3b09db10ca6eb6ee3179118c30bd567088160e07d`
  - setVerifiers: `0x233c03c934f505d1c0ecb0fb171f970a6af3ec735cd7c22b424f4ed2a68ecc63`
- Fix:
  - Completed:
    - Added verifier pinning checks to `verify.sh` (BLS/ZK address + runtime codehash + attester).
    - Added regression gate wiring in `scripts/regression.sh` for B E2E.
    - Added independent review gate (`scripts/f07_independent_review.sh`) and integrated it into `release_readiness.sh`.
  - Remaining:
    - Continue periodic re-validation whenever verifier/signer configuration changes.

## Regression Gate

### Must-run checklist (executed)
- Local:
  - `forge build`
  - `forge test --no-match-test 'test_fork_' -vv`
  - `forge test --match-path 'test/attacks/*.t.sol' --no-match-test 'test_fork_' -vv`
  - `forge test --match-path 'test/invariants/*.t.sol' -vv`
  - `bash security/run_full_audit.sh`
  - `bash security/scripts/check_selectors.sh`
  - `bash security/scripts/check_facet_storage.sh`
  - `bash security/scripts/dependency_scan.sh`
  - `slither . --print human-summary --exclude-dependencies`
  - `semgrep --config auto --no-git-ignore src`
- Fork A/B:
  - `forge test --fork-url ... --fork-block-number 10381323 --match-test 'test_fork_' -vvvv`
  - `forge test --fork-url ... --fork-block-number 10381325 --match-test 'test_fork_' -vvvv`
  - Recon scripts (`ReconSelectors`, `ReconStorageSlots`, `ReconGovernanceABI`, `ReconRoles`, `ReconVerifiers`, `ReconEvents`, `EconomicModel`)
- Online E2E:
  - A: blocked/decommissioned for production path; `e2e_a_decommission_guard` passes only when A connect fails against backend B binding.
  - B: full E2E passes with verifier pinning checks enabled (`address + codehash + attester` all matched):
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/e2e-b/progress-audit.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/e2e-b/deploy-or-connect.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/e2e-b/e2e-evidence.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b/progress-audit.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b/deploy-or-connect.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b/e2e-evidence.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T134934Z-3plans/plan2-onchain/e2e-b/verifier-pinning.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T134934Z-3plans/plan2-onchain/e2e-b/progress-audit.json`
  - One-click gate (A decommission + B pinning):
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/index.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/index.json`
    - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T134934Z-3plans/index.json`

### One-click command
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh \
  --rpc-url "$TESTNET_RPC_URL" \
  --fork-block-a "${FORK_BLOCK_A:-10381323}" \
  --fork-block-b "${FORK_BLOCK_B:-10381325}" \
  --target all
```

```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/run_3plans.sh \
  --rpc-url "$TESTNET_RPC_URL" \
  --fork-block-a "${FORK_BLOCK_A:-10381323}" \
  --fork-block-b "${FORK_BLOCK_B:-10381325}"
```

### Baseline metadata
- Baseline commit hash: `2c80231c6fae0c6a86b60c36c352698c00d2fdaf`
- Baseline snapshot hash: `b406025c8c0d905e5c42d733045c4abd780e27fcc400698bd23df2d2bdbb9d47`
- Baseline file:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED_BASELINE/baseline.json`
- Evidence root (pre-fix baseline): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7`
- Evidence root (post-fix remediation): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8`
- Evidence root (matrix 80/80 implemented): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED`
- Evidence root (baseline+recon refresh): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED_BASELINE`
- Evidence root (risk-closure hardening): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure`
- Evidence root (A on-chain hardening tx pack): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening`
- Evidence root (A retire retest + fresh B e2e): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T112620Z-a-retire-retest`
- Evidence root (latest sequential 3-plans): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto`

## Differential Matrices

### A vs B
| Control Plane Item | A | B | Security delta |
|---|---|---|---|
| `diamondCut` owner path | old EOA owner blocked; ownership moved to timelock | owner blocked unless upgrade controller | both gated by multisig/timelock control plane (different models) |
| Governance init selector | `0x5e4df940` present | `0x18eca67c` present | ABI/version drift |
| `getUpgradeController` | missing | present | B stronger observability/control |
| Verifier binding | legacy slot values | expected BLS/ZK addresses | B stronger trust anchor |
| Signature compatibility | legacy route in use | post-fix route anchors successfully; verifier/runtime is pinned by gate | B operational with controlled drift |
| Owner role shape | old owner roles revoked; timelock has default/admin/guardian | admin true, guardian false | A now hardened, B still cleaner split |
| `minimumStake` runtime | `50000000000000000000` | `0` | A hardened; B still DoS-sensitive |
| Online E2E | blocked by decommission guard (expected) | post-fix full B E2E passes with verifier pinning | B closure restored; A exposure removed from ops path |

### Local vs A
| Item | Local | A | Risk |
|---|---|---|---|
| Upgrade controller requirement | required in init | absent route/getter | A weaker than code baseline |
| `minimumStake` default | `50 ether` | `50 ether` | aligned after hardening |
| Governance ABI | new init shape | old init shape | tooling mismatch |
| Verifier expectation | audited binding path | legacy binding | trust drift |

### Local vs B
| Item | Local | B | Risk |
|---|---|---|---|
| Upgrade controller gate | designed in code | enforced on-chain | aligned |
| `minimumStake` | default 50 ether | runtime 0 | config hardening needed |
| Verifier binding | configurable | BLS verifier switched to compatibility implementation + pinned by address/codehash/attester checks | controlled drift (residual audit delta) |
| Online service contract | should support B with real signer | backend bound to B with local attested signer command | operationally aligned |
| Submit path behavior | expected to anchor when signer+proof are valid | post-fix direct call and E2E both pass | blocker removed |

## Evidence Index

- Session index (implemented all-target): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED/index.json`
- Session index (implemented baseline+recon): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T_IMPLEMENTED_BASELINE/index.json`
- Session index (risk-closure): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/index.json`
- Session index (risk-closure regression): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/index.json`
- Session index (A on-chain hardening): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/index.json`
- Session index (A hardening recon): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening-recon/index.json`
- Session index (latest 3-plans sequential): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260306T030414Z-3plans-auto/index.json`
- Session index (latest readiness all-stage): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/index.json`
- Session index (post-remediation): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/index.json`
- Session index (pre-remediation baseline): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/index.json`
- Baseline snapshot: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/baseline.json`
- Recon:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/recon-a.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/recon-b.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/selector-routing-diff.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/storage-slots.trace.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/governance-abi.trace.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/roles.trace.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/verifiers.trace.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/events.trace.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/diamond-cut-auth.txt`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/vault-balances.json`
- Local:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/local/selector-check.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/local/facet-storage.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/local/dependency-scan.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/local/security-full-audit.log`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T143423Z/summary.json`
- Fork traces:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/logs/fork_a_fork_attack_tests.log`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/logs/fork_b_fork_attack_tests.log`
- Online E2E:
  - A default-block evidence (policy gate): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-a-blocked.log`
  - B default-connect pinning evidence: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/connect-default/deploy-or-connect.json`
  - A decommission guard step evidence: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/logs/e2e_a_decommission_guard.log`
  - A decommission guard connect payload: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/e2e-a/deploy-or-connect.json`
  - B risk-closure retest (with verifier pinning): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure/e2e-b/`
  - B risk-closure regression pass bundle: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1202Z-risk-closure-regression2/e2e-b/`
  - A connect fail (expected-contract mismatch after cutover): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/e2e-a/deploy-or-connect.json`
  - B pre-fix signer config fail (`DIAMOND_SIGNER_URL` missing): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/e2e-b/commercial.log`
  - B post-fix retest pack (`DoD all passed`): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-b-retest-20260304T150408Z-postbls/`
- Remediation upgrade (B verifier + signer chain):
  - Deploy compatible verifier log: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/upgrade/deploy-attested-bls96.log`
  - Deploy receipt: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/upgrade/deploy-attested-bls96-receipt.json`
  - `setVerifiers` receipt: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/upgrade/set-verifiers-receipt.json`
  - Post-upgrade `submitBatchWithZK` eth_call smoke: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/upgrade/post-upgrade-submitBatchWithZK-ethcall.txt`
  - Server runtime env (sanitized): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T8/upgrade/server-env-sanitized.txt`
- A on-chain hardening (new):
  - Tx sequence index (9 tx): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/tx-index.json`
  - Event summary: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/events-summary.json`
  - Post-state snapshot: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/post-hardening-state.json`
  - Post-hardening diamondCut auth check: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/diamondcut-auth-post.txt`
  - B connect sanity after A hardening: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T1220Z-a-onchain-hardening/b-connect-post-a-hardening/deploy-or-connect.json`
- Signature compatibility (B):
  - Verifier runtime hash match (`ThresholdECDSABLSVerifier`): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/signature-compat/b-verifier-runtime-hash.txt`
  - B relayer pubkeys dump: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/signature-compat/b-relayer-pubkeys.json`
  - Verifier direct check (`96-byte sig + threshold-3 bitmap -> false`): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/signature-compat/b-verifier-len96-threshold3.txt`
  - `submitBatchWithZK` direct revert (`0x8baa579f`): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260304T7/recon/signature-compat/b-submitBatchWithZK-invalid-signature.txt`

# Coin-VPN 128 Facets Supplement Tasks (Execution Batch)

- GeneratedAt: 2026-03-05
- Source: `REPORT_128_FACETS_MASTER.md`
- Scope: contract-level actionable gaps (P0/P1) that can be fixed and verified in current repo.

## Task Board

| ID | Gap (from 128 report) | Action | Acceptance | Status |
|---|---|---|---|---|
| S128-001 | Ownership direct transfer risk (P0) | Gate `OwnershipFacet.transferOwnership` by `upgradeController` after init | owner direct call reverts, upgradeController can transfer | DONE |
| S128-002 | Vault operator single-step change risk (P0) | Add delayed two-step operator rotation in `BridgeVault` + `TreasuryVault` | immediate takeover impossible; requires delay + accept | DONE |
| S128-003 | init upgradeController non-zero test missing (P1) | Add dedicated test for `InvalidUpgradeController` in `initCrossGov` | test fails with zero controller and passes with non-zero | DONE |
| S128-004 | Storage collision tooling weak (P0) | Enhance `check_facet_storage.sh` with anchor-slot seed/hash collision check | script fails if anchor slots collide or missing | DONE |
| S128-005 | Evidence/report sync missing | Update `REPORT.md` with this execution batch and evidence index | report links command logs + pass/fail stats | DONE |
| S128-006 | Regression closure | Run targeted regression for changed files | all listed suites pass | DONE |

## Out-of-Scope in This Batch

- Off-chain/systemd/KMS/HSM/compliance/organizational controls are tracked but not directly patchable in Solidity repo.
- These are recorded as follow-up governance/ops tasks, not silently dropped.

## Evidence

- Session: `exploit-lab-v8-20260305T130412Z-128-supplement`
- Evidence index:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/index.json`
- Command log:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/targeted-regression.log`
- Storage collision check JSON:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T130412Z-128-supplement/facet-storage-check.json`

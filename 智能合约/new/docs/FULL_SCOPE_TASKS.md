# Coin-VPN Full-Scope Audit Tasks

- GeneratedAt: 2026-03-05
- Scope: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new`
- Objective: Execute full-scope audit workflow with 64 primary domains and 192 executable checkpoints.

## Task Board

| ID | Task | Acceptance | Status |
|---|---|---|---|
| T-001 | Create full-scope task document and checkpoint index | `FULL_SCOPE_TASKS.md` + `FULL_SCOPE_CHECKPOINTS.csv` present | DONE |
| T-002 | Repair broken timelock test compilation (`GovernanceParamsTimelock`) | `forge test --match-path test/attacks/GovernanceParamsTimelock.t.sol` passes | DONE |
| T-003 | Expand governance timelock gating to same-class high-impact setters (`setVerifiers`, `setVaults`, `setPeerChain`) | unauthorized caller reverts with `OnlyUpgradeController` | DONE |
| T-004 | Add/extend attack tests for governance config timelock gating | new `test/attacks/GovernanceConfigTimelock.t.sol` passes | DONE |
| T-005 | Update affected tests to use timelock caller where behavior expects successful config mutation | related attack/defense tests pass | DONE |
| T-006 | Run targeted regression for changed areas | all targeted test commands PASS | DONE |
| T-007 | Sync report/evidence index with this execution batch | `REPORT.md` has new session/update section | DONE |

## 64 Primary Domains

See `FULL_SCOPE_CHECKPOINTS.csv` (`64 x 3 = 192` checkpoints).

## Execution Rule

1. Do not mark a task DONE without command evidence.
2. For each DONE item, attach reproducible command in final summary.
3. If any task fails, keep status TODO and include blocker.

## Evidence (Execution Batch: `exploit-lab-v8-20260305T204407Z-full-scope-tasks`)

- Evidence index:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/index.json`
- Full regression log:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/targeted-regression.log`
- Command list:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T204407Z-full-scope-tasks/task-evidence.md`

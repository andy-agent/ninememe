# REPORT_128 Missing Tests Task Board

- GeneratedAt: 2026-03-05
- Source: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/REPORT_128_FACETS_MASTER.md`
- Goal: complete currently actionable contract-level missing tests.

## Task Board

| ID | Gap | Artifact | Acceptance | Status |
|---|---|---|---|---|
| R128T-001 | Old owner residual privilege check missing | `test/attacks/OldOwnerResidualPrivileges.t.sol` | old owner cannot transfer owner or cut after controller-gated flow | DONE |
| R128T-002 | Guardian pause/unpause balance check missing | `test/attacks/GuardianUnpauseControlGap.t.sol` | guardian can pause+unpause immediately (risk evidence) | DONE |
| R128T-003 | Empty signature risk explicit test missing | `test/attacks/BLSEmptySignature.t.sol` | empty signature path is explicitly rejected | DONE |
| R128T-004 | Verifier contract-type validation missing | `test/attacks/VerifierConfigWeakValidation.t.sol` | EOA verifier can be set and causes submit revert (risk evidence) | DONE |
| R128T-005 | Init delegatecall context confusion missing | `test/attacks/DiamondInitContextConfusion.t.sol` | proves init delegatecall sees `msg.sender=upgradeController` and `address(this)=diamond` | DONE |
| R128T-006 | Controller setter absence not tested | `test/defenses/GovernanceNoControllerSetter.t.sol` | call to `setUpgradeController(address)` selector fails | DONE |
| R128T-007 | Regression gate coverage update | `scripts/regression.sh` | new tests included in local attack run | DONE |
| R128T-008 | Evidence/report sync | `REPORT.md`, `REPORT_128_FACETS_MASTER.md`, evidence index | session evidence path + result summary updated | DONE |

## Notes

- This batch covers **on-chain contract and local testable** gaps only.
- Off-chain/ops/compliance gaps remain tracked but are not patchable in Solidity test suite.

## Evidence

- Session: `exploit-lab-v8-20260305T131659Z-report128-missing-tests`
- Index:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T131659Z-report128-missing-tests/index.json`
- Log:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/exploit-lab-v8-20260305T131659Z-report128-missing-tests/targeted-missing-tests.log`

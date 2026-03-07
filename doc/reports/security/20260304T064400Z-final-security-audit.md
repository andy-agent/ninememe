# Final Security Audit + Attack Testing Report (Diamond + Facets + Vault + Verifier)

- GeneratedAt: 2026-03-04T06:44:00Z
- Environment: online v6 + Sepolia (real chain)
- Mode: repeated online runs

## 1) Scope (Boundary)

Contracts and modules audited:
- Diamond core: `Diamond`, `LibDiamond`, `IDiamondCut`, `IDiamondLoupe`
- Facets: `DiamondCutFacet`, `DiamondLoupeFacet`, `OwnershipFacet`, `GovernanceFacet`, `EmergencyFacet`, `BridgeCoreFacet`
- Vaults: `BridgeVault`, `TreasuryVault`
- Verifiers: `ThresholdECDSABLSVerifier`, `AttestedZKVerifier` (real path), mock verifiers (test-only boundary)
- Governance gate: `UpgradeTimelockMultisig`
- Shared libs: `LibAppStorage`, `LibAccessControl`, `LibReentrancy`, `LibBLS`, `LibMerkle`, `LibBitmap`, `LibBytes`

Key capabilities covered:
- Upgrade control (`diamondCut`, timelock+multisig)
- Selector routing + collision checks
- Storage layout discipline
- Vault accounting / challenge / claim safety
- Verifier binding + replay/domain-separation attack resistance
- Emergency pause/unpause route
- Live-chain observability and repeated on-chain regression

## 2) Execution Matrix (Online Repeated)

### A. Security/attack pipeline (real Sepolia + fork)
- Run-1 (live): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T062517Z-live-r6/summary.json`
  - Result: PASS (`18/20`, skipped: `mythril-scan`, `sepolia-live-verify`)
- Run-2 (live, myth enabled): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T063350Z-live-r7-myth/summary.json`
  - Result: PASS (`19/20`, skipped: `sepolia-live-verify` only)

### B. Online v6 full-chain closure (repeated)
- Verify-1: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/progress-audit.json`
  - Result: `DoD allPassed=true`
- Verify-2: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063925Z/progress-audit.json`
  - Result: `DoD allPassed=true`

## 3) Attack/Defense Coverage Evidence

From run `20260304T063350Z-live-r7-myth`:
- Local attack suites: 13/13 passed
  - Evidence: `.../logs/forge-test-attacks.log`
- Local defense suites: 6/6 passed
  - Evidence: `.../logs/forge-test-defenses.log`
- Local invariants: 1/1 passed
  - Evidence: `.../logs/forge-test-invariants.log`
- Fork attack suites (Sepolia state): 13/13 passed
  - Evidence: `.../logs/fork-attack-suite.log`
- Fork defense suites (Sepolia state): 6/6 passed
  - Evidence: `.../logs/fork-defense-suite.log`
- Fork invariants: 1/1 passed
  - Evidence: `.../logs/fork-invariant-bond.log`

## 4) Sepolia Deployment/Readonly Evidence

- Postdeploy (r6): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T062517Z-live-r6/sepolia-live-readonly-postdeploy.json`
  - Diamond: `0xced4c7f02c234f0f7e830fc2cd388be43ef55eb6`
- Postdeploy (r7): `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T063350Z-live-r7-myth/sepolia-live-readonly-postdeploy.json`
  - Diamond: `0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`

Selector check fix applied and validated:
- Fixed artifact: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T063350Z-live-r7-myth/sepolia-live-readonly-postdeploy-fixed.json`
- `emergencyPause` selector now checks correct value `0x51858e27`
- `emergencyUnpause` selector now checks correct value `0x4a4e3bd5`

## 5) Online Business-Flow Chain Evidence (v6)

Verify-1 evidence:
- `/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063017Z/e2e-evidence.json`
- 4-round tx hashes:
  - `0x84f65089d1f99db58d43a274b5c22b92006a2ee3100707058c5f25a06f960043`
  - `0x9155bbfcadd2334300c88cd2d884a71b683dad812095ad7e57b55a5b4cd23b33`
  - `0xe641fca998620786f750ccbe7dccdda9f76e9bd8db14f158709fb84266dfeeee`
  - `0x1fce93b87507a90fa4247e22a23dc4060c5c1af54b1d86bcc1e21f94154b11e9`

Verify-2 evidence:
- `/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260304T063925Z/e2e-evidence.json`
- 4-round tx hashes:
  - `0x0a4fa987e2f17d58a47723907f6fb38a49c7a791dab1c9950662420a56ac1f59`
  - `0x01d64927d4bb60674d400cbb3c18c1b82b5f6adcd1d73b9bfcf3f89e41e2e9d3`
  - `0x1f9e28a76dd199dd8a2df25bb99f21f9335230f8558a2a040e117b1f6f77693b`
  - `0x61148996edcc6c54650d914b81c2ab8202fbc4792831ea8168cb4c89d5a2dfcd`

## 6) Risk Register (Severity)

### Medium
1. `DEP-001` vendored dependency provenance gap
- Evidence: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/security/20260304T063350Z-live-r7-myth/dependency-scan.json`
- Impact: unable to map exact upstream tags/CVE windows deterministically.
- Recommendation: pin upstream commit/tag metadata and wire advisory scan in CI.
- Status: OPEN.

### Medium (triaged to accepted pattern)
2. Slither `incorrect-equality` on proposal sentinel check (`p.eta == 0`)
- Evidence: `.../logs/slither-summary.log`
- Location: `src/governance/UpgradeTimelockMultisig.sol:141`
- Assessment: sentinel-based nonexistence check; acceptable if explicitly documented.
- Status: WAIVED (documented behavior).

### Low / Tooling-accuracy fix (resolved)
3. Readonly checker used wrong emergency selectors
- Fix: `security/scripts/sepolia_readonly_check.sh`
- Validation: `/tmp/sepolia-readonly-r7-fixed2.json` and copied fixed artifact in r7 folder.
- Status: FIXED + VERIFIED.

### Low (manual triage required)
4. Mythril SWC-101 on runtime bytecode path
- Evidence: `.../logs/mythril-scan.log`
- Assessment: likely decompiler/dispatch false-positive (source `supportsInterface` has no arithmetic); keep manual review note.
- Status: OPEN (manual review note retained).

### Low (operational gap)
5. Source verification step skipped
- Reason: missing `ETHERSCAN_API_KEY` for auto verify stage.
- Status: OPEN.

## 7) Repair & Retest Summary

- Repair performed in this round:
  - Corrected emergency selector checks in readonly script.
- Retest:
  - Re-ran Sepolia readonly check with corrected selectors.
  - Confirmed pause/unpause route maps to EmergencyFacet.
- No regressions observed in online verify loops (DoD full pass twice).

## 8) Commercial Readiness Statement

Current status:
- Critical: 0 (observed)
- High: 0 (observed)
- Medium: 1 open (`DEP-001` supply-chain provenance), 1 waived (sentinel equality pattern)

Conclusion:
- Security and attack testing pipeline is operational and repeatedly passing on online v6 + Sepolia.
- To reach strict audit-grade commercial gate, close `DEP-001` and complete explorer source verification automation.


# Security Audit Scope (Diamond + Facets + Vault + Verifier)

## 0) Audit Boundary (Hard Scope)

### Contracts In Scope
- Diamond core:
  - `src/Diamond.sol`
  - `src/libraries/LibDiamond.sol`
  - `src/interfaces/IDiamondCut.sol`
  - `src/interfaces/IDiamondLoupe.sol`
- Facets:
  - `src/facets/DiamondCutFacet.sol`
  - `src/facets/DiamondLoupeFacet.sol`
  - `src/facets/OwnershipFacet.sol`
  - `src/facets/GovernanceFacet.sol`
  - `src/facets/EmergencyFacet.sol`
  - `src/facets/BridgeCoreFacet.sol`
- Vaults:
  - `src/vaults/BridgeVault.sol`
  - `src/vaults/TreasuryVault.sol`
- Verifiers:
  - `src/verifiers/ThresholdECDSABLSVerifier.sol` (real path)
  - `src/verifiers/AttestedZKVerifier.sol` (real path)
  - `src/verifiers/MockBLSVerifier.sol` (test-only)
  - `src/verifiers/MockZKVerifier.sol` (test-only)
- Governance / upgrade gate:
  - `src/governance/UpgradeTimelockMultisig.sol`
- Shared storage / security libs:
  - `src/libraries/LibAppStorage.sol`
  - `src/libraries/LibAccessControl.sol`
  - `src/libraries/LibReentrancy.sol`
  - `src/libraries/LibBLS.sol`
  - `src/libraries/LibMerkle.sol`
  - `src/libraries/LibBitmap.sol`
  - `src/libraries/LibBytes.sol`
- Deployment / init entrypoints:
  - `script/DeployAndNestedSmoke.s.sol`
  - `script/DeployRealVerifiers.s.sol`

### Out Of Scope (This Round)
- Frontend / non-contract backend business logic implementation details
- Mainnet MEV economics and production custody operations
- External relayer infra hardening outside on-chain access and signature checks

## 1) Critical Capabilities Under Test

- Upgrade control:
  - `diamondCut` authorization, timelock + multisig gate, malicious replace/remove resistance
  - init delegatecall one-time safety and replay prevention
- Selector routing:
  - selector collision / overwrite / loupe introspection consistency
- Storage layout:
  - fixed-slot diamond storage discipline, no facet direct state collisions
- Vault and accounting:
  - deposit/withdraw permission, reentrancy resistance, obligation/claim accounting integrity
  - pause/unpause behavior and emergency recovery path
- Verifier security:
  - ZK/signature binding fields, domain separation, anti-replay
  - mock-vs-real boundary enforcement in live mode
- Governance/roles:
  - owner/admin/guardian/relayer permissions and privilege escalation paths
- Fees/limits:
  - minimum stake / bond math / challenge window / forced inclusion timing constraints
- Access policies:
  - whitelist/blacklist behavior (if absent, report as design gap)

## 2) Risk Preference (Security Policy)

- Default policy: `No open Critical/High` for commercial readiness.
- Centralization tolerance: limited and explicit only.
  - If owner/admin can unilaterally drain funds or upgrade to arbitrary logic, classify as at least `Medium` and require written acceptance.
- Upgrade policy:
  - `timelock + multisig` required for production-grade path.
  - direct owner bypass of upgrade controller is disallowed.
- Verifier policy:
  - mock verifier is non-production only.
  - live chain execution must use real verifier addresses and binding checks.

## 3) Deliverables (Required)

- Risk register by severity:
  - `Critical / High / Medium / Low / Info`
- Attack PoC package:
  - reproducible test/script steps
  - local/fork/sepolia execution evidence
  - tx hashes where applicable
- Remediation package:
  - minimal code/config fix
  - added regression tests
  - re-run evidence proving fix
- Sepolia evidence:
  - deployed addresses (Diamond/facets/vault/verifier as applicable)
  - explorer links
  - replay command/script for third-party reproduction

## 4) Commercial Security Gate

- `Critical == 0` and `High == 0`
- Every `Medium` fixed or risk-accepted with owner sign-off
- Upgrade rollback path documented and tested
- Vault + verifier attack cases covered in local + fork + sepolia runs
- Evidence artifacts generated under:
  - `doc/reports/security/<timestamp>/`

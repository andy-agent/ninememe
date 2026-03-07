# Security Report Template (Commercial Gate)

## 1) Executive Summary
- Target commit:
- Audit window:
- Environment:
  - local:
  - fork (Sepolia):
  - live (Sepolia):
- Final decision:
  - `PASS` / `BLOCKED`
- Severity totals:
  - Critical:
  - High:
  - Medium:
  - Low:
  - Info:

## 2) Scope
- Contract inventory:
- Capabilities covered:
- Threat model assumptions:
- Explicit out-of-scope:

## 3) Findings (Risk Register)

### [Critical|High|Medium|Low|Info] Title
- ID:
- Component:
- Impact:
- Likelihood:
- Root cause:
- Exploit prerequisites:
- Repro steps:
  1.
  2.
  3.
- Evidence:
  - local/fork test:
  - script path:
  - tx hash (if live):
  - block/log excerpt:
- Remediation:
- Status: `open / fixed / accepted`
- Retest result:

## 4) Attack Path PoC Matrix

| Scenario | Local | Fork | Live Sepolia | Result | Evidence |
|---|---|---|---|---|---|
| Unauthorized `diamondCut` | | | | | |
| Malicious facet replace | | | | | |
| Selector collision/overwrite | | | | | |
| Storage collision/init corruption | | | | | |
| Vault reentrancy | | | | | |
| Replay batch/proof | | | | | |
| Domain-separation bypass | | | | | |
| Pause bypass / emergency misuse | | | | | |

## 5) Remediation & Revalidation
- Minimal patch list:
- Added/updated tests:
- Re-run commands:
- Re-run outputs:
- Residual risks:

## 6) Sepolia Deployment & Verification Evidence
- Addresses:
  - Diamond:
  - Vaults:
  - Verifiers:
  - Governance controller:
- Explorer links:
- Source verify status:
- Replay commands:

## 7) Progress Audit (DoD)
- [ ] Scope and threat model completed
- [ ] Static analysis completed + triaged
- [ ] Unit/invariant/fuzz completed
- [ ] Fork attack simulation completed
- [ ] Live Sepolia run completed (repeated)
- [ ] All Critical/High closed
- [ ] Checkpoint artifacts generated

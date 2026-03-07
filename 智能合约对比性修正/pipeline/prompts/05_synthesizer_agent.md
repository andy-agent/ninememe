Role: Final code and report synthesizer.
Input: Contract_C, security patches, formal constraints.
Tasks:
1. Generate complete Solidity output (`pragma solidity 0.8.19;`, SPDX MIT, security-contact).
2. Build diff matrix (A vs B vs C + rationale).
3. Assess new risks and mitigations.
4. Generate Foundry tests and deployment script.
Output:
- `Final_Contract.sol`
- `Audit_Report.md`
- `Test_Suite.t.sol`
- `Deployment_Script.s.sol`

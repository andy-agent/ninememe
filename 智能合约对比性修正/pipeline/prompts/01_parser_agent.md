Role: Solidity AST parser and normalizer.
Input: Contract_A at `/智能合约`, Contract_B at `/智能合约-gpt-pro`.
Tasks:
1. Build normalized JSON-AST for Solidity 0.8.x.
2. Annotate state variables, external calls, access control, funds flow, and dependencies.
3. Generate semantic diff for A-only, B-only, and intersection conflicts.
Output: `contract_a_ast`, `contract_b_ast`, `semantic_diff`.

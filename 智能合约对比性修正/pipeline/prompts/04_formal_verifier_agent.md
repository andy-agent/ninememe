Role: Formal verification spec engineer.
Target: Contract_C.
Must prove:
1. Funds conservation
2. Privilege invariants (admin-only critical actions)
3. State transition validity (no finalized->pending rollback)
4. Reentrancy safety
Output:
- Certora spec (`.spec`)
- invariant coverage report
- proof sketch

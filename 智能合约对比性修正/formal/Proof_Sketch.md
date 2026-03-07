# Proof Sketch

1. Funds conservation is reduced to two transfer funnels: `processMessage` payout and `withdrawProtocolBalance` pull-withdrawal.
2. Nonce uniqueness (`nonceUsed`) establishes single-use claim semantics and blocks replay-induced double payout.
3. Reentrancy safety follows from `nonReentrant` modifier plus CEI ordering (`nonceUsed` set before external call).
4. Access control safety follows from `onlyRole(DEFAULT_ADMIN_ROLE)` guard and delayed admin transfer rules.
5. State machine safety for proposals follows from monotonic booleans (`finalized/rejected`) and window checks.

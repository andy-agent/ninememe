# Document Governance - coin-vpn

Updated: 2026-03-03

## Canonical Long-Term Memory Files
- docs/requirements.md
- docs/implementation-plan.md
- docs/development-log.md
- docs/regression-report.md
- docs/error-log.md
- docs/long-term-memory.md

## Compatibility Views
- docs/Prompt.md (requirements snapshot)
- docs/Plan.md (implementation plan snapshot)
- docs/Implement.md (execution protocol)
- docs/Documentation.md (development log snapshot)

## Legacy And Archive Rules
- Generated scan outputs are archived under docs/archive/inventory/.
- Obsolete or superseded narrative docs move to docs/archive/legacy/.
- Legacy doc/ records are preserved as audit evidence and are not deleted.

## Update Rules
- Requirement changes: update requirements.md and append rationale in development-log.md.
- Plan changes: update implementation-plan.md.
- Verification results: append to regression-report.md.
- Any failure or mistake: append to error-log.md in the same session.
- Every session: append one entry in development-log.md.

## Cross-Session Memory Rule
- docs/long-term-memory.md is the first file to read before any new task.

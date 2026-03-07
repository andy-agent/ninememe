# Long-Term Memory - coin-vpn

Updated: 2026-03-03
Project Root: /Users/cnyirui/git/projects/coin-vpn

## Project Overview
Multi-domain VPN frontend/backend stack (token/v5/v6) with deployment and registry maintenance.

## Current Status
Domain and service baseline verified; task-state drift corrected; registry maintained.

## Active Risks
1) Credential governance risk (Cloudflare token mismatch). 2) Multi-domain config drift risk.

## Open Threads
1) Continue DNS/TLS/service verification. 2) Resolve cloudflare-token governance item.

## Canonical Sources
- Requirements: docs/requirements.md
- Plan: docs/implementation-plan.md
- Execution history: docs/development-log.md
- Verification evidence: docs/regression-report.md
- Error memory: docs/error-log.md
- Legacy audit trail: doc/*.md

## Session Start Checklist
1. Read this file first.
2. Read docs/requirements.md and docs/implementation-plan.md.
3. Read latest entries in docs/development-log.md and docs/regression-report.md.
4. Check unresolved risks and open threads before editing code/docs.

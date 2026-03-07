# Implementation Plan (Canonical)

## Plan
1. Extract and diff v3 prototype against v2 running app.
2. Merge multilingual resources and language switch UX into v2 app.
3. Preserve backend-linked logic (not replacing API-backed Overview with mock-only version).
4. Upgrade regression script to support:
   - split-origin mode (local frontend + online API)
   - same-origin mode (online frontend + online API)
   - explicit simulated user/block payloads and vpn-node host simulation
5. Build, deploy to v6 server, run 4-round regressions and archive evidence.

## Status (2026-03-01 12:26:41 CST)
- Completed all plan items.

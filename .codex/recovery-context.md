# Recovery Context

- generated_at: 2026-03-11T05:20:56+08:00
- repo_root: /Users/cnyirui/git/projects/coin-vpn

## docs/long-term-memory.md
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

## docs/current-status.md
# Current Status - coin-vpn

Updated: 2026-03-03
Project Root: /Users/cnyirui/git/projects/coin-vpn
Overall Health: YELLOW
Lifecycle Phase: Operational maintenance and domain governance

## Snapshot
- Multi-domain baseline (`token` / `v5` / `v6`) is online and verified.
- Task-state drift has been corrected and registry documents are maintained.
- Documentation convergence baseline has been completed.

## Latest Verified Evidence
- Public endpoints are reachable (`200`) on core pages and dashboards.
- API health checks return `{"status":"ok","service":"neutralnet-core","backend":"file"}`.
- Nginx and backend services are active on `154.37.208.72`.
- TLS certificates are valid for token/v5/v6 domains.
- Baseline source: `docs/regression-report.md` (server/domain checks).

## Active Risks
1. Credential governance risk: cloudflare-token verify returns `Invalid API Token`.
2. Multi-domain config drift risk.
3. Long-term domain/account documentation consistency risk.

## Open Work
1. Continue periodic DNS/TLS/service verification.
2. Resolve cloudflare token governance item and update records.
3. Keep server-domain-account registry synchronized with live state.

## Resume Order (Next Session)
1. Read `docs/long-term-memory.md`.
2. Read latest verification block in `docs/regression-report.md`.
3. Continue from `docs/development-log.md` and registry update checklist.

## 2026-03-04 Verifier Deployment Snapshot
- Sepolia real verifier contracts are deployed and bytecode-verified.
- `BLS_VERIFIER_ADDR=0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
- `ZK_VERIFIER_ADDR=0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
- `ZK attester=0x56F7924e04C21ff2f076fA6513809B8979797a2D`
- Reuse env file: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/.env.sepolia.verifiers`
- Local key file: `/Users/cnyirui/git/projects/coin-vpn/key/sepolia-test-keys.local.env`
- Evidence report: `/Users/cnyirui/git/projects/coin-vpn/doc/reports/sepolia-real-verifiers-20260304.md`

## docs/regression-report.md
# Regression Report (Canonical)

## Scope
- Frontend build validation.
- 4-round website logic + user flow regression.
- Host simulation from /Users/cnyirui/git/projects/vpn node files.
- Mode A: local frontend + online API (split-origin).
- Mode B: online frontend + online API (same-origin), post-deploy recheck.

## Commands
- Build:
  - npm run build (workdir: /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app)
- Local 4-round:
  - REGRESSION_BASE_URL=http://127.0.0.1:4173 REGRESSION_API_BASE_URL=https://v6.residential-agent.com REGRESSION_REPORT_TAG=local node /Users/cnyirui/git/projects/coin-vpn/scripts/run_v6_4round_regression.mjs
- Server 4-round:
  - REGRESSION_BASE_URL=https://v6.residential-agent.com REGRESSION_API_BASE_URL=https://v6.residential-agent.com REGRESSION_REPORT_TAG=server-postdeploy node /Users/cnyirui/git/projects/coin-vpn/scripts/run_v6_4round_regression.mjs

## Results
- Build: PASS.
- Local split-origin: 4/4 rounds PASS; website checks PASS.
- Server same-origin (post-deploy): 4/4 rounds PASS; website checks PASS.

## Evidence Files
- /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042355-local.json
- /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042355-local.md
- /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042510-server-postdeploy.json
- /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042510-server-postdeploy.md

## Refresh Run (2026-03-01 13:39:23 CST)
- Deploy target: https://v6.residential-agent.com
- Report:
  - /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T053828-server-v3update.json
  - /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T053828-server-v3update.md
- Result: PASS (website checks PASS, rounds 4/4 PASS)

## 2026-03-01 文档状态核验与在线健康复核

### Goal
- 清理 `coin-vpn` 文档中过时任务状态，并确认当前部署状态与文档一致。

### Verification
- beads 状态对账：
  - `git-1nr` = `closed`
  - `git-8sr` = `closed`
  - `git-kkl` = `in_progress`
- 在线可达性：
  - `https://token.residential-agent.com` -> `200`
  - `https://v5.residential-agent.com` -> `200`
  - `https://v6.residential-agent.com` -> `200`
- API 健康检查：
  - `https://token.residential-agent.com/api/healthz` -> `{"status":"ok"...}`
  - `https://v6.residential-agent.com/api/healthz` -> `{"status":"ok"...}`
- 服务器侧检查（`154.37.208.72`）：
  - `token-neutralnet-core.service` = `active`
  - `nginx` = `active`
  - 路径存在：`/var/www/token-marzban`、`/var/www/v5-residential-agent`、`/var/www/v6-residential-agent`、`/root/code/coin-vpn/codex开发/neutralnet-core`
- TLS 有效期抽检：
  - token: `notAfter=May 29 02:25:37 2026 GMT`
  - v5: `notAfter=May 29 07:48:00 2026 GMT`
  - v6: `notAfter=May 29 10:48:07 2026 GMT`

### Final Status
- 运行态与当前部署文档一致。
- 已清理 `doc/PROJECT_SUMMARY.md` 与 `docs/TASK_RECORD.md` 中的过时任务状态描述。

## 2026-03-01 服务器/域名/账号台账验证

### Goal
- 对 `docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md` 做线上与配置侧复核，确认服务器、域名、管理入口、前后台信息与当前真实状态一致。

### Verification
- 可达性（公网）：
  - `https://token.residential-agent.com` -> `200`
  - `https://token.residential-agent.com/docs.html` -> `200`
  - `https://token.residential-agent.com/admin_dashboard.html` -> `200`
  - `https://v5.residential-agent.com` -> `200`
  - `https://v5.residential-agent.com/dashboard/` -> `200`
  - `https://v6.residential-agent.com` -> `200`
  - `https://v6.residential-agent.com/dashboard/` -> `200`
- API：
  - `https://token.residential-agent.com/api/healthz` -> `200` + `{"status":"ok","service":"neutralnet-core","backend":"file"}`
  - `https://v6.residential-agent.com/api/healthz` -> `200` + `{"status":"ok","service":"neutralnet-core","backend":"file"}`
  - `https://token.residential-agent.com/api/v1/admin/policies` -> `200`
  - `https://token.residential-agent.com/api/v1/portal/admin` -> `200`
- 服务器（`154.37.208.72`）：
  - `systemctl is-active nginx` -> `active`
  - `systemctl is-active token-neutralnet-core.service` -> `active`
  - `ss -ltnp` 抽检监听 `:80/:443/:18110`
  - `nginx -T` 抽检：
    - `token -> /var/www/token-marzban + /api -> 127.0.0.1:18110`
    - `v5 -> /var/www/v5-residential-agent`
    - `v6 -> /var/www/v6-residential-agent + /api -> 127.0.0.1:18110`
- TLS（证书有效期）：
  - token -> `May 29 02:25:37 2026 GMT`
  - v5 -> `May 29 07:48:00 2026 GMT`
  - v6 -> `May 29 10:48:07 2026 GMT`
- Cloudflare：
  - Zone `ead182ce0c862e58d55c71e2fe47d76c` 查询成功（`residential-agent.com`）
  - A 记录存在：`token`(`b42484dc...`) / `v5`(`9ab1a4f9...`) / `v6`(`f701f804...`) -> `154.37.208.72`
  - `cloudflare-token` 在 `user/tokens/verify` 返回 `Invalid API Token`（凭据形态需后续治理）

### Final Status
- `docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md` 已按本次验证更新。
- 当前文档与线上运行态一致，可作为长期维护台账继续增量维护。

## 2026-03-03 Documentation Convergence Verification
- Canonical memory files present: requirements/plan/development/regression/error/long-term-memory.
- Archive structure present: docs/archive/inventory/, docs/archive/legacy/
- Legacy docs/ records preserved.
- Result: PASS

## 2026-03-03 Smart-Contract Regression (智能合约)

### Scope
- EVM smart contracts under `/Users/cnyirui/git/projects/coin-vpn/智能合约/evm`.
- Attack-first TDD and normal lifecycle tests.
- Solana Anchor command availability check.

### Commands
- `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/evm && npm run build`
- `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/evm && npm test`
- `cd /Users/cnyirui/git/projects/coin-vpn/智能合约/solana && anchor test`

### Results
- EVM Build: PASS.
- EVM Tests: PASS (`11 passing`):
  - Attack tests: 7
  - Normal-flow tests: 4
- Solana Anchor test command: FAIL (`anchor: command not found`).

### Notes
- Solana program and tests are scaffolded but not executed in this environment due missing toolchain.
- Hardhat warns Node v25.6.0 is unsupported; tests still pass locally.

## 2026-03-03 v6 真实商业闭环（角色驱动，线上真链）

### Scope
- 目标站点：`https://v6.residential-agent.com`（same-origin）
- 目标：覆盖前端、后端、需求文档映射三向一致性，并按角色完成真实商业流程闭环验证。
- 真链：Ethereum Sepolia（`11155111`），`REQUIRE_CHAIN_ANCHOR=true`。

### Evidence
- 主报告 JSON：
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-commercial-closure-20260303T130140-online-commercial-fullscope.json`
- 主报告 MD：
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-commercial-closure-20260303T130140-online-commercial-fullscope.md`

### Key Results
- 需求映射：
  - `docs/requirements.md`、`doc/需求文档/README.md`、`研究草案/kimi-v19.md` 已纳入测试上下文。
  - FR 关键项存在性：`FR-002=YES`，`FR-007=YES`。
- 前端覆盖：17 条核心路由全部 `200 + NeutralNet marker`（PASS）。
- 后端覆盖：21 个业务能力接口纳入检查（会话、结算、审计、锚定、运维、策略、申诉、A2A、门户页）。
- 角色流程：`Architect/Developer/Operator/Finance/Support/Security/Compliance/Ecosystem/Reviewer` 全部通过。
- 商业用户流程：3 个 persona 全部完成 `discover->handshake->invoke->close->settle`，且链上锚定均 `confirmed`。
- 链上交易（3 笔）：
  - `0x305140b8a3ef89b5a3d85e302aeee7ed3839ce4642e9f3a7cf39ab993b240744`
  - `0x668c6f8e8d097718248cf71d55521652f35051f37d5a336346dc2234c5e8c364`
  - `0xec40db6b75498e6504028d5f1332c28e78ddb34f42f5333d497ae1906471a352`
- 财务对账：
  - `usageNc=1010`
  - `settledNc=1010`
  - 风险池在申诉赔付 `2 NC` 后从 `47` 变为 `45`（差值校验通过）。

### Final Status
- 本轮验证已从“技术烟测”提升为“角色驱动的商业闭环验证”，并给出线上真链证据。

## docs/development-log.md
# Development Log (Canonical)

## 2026-03-01 12:26:41 CST
- Bootstrapped project memory script for this session.
- Extracted v3 multilingual prototype zip and diffed against running v2 app.
- Merged multilingual resources and language switch UI into v2 app:
  - i18n resource index
  - locales for ar/de/es/fr/hi/it/ja/ko/pt/ru
  - navigation language menu updates (desktop + mobile)
- Kept API-backed dashboard behavior from v2 to preserve backend nested integration.
- Upgraded regression script to support split-origin/same-origin and explicit user/block simulation payloads.
- Deployed updated frontend+backend bundle to v6 server and verified health.
- Executed local and server 4-round regressions with vpn node host simulation and wrote evidence under /doc/reports.

## 2026-03-01 13:39:23 CST (v3 prototype refresh)
- Re-based update source to /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app.
- Synced latest i18n locales/index and navigation language UI into running app.
- Preserved API-backed console overview and backend nested integration.
- Deployed to v6 and executed 4-round online regression with vpn node host simulation.

## 2026-03-01 23:29:38 CST (文档全量核查与过时信息清理)
- 按时间序扫描 coin-vpn 业务文档（排除 `node_modules` 噪声文档）并核对任务状态。
- 对照 beads 实时状态修正文档漂移：
  - `git-1nr` -> `closed`
  - `git-8sr` -> `closed`
  - `git-kkl` -> `in_progress`
- 在线核验当前运行态：
  - `token/v5/v6` 首页均 `200`
  - `https://token.residential-agent.com/api/healthz` 与 `https://v6.residential-agent.com/api/healthz` 均返回 `ok`
  - `token-neutralnet-core.service` 与 `nginx` 均 `active`
- 更新 `doc/PROJECT_SUMMARY.md` 与 `docs/TASK_RECORD.md`，清理已完成任务仍显示“进行中/开放中”的过时信息。

## 2026-03-01 23:49:08 CST (服务器/域名/账号台账复核)
- 按时间序重读 `docs/*.md`、`doc/*.md` 与 `key/server/projects/20260228-002701-coin-vpn-token.md`，提取服务器、域名、账号、前后台入口信息。
- 线上二次核验：
  - 公网：`token/v5/v6` 与 `token/v6 dashboard` 均 `200`
  - API：`token/v6 /api/healthz`、`token /api/v1/admin/policies`、`token /api/v1/portal/admin` 均 `200`
  - SSH：`nginx` 与 `token-neutralnet-core.service` 均 `active`，监听端口 `80/443/18110`
  - TLS：token/v5/v6 证书 `notAfter` 分别为 `May 29 02:25:37` / `07:48:00` / `10:48:07`（2026 GMT）
- Cloudflare 核验：
  - zone `residential-agent.com` 可读，token/v5/v6 三条 A 记录均存在并指向 `154.37.208.72`
  - `cloudflare-token` 对 `user/tokens/verify` 返回 `Invalid API Token`，当前确认可用的是 `global-api-key + X-Auth-Email`
- 更新长期维护文档：`docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md`（补充 Cloudflare 管理信息、账号现状、本次核验证据）。

## 2026-03-03 Memory Convergence
- Performed project-level documentation convergence for coin-vpn.
- Normalized canonical memory files under docs/
- Archived generated inventory artifacts to docs/archive/inventory/
- Preserved legacy doc/ records as immutable audit history.

## [20260303-123604-init-ea8b] Session Start | 2026-03-03T12:36:04+08:00
- CWD: /Users/cnyirui/git/projects/coin-vpn
- Branch: master
- Status:       17 files modified

## 2026-03-03 14:12:00 CST (EVM+Solana 智能合约开发)
- 新建目录 `/Users/cnyirui/git/projects/coin-vpn/智能合约` 并落地双层合约工程。
- 完成 4 轮缺失检测与回归推演：`智能合约/GapAnalysis-4Rounds.md`。
- 执行攻击优先 TDD：先写攻击测试，再实现防御代码，再补正常流程测试。
- EVM 侧实现：Diamond + DiamondCutFacet + GovernanceFacet + BridgeCoreFacet + EmergencyFacet + AppStorage。
- EVM 侧验证：`npm run build && npm test` -> 11 passing（攻击 7 + 正常流 4）。
- Solana 侧实现：Anchor 程序骨架（initialize_bridge/process_message/execute_settlement/emergency_pause）及 PDA 账户空间定义。
- Solana 侧验证受阻：本机无 `anchor/cargo`，`anchor test` 返回 `command not found`。
- 新增交付文档：Architecture/ThreatModel/AuditChecklist/OpsRunbook/API/CodeStructure/验证记录。

## 2026-03-04 13:29 CST (Sepolia 真实 Verifier 部署与本地复用落盘)
- 在 `/Users/cnyirui/git/projects/coin-vpn/智能合约/new` 新增真实 verifier 合约：
  - `src/verifiers/ThresholdECDSABLSVerifier.sol`
  - `src/verifiers/AttestedZKVerifier.sol`
- 新增部署脚本 `script/DeployRealVerifiers.s.sol` 并完成 Sepolia 广播。
- 广播产物：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/broadcast/DeployRealVerifiers.s.sol/11155111/run-latest.json`
- 部署地址：
  - `BLS_VERIFIER_ADDR=0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
  - `ZK_VERIFIER_ADDR=0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
- 本地复用记录：
  - 非密钥配置：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/.env.sepolia.verifiers`
  - 本地测试密钥：`/Users/cnyirui/git/projects/coin-vpn/key/sepolia-test-keys.local.env`
- 证据报告：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/sepolia-real-verifiers-20260304.md`

## [20260306-130435-0b51425-ba08] Session Start | 2026-03-06T13:04:35+08:00
- CWD: /Users/cnyirui/git/projects/coin-vpn
- Branch: master
- Status:       21 files modified

## [20260308-041716-7191313-4a64] Session Start | 2026-03-08T04:17:16+08:00
- CWD: /Users/cnyirui/git/projects/coin-vpn
- Branch: master
- Status:        0 files modified


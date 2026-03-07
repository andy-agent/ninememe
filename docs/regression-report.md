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

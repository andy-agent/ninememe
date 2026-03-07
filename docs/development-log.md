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

# Regression Record - coin-vpn

## Checklist Template
- [ ] Legacy path symlink points to canonical path.
- [ ] Canonical project directory is readable.
- [ ] Core project commands still run.
- [ ] Key artifact paths remain valid.

## Entries
### 2026-02-27
- [x] Legacy path symlink points to canonical path.
- [x] Canonical project directory is readable.
- [x] /doc records initialized.
- Notes: append project-specific runtime regression evidence for each future release.

### 2026-02-27 文档整理归并
- [x] `doc/项目说明.md` 已生成。
- [x] `doc/开发记录.md` 已生成。
- [x] `doc/文档整理清单.md` 已生成。
- [x] `doc/需求文档/README.md` 已生成。
- [x] 需求类文档已复制为 `doc/需求文档/__AUTO__*`（若存在）。
- Notes: 历史审计证据保留在原路径，仅做索引和归档映射。

### 2026-02-27 旧路径软连接移除
- [x] legacy 软连接路径已不存在。
- [x] canonical 路径目录可访问。
- [x] 生效配置已切换到 canonical 路径。
- Notes: 历史文档中的 legacy 路径仅保留审计证据。

### 2026-02-27 Neutralnet 环境回归
- [x] `.venv312` 已重建，旧 shebang 路径清理完成。
- [x] 依赖安装完成（`pip install -r requirements.txt`）。
- [x] `python -c "import fastapi,uvicorn,pydantic"` 通过（`neutralnet-env-ok`）。
- Notes: legacy 路径移除后该子项目可在 canonical 路径直接运行。

### 2026-02-27 检索与记录更新回归
- [x] 目录结构检索完成（`find . -maxdepth 2 -type d | sort`）。
- [x] Markdown 资产统计完成（`rg --files -g '*.md'` -> `70`）。
- [x] beads 汇总状态可读（`bd status --json`，最新 `total=19/open=0/closed=19`）。
- [x] 本次任务已建档并闭环（`git-97s` 创建 -> `in_progress` -> `closed`，并执行 `bd sync`）。
- [x] 文档记录已更新：`doc/项目说明.md`、`doc/开发记录.md`、`doc/文档整理清单.md`、`doc/run-record.md`、`doc/change-record.md`。
- Notes: `bd ready --json` 在该环境触发 Dolt panic；本次改用 `bd status` + `bd list --all` 完成进度核验。

### 2026-02-27 迁移/上线基线回归
- [x] canonical 路径存在并可访问：/Users/cnyirui/git/projects/coin-vpn
- [x] legacy 兼容路径可解析到 canonical（workspace recovery）
- [x] 服务器同步目标记录完成：/root/code/coin-vpn
- [x] 项目文档已追加最新迁移/同步基线条目。
- Notes: 当前条目为文档与路径基线回归，不替代业务功能回归测试。

### 2026-02-27 NeutralNet FR-014/FR-015 回归
- [x] FR-014 契约测试通过：`tests/contract/test_a2a_compatibility.py`（2/2）。
- [x] FR-015 E2E 测试通过：`tests/e2e/test_admin_audit.py`（1/1）。
- [x] `scripts/run_regression_tests.sh` 全量回归通过（7/7）。
- [x] 部署状态文档核验完成：`154.37.208.72` 为当前开发服务器并已部署。
- [ ] 7 天 soak 运行证据收集完成（`git-kkl`，进行中）。
- Notes: 本次功能回归已完成，剩余未结项内容仅为时间窗口型 soak 证据累积任务。

### 2026-02-28 token.residential-agent.com 部署回归
- [x] DNS 记录创建完成：`token.residential-agent.com`（Cloudflare `created`）。
- [x] 前端可达：`https://token.residential-agent.com` -> `200`。
- [x] 后端服务进程正常：`token-neutralnet-core.service` -> `active (running)`。
- [x] 后端健康检查可达：`https://token.residential-agent.com/api/healthz` -> `200`。
- [x] 业务接口可达：`https://token.residential-agent.com/api/v1/admin/policies` -> `200`。
- Notes: 当前后端通过同域 `/api` 暴露；后端运行于 `127.0.0.1:18110` 并由 Nginx 反向代理。

### 2026-02-28 token 证书与功能闭环回归
- [x] TLS 证书匹配：`token.residential-agent.com`（Let’s Encrypt，`CN=token.residential-agent.com`）。
- [x] 本地单元+集成测试通过：`npm test` -> `14 passed`。
- [x] 构建通过：`npm run build`。
- [x] 线上服务重启成功：`token-neutralnet-core.service` -> `active`。
- [x] 区块链状态接口可达：`GET /api/v1/blockchain/status` -> `200`。
- [x] 家庭IP路由参数生效：`discover` 请求 `needsResidential=true` 返回 residential 节点。
- [x] 闭环演练可跑通：`POST /api/v1/demo/run` 返回 `discover/handshake/invoke/close/settle` 全链路结果。
- [x] 前端验证页可达：`GET /api/v1/demo/page` -> `200`。
- Notes:
  - 当前链路模型为 FR-007 离链账本主路径，链上发布状态由 `/v1/blockchain/status` 显式输出（当前 `not_started`）。

### 2026-02-28 token 门户重构回归（前后端嵌套）
- [x] 后端测试通过：`npm test` -> `16 passed`。
- [x] 构建通过：`npm run build`。
- [x] 代码规范检查通过：`npm run lint`。
- [x] 前端根页面已更新为 NeutralNet 门户：`https://token.residential-agent.com`。
- [x] 后台页面可达：`https://token.residential-agent.com/api/v1/portal/admin`。
- [x] 项目介绍接口可达：`GET /api/v1/project/intro` -> `200`。
- [x] 记录查询接口可达：`GET /api/v1/blockchain/records` -> `200`。
- [x] 回执查询接口可达：`GET /api/v1/blockchain/receipts` -> `200`。
- [x] 端到端闭环仍可执行：`POST /api/v1/demo/run` -> `200`。
- [x] 线上服务状态正常：`token-neutralnet-core.service` -> `active`。
- Notes:
  - 旧前端目录备份：`/var/www/token-marzban.backup-20260228-034354`。

### 2026-02-28 token 证书回退故障回归
- [x] 复现问题特征：证书曾回退为自签 `CN=lfs.cnyirui.cn`，触发 `ERR_CERT_AUTHORITY_INVALID`。
- [x] 已恢复 token 专用 LE 证书配置并清理冲突备份配置文件。
- [x] 证书校验通过：
  - Subject: `CN=token.residential-agent.com`
  - Issuer: `Let's Encrypt E8`
  - SAN: `token.residential-agent.com`
- [x] HTTPS 可用：`https://token.residential-agent.com` -> `200`。

### 2026-02-28 V24.1 标准验收回归
- [x] V24.1 修订稿已落地：`终局草案/NeutralNet_开发说明书_实现对齐_V24.1.md`。
- [x] 回归命令通过：`npm run regression`。
- [x] 回归结果通过：`10 files / 17 tests`。
- [x] 回归日志落盘：`artifacts/regression/regression-20260228-123626.log`。
- [x] 线上验收接口全通过（`/`、`/api/healthz`、`/api/v1/project/intro`、`/api/v1/blockchain/records`、`/api/v1/blockchain/receipts`、`/api/v1/portal/admin`、`/api/v1/demo/run`）。
- [x] 证书链有效：`CN=token.residential-agent.com`，Issuer `Let's Encrypt E8`。

### 2026-02-28 V24.1 进度核对（未完成 / 未回归 / 未验收）
- [x] 文档基线确认：以 `NeutralNet_开发说明书_实现对齐_V24.1.md` 为验收标准。
- [x] 当前回归基线有效：`npm run regression` 最近一次通过（`10 files / 17 tests`）。
- [ ] 运行期 soak 证据结项：`git-kkl`（7天窗口）尚未关闭。
- [x] 自动化回归缺口已补齐并关闭：`git-l2s`（`/v1/ops/dashboard`、`/v1/a2a/handshake`、`/v1/demo/page`）。
- [x] V24.1 第8章验收清单与证据矩阵已回填并关闭：`git-ovc`。
- [x] 长周期路线图证据已落档并关闭：`git-q03`（HA/IaC/Otel/canary/10k/chaos/TC-140）。
- [x] 三个缺口接口已纳入自动化回归证据。
- Notes:
  - 本条目用于回答“当前剩余工作与验收缺口”，不替代后续功能回归执行。
  - 当前仅剩 `git-kkl`（7天 soak 时间窗）作为未结项。

### 2026-02-28 缺口任务自动收口回归
- [x] 缺口接口自动化覆盖完成：`/v1/ops/dashboard`、`/v1/a2a/handshake`、`/v1/demo/page`（`portalPagesAndRecords.test.ts`）。
- [x] 全量回归通过：`npm run regression` -> `10 files / 17 tests`。
- [x] 回归日志落盘：`codex开发/neutralnet-core/artifacts/regression/regression-20260228-123626.log`。
- [x] 10k 压测证据落盘：`codex开发/neutralnet-core/artifacts/load-test/2026-02-28T04-34-19-940Z/summary.md`（10,000 requests, `errors=0`）。
- [x] 故障/熔断链路回归通过：`tests/integration/circuitBreaker.test.ts`。
- [x] FR-015 TC-140 验证通过：`kimi开发/neutralnet/tests/e2e/test_admin_audit.py`。
- [x] 长周期证据矩阵文档已生成：`doc/long-cycle-alignment-report.md`。
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，唯一剩余项）。

### 2026-02-28 web 页面功能嵌套回归
- [x] 新增嵌套脚本语法检查通过：`node --check web/nested-modules.js`。
- [x] `web/*.html` 均已挂载 `nested-modules.css` 与 `nested-modules.js`。
- [x] 页面说明文档更新：`web/页面说明.md` 新增“功能嵌套规则（自动）”。
- [x] 线上接口抽查通过：
  - `GET /api/v1/project/intro`
  - `GET /api/v1/blockchain/status`
  - `GET /api/v1/ops/dashboard`
  - `POST /api/v1/a2a/handshake`
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，唯一剩余项）。

### 2026-02-28 web 目录替换部署在线回归
- [x] 前端目录替换发布成功：`/var/www/token-marzban`（备份：`/var/www/token-marzban.backup-20260228-134948`）。
- [x] 根站可达：`https://token.residential-agent.com` -> `200`。
- [x] 嵌套资源可达：
  - `https://token.residential-agent.com/nested-modules.js` -> `200`
  - `https://token.residential-agent.com/nested-modules.css` -> `200`
- [x] 关键页面引用正确：`/docs.html` 包含 nested css/js。
- [x] 动态嵌套功能在线验证（Playwright）：
  - `docs.html` 可展示 `project/intro`、`blockchain/status`、`ops/dashboard`、`admin/policies`、`a2a/handshake` 实时数据。
  - `index.html` 可执行闭环按钮，返回包含 session 的完整结果。
- [x] API 在线烟测通过：`/api/v1/project/intro`、`/api/v1/blockchain/status`、`/api/v1/ops/dashboard`、`POST /api/v1/demo/run`。
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，唯一剩余项）。

### 2026-02-28 web 多语言切换（10语言）回归
- [x] 语法校验通过：`node --check web/i18n.js`。
- [x] 页面注入完成：`web/*.html` 中 `i18n.js` 引用数 `29/29`。
- [x] 线上资源可达：
  - `https://token.residential-agent.com/index.html` -> `200`
  - `https://token.residential-agent.com/i18n.js` -> `200`
- [x] Playwright 页面级回归通过：
  - `index.html` 语言切换可用（`zh -> en -> pt -> ar`）。
  - `docs.html` 语言切换可用，嵌套模块标题随语言切换。
  - 阿拉伯语 RTL 校验通过：`document.documentElement.dir = rtl`，`body.rtl = true`。
- [x] 10 语言下拉项完整：`en, zh, es, fr, de, ja, ko, ru, ar, pt`。
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，仍为唯一剩余项）。

### 2026-02-28 页面替换后全量重接入回归（含 /new）
- [x] 语法校验通过：
  - `node --check web/nested-modules.js`
  - `node --check web/i18n.js`
- [x] 全量挂载校验通过（本地）：`web/**/*.html` 共 `136` 页，
  - `/nested-modules.css` = 136
  - `/i18n.js` = 136
  - `/nested-modules.js` = 136
- [x] 线上页面可达：
  - `/index.html`、`/docs.html`、`/admin_dashboard.html`、`/wallet.html` -> `200`
  - `/new/index.html`、`/new/docs.html`、`/new/admin_dashboard.html`、`/new/wallet.html` -> `200`
- [x] 线上 API 可达：
  - `GET /api/v1/project/intro` -> `200`
  - `GET /api/v1/blockchain/status` -> `200`
  - `GET /api/v1/blockchain/records?limit=5` -> `200`
  - `GET /api/v1/blockchain/receipts?limit=5` -> `200`
  - `GET /api/v1/ops/dashboard` -> `200`
  - `GET /api/v1/ops/alerts` -> `200`
  - `GET /api/v1/admin/policies` -> `200`
  - `GET /api/v1/portal/admin` -> `200`
  - `POST /api/v1/a2a/handshake` -> `200`
  - `POST /api/v1/demo/run` -> `200`
- [x] 远端全量核验通过（`/var/www/token-marzban/**/*.html`）：
  - `total_html=136`
  - `nested_css=136`
  - `i18n=136`
  - `nested_js=136`
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，仍为唯一剩余项）。

### 2026-02-28 多语言正文全量翻译回归
- [x] 语法检查通过：`node --check web/i18n.js`。
- [x] 本地 DOM 仿真回归（`jsdom`）通过：
  - 切换 `zh/pt/ar` 时，`title`、首个导航项、`h2`、首段正文均已翻译。
- [x] 线上资源发布通过：
  - `GET https://token.residential-agent.com/i18n.js` -> `200`
  - 新脚本特征存在：`CACHE_PREFIX`、`collectTextNodes`、`translate.googleapis.com`。
- [x] 线上 DOM 仿真回归（基于线上 HTML + 线上 i18n.js）通过：
  - `zh`：`h2=欢迎来到中立网`，正文段落为中文。
  - `pt`：`h2=Bem-vindo à NeutralNet`，正文段落为葡语。
  - `ar`：`h2=مرحبا بكم في نيوترال نت`，正文段落为阿语。
- [ ] `git-kkl` 7天 soak 证据结项（时间窗口未到，仍为唯一剩余项）。
- [x] 热修复校验：翻译失败不再固化英文缓存，后续切换会重试翻译（线上 i18n.js 已同步）。

### 2026-02-28 v5 静态站部署回归（v5.residential-agent.com）
- [x] DNS 生效：`dig +short v5.residential-agent.com` 返回 Cloudflare 代理地址。
- [x] HTTP 可达：`curl -I http://v5.residential-agent.com` -> `200`。
- [x] HTTPS 可达：`curl -I https://v5.residential-agent.com` -> `200`。
- [x] TLS 证书校验通过：
  - `subject=CN=v5.residential-agent.com`
  - `issuer=Let's Encrypt E7`
  - `Verify return code: 0 (ok)`
  - `notAfter=May 29 07:48:00 2026 GMT`
- [x] 全量静态页面在线回归通过：
  - 对 `/Users/cnyirui/git/projects/coin-vpn/v5` 下全部 `*.html` 循环访问 `https://v5.residential-agent.com/<path>`。
  - 结果：`ALL_HTML_200`。
- [x] 结论：v5 站点已可在线预览并满足本次发布验收。

### 2026-02-28 kimi-3d 部署回归（v6.residential-agent.com）
- [x] 本地构建通过：`npm ci`、`npm run build`（Vite 产物已生成）。
- [x] DNS 已创建：Cloudflare A 记录 `v6.residential-agent.com -> 154.37.208.72`（proxied=true）。
- [x] HTTP 可达：`curl -I http://v6.residential-agent.com` -> `200`。
- [x] HTTPS 可达：`curl -I https://v6.residential-agent.com` -> `200`。
- [x] TLS 证书校验通过：
  - `subject=CN=v6.residential-agent.com`
  - `issuer=Let's Encrypt E8`
  - `notAfter=May 29 10:48:07 2026 GMT`
- [x] 回源路由校验通过：
  - `/.well-known/acme-challenge/test-token-v6` 在线返回 `200`。
  - 已修复 `try_files \$uri` 转义导致的 500 循环重写问题。
- [x] 全量静态资源在线回归通过：
  - 对 `/Users/cnyirui/git/projects/coin-vpn/kimi-3d/app/dist` 下全部文件循环访问 `https://v6.residential-agent.com/<path>`。
  - 结果：`ALL_DIST_FILES_200`。
- [x] 结论：v6 站点发布完成，可直接在线预览。

### 2026-02-28 v5/v6 双域名可用性修复回归
- [x] 故障复现：`v5` 出现 `301` 自循环（`Location: https://v5.residential-agent.com/`），`curl -IL` 命中 `Maximum redirects followed`。
- [x] 根因定位：Nginx 配置 `try_files / /index.html;`（缺失 `$uri`）导致循环重定向。
- [x] 修复生效：`dev-projects.conf` 中受影响站点统一恢复 `try_files $uri $uri/ /index.html;`。
- [x] 修复后验证：
  - `curl -I http://v5.residential-agent.com` -> `200`
  - `curl -I https://v5.residential-agent.com` -> `200`
  - `curl -IL https://v5.residential-agent.com` -> 单跳 `200`（无循环）
  - `curl -I https://v6.residential-agent.com` -> `200`
- [x] 证书验证（v5）：
  - `subject=CN=v5.residential-agent.com`
  - `issuer=Let's Encrypt E7`
  - `notAfter=May 29 07:48:00 2026 GMT`
- [x] 结论：`v5` 与 `v6` 当前均可稳定访问。

### 2026-02-28 kimi-3d-v2 完整性对比与 v6 升级回归
- [x] 目录对比完成：`/kimi-3d` 与 `/kimi-3d-v2` 文件清单已比对。
- [x] 完整性判断证据：
  - v1 `console` 页面仅 `Overview.tsx`。
  - v2 `console` 页面共 14 个：`Overview + Projects + Endpoints + Sessions + PolicyStudio + EvidenceVault + Incidents + RiskPool + Settlements + Billing + Agents + Hosts + RBAC + AuditLogs`。
  - v2 `App.tsx` 已将 `/dashboard/*` 路由映射到独立页面组件，而非全部回退到 `Overview`。
- [x] 构建通过：`cd kimi-3d-v2/app && npm ci && npm run build`。
- [x] 发布通过：`kimi-3d-v2/app/dist` 已覆盖同步到 `/var/www/v6-residential-agent`（含备份）。
- [x] 线上可达性：
  - `https://v6.residential-agent.com` -> `200`
  - 首页加载新产物：`index-D1ouRkhJ.js`、`index-cry3Hd6q.css`
  - 新页面 chunk 可达：`Projects-BjQYuPOu.js`、`Overview-BrxTHPUV.js`、`AuditLogs-CjiuOYZU.js` 均 `200`
- [x] 旁路回归：`https://v5.residential-agent.com` 仍为 `200`，未受影响。
- [x] 结论：`v6` 已切换到更完整的 `kimi-3d-v2` 版本。

### 2026-02-28 gpt-3d-v1 发布到 v5 回归
- [x] 目录发布形态确认：`gpt-3d-v1` 根目录为静态站，`source_app` 为源码副本。
- [x] 线上替换发布完成：`/var/www/v5-residential-agent`（备份：`/var/www/v5-residential-agent.backup-20260228-124549`）。
- [x] 可达性验证：
  - `https://v5.residential-agent.com` -> `200`
  - `http://v5.residential-agent.com` -> `200`
- [x] 页面内容验证：
  - 首页已加载 `gpt-3d-v1` 内容（标题 `NeutralNet · 跨主权 AI 基础设施协议`）。
  - 首页 `Content-Length` 为 `22704`（对应新版本页面体积）。
- [x] TLS 验证：
  - `subject=CN=v5.residential-agent.com`
  - `issuer=Let's Encrypt E7`
  - `notAfter=May 29 07:48:00 2026 GMT`
- [x] 全量页面回归：
  - 遍历 `/Users/cnyirui/git/projects/coin-vpn/gpt-3d-v1/**/*.html` 并访问线上同路径。
  - 结果：`ALL_HTML_200`。
- [x] 交叉验证：`https://v6.residential-agent.com` -> `200`（未受影响）。
- [x] 结论：`v5` 已成功切换为 `gpt-3d-v1`。

### 2026-02-28 kimi-3d-v2 覆盖发布到 v6 回归
- [x] 本地构建通过：`cd kimi-3d-v2/app && npm ci && npm run build`。
- [x] 线上覆盖发布完成：
  - 备份：`/var/www/v6-residential-agent.backup-20260228-130338`
  - 目标：`/var/www/v6-residential-agent`
- [x] 首页可达：`https://v6.residential-agent.com` -> `200`。
- [x] 新构建资源可达（抽查）：
  - `/assets/index-B4QjMvhx.js` -> `200`
  - `/assets/Home-BiMdQU4k.js` -> `200`
  - `/assets/Projects-BTzPUzEx.js` -> `200`
  - `/assets/Settings-DEXtZBPr.js` -> `200`
- [x] 全量构建文件回归通过：
  - 遍历 `/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app/dist` 全文件访问线上同路径。
  - 结果：`ALL_DIST_FILES_200`。
- [x] 旁路验证：
  - `https://v5.residential-agent.com` -> `200`
  - `https://v5.residential-agent.com/security/components.html` -> `200`
- [x] 结论：`v6` 已成功切换到最新 `kimi-3d-v2` 内容。

### 2026-02-28 v6 设计优先嵌套回归
- [x] 后端回归通过：`npm test`（10 files / 18 tests passed）。
- [x] 前端构建通过：`npm run build`，产物 `index.html` 为绝对 `/assets/*`。
- [x] 深链可用：`https://v6.residential-agent.com/dashboard/projects` -> `200`。
- [x] v6 同域 API 可用：`https://v6.residential-agent.com/api/healthz` -> `200` + JSON。
- [x] 控制台概览 API 实时模式可用：Playwright 验证显示 `Live API mode`。
- [x] 变更文件定向 lint 通过（前端/后端改动文件）。
- [ ] 全量前端 lint 通过（遗留历史问题未在本次任务范围内清理）。

### 2026-02-28 v6 四轮网站逻辑+用户回归（节点模拟host）
- [x] 节点模拟输入来自 `vpn` 项目现有节点:
  - `INS-US-REALITY` (`154.36.173.97:443`)
  - `US-DIRECT-REALITY` (`75.40.140.25:443`)
  - `direct2602280001` (`75.40.140.25:443`)
- [x] 网站逻辑回归 PASS:
  - `/`, `/dashboard`, `/dashboard/projects`, `/login`, `/register`, `/api/healthz`
- [x] 用户回归 4 轮 PASS:
  - free-user-baseline
  - residential-user
  - sha-user-fallback-region
  - compat-alias-user（别名字段兼容）
- [x] 区块/账本回查 PASS（每轮包含）:
  - `GET /api/v1/ledger/:clientId`
  - `GET /api/v1/audit/receipts/:sessionId`
  - `GET /api/v1/blockchain/records`
  - `GET /api/v1/blockchain/receipts`
- 证据:
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260228T142503.json`
  - `/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260228T142503.md`

### 2026-02-28 gpt-3d 发布到 v5 + Console 路由清洗回归
- [x] 文档对齐完成：已读取 `DELIVERY_NOTES.md` 与 IA 文档，确认 Console 目标为目录式 `/dashboard/.../`。
- [x] 链接一致性回归通过：
  - `gpt-3d/dashboard/**/*.html` 中遗留 `endpoints.html/sessions.html/events.html/...` 已清除。
  - 统一结果：Console 内链使用 `/dashboard/.../` 绝对路径。
  - 路由存在性检查：`ALL_DASHBOARD_ROUTES_EXIST`。
- [x] 缺失模块路由补齐：
  - 新增 `dashboard/reports/`、`dashboard/kyc/`、`dashboard/treasury/`、`dashboard/disputes/`、`dashboard/notifications/`。
- [x] Three.js 本地依赖回归通过：
  - `vendor/three` 已落盘（含 `three.min.js`、`EffectComposer.js`、`BokehPass.js`、`SSAOPass.js` 等）。
  - `index.html` 与 `en/index.html` 已改为本地 `vendor/` 脚本引用。
  - 在线资源验证：`/vendor/three/build/three.min.js`、`/vendor/three/examples/js/postprocessing/EffectComposer.js` 均 `200`。
- [x] v5 在线关键路径回归通过（全部 `200`）：
  - `/`、`/en/`、`/dashboard/`
  - `/dashboard/endpoints/`、`/dashboard/endpoints/detail/`
  - `/dashboard/sessions/trace/`
  - `/dashboard/billing/invoice/`
  - `/dashboard/incidents/rca/`
  - `/dashboard/reports/`、`/dashboard/kyc/`、`/dashboard/treasury/`、`/dashboard/disputes/`、`/dashboard/notifications/`
- [x] v5 页面内容抽检通过：
  - `/dashboard/` 不再出现 `href="endpoints.html"` 与 `href="events.html"`。
  - `/dashboard/` 已存在 `href="/dashboard/endpoints/"` 与 `href="/dashboard/incidents/"`。
- [x] v6 旁路回归通过：
  - `https://v6.residential-agent.com` 返回 `200`。
  - v6 首页静态资源可达（抽样 `/assets/index-DdrjJGqL.js` 返回 `200`）。
- [x] TLS 回归通过：
  - `v5` 证书 `CN=v5.residential-agent.com`。
  - `v6` 证书 `CN=v6.residential-agent.com`。
- [x] 结论：本次发布完成，满足“发布到 v5 + 不影响 v6 + Console 内链统一 `/dashboard/.../`”。

### 2026-02-28 v5 dashboard 深链补丁回归
- [x] 深链回退缺陷已修复：`/dashboard/*/` 不再回落到 Landing 首页。
- [x] 源站直连（SNI=v5）标题验证通过：
  - `/dashboard/endpoints/` -> `端点 · NeutralNet`
  - `/dashboard/endpoints/detail/` -> `端点详情 · NeutralNet`
  - `/dashboard/sessions/trace/` -> `会话追踪 · NeutralNet`
  - `/dashboard/incidents/` -> `事件中心 · NeutralNet`
  - `/dashboard/incidents/rca/` -> `事件 RCA · NeutralNet`
- [x] 公网域名深链验证通过（全部 `200`）：
  - `/dashboard/endpoints/`、`/dashboard/endpoints/detail/`
  - `/dashboard/sessions/trace/`
  - `/dashboard/incidents/`、`/dashboard/incidents/rca/`
  - `/dashboard/reports/`、`/dashboard/kyc/`、`/dashboard/treasury/`、`/dashboard/disputes/`、`/dashboard/notifications/`
- [x] 页面内容回归通过：上述页面均不包含旧式 `href="*.html"` Console 链接。
- [x] 配置一致性修复完成：`sites-enabled/dev-projects.conf` 已与 `sites-available` 对齐；重复备份配置已移出 `sites-enabled`。
- [x] 旁路验证：`https://v6.residential-agent.com` 仍 `200`。

### 2026-03-01 v6 多语言更新回归（本地+线上）
- [x] 前端构建通过：kimi-3d-v2/app npm run build。
- [x] 发布通过：scripts/deploy_v6_nested.sh（前后端同步 + 服务重启 + 健康检查）。
- [x] 本地 split-origin 四轮回归通过（4/4）：
  - 报告：doc/reports/v6-4round-regression-20260301T042355-local.{json,md}
- [x] 线上 same-origin 四轮回归通过（4/4）：
  - 报告：doc/reports/v6-4round-regression-20260301T042510-server-postdeploy.{json,md}
- [x] 节点模拟来源：/Users/cnyirui/git/projects/vpn（ins_shadowrocket_node_uri.txt / ins_shadowrocket.conf / deployment record）。
- Notes:
  - 回归脚本已支持前端与 API 分离基址，便于本地前端联线上后端验证。
- [x] 线上多语言资源抽查通过：`/assets/index-B6O1S0uP.js` 包含 English/中文/Français/Deutsch/Español/Русский/Português/Italiano/العربية/हिन्दी。

### 2026-03-01 v3 新原型刷新回归
- [x] 重新构建并发布 v6 成功（deploy_v6_nested.sh 全流程通过）。
- [x] 线上四轮回归通过（4/4）：doc/reports/v6-4round-regression-20260301T053828-server-v3update.{json,md}
- [x] 网站与后端嵌套检查通过（首页/dashboard/dashboard/projects + /api/healthz）。

### 2026-03-01 文档状态纠偏回归
- [x] beads 对账通过：
  - `git-1nr=closed`
  - `git-8sr=closed`
  - `git-kkl=in_progress`
- [x] `doc/PROJECT_SUMMARY.md` 已移除过时状态：
  - `git-1nr` 不再显示进行中
  - `git-8sr` 不再显示开放中
- [x] `docs/TASK_RECORD.md` 活跃任务分区已仅保留真实活跃任务（`git-kkl`）。
- [x] 在线健康检查通过：
  - `token/v5/v6` 首页 `200`
  - `token/v6` 的 `/api/healthz` 返回 `ok`
  - `token-neutralnet-core.service` 与 `nginx` 均 `active`
- [x] TLS 抽检通过（token/v5/v6 证书有效期均至 2026-05-29）。

### 2026-03-01 服务器/域名/账号维护台账回归
- [x] 时间序文档扫描完成：`docs/*.md`、`doc/*.md`、`key/server/projects/20260228-002701-coin-vpn-token.md`。
- [x] 前台可达性通过（全部 `200`）：
  - `token` 首页/`docs.html`/`admin_dashboard.html`
  - `v5` 首页/`/dashboard/`
  - `v6` 首页/`/dashboard/`
- [x] 后台/API 可达性通过：
  - `token/v6 /api/healthz` -> `200 + {"status":"ok"...}`
  - `token /api/v1/admin/policies` -> `200`
  - `token /api/v1/portal/admin` -> `200`
- [x] 服务器运行态通过（`154.37.208.72`）：
  - `nginx` = `active`
  - `token-neutralnet-core.service` = `active`
  - 监听端口 `80/443/18110`
  - Nginx 路由与文档一致（token/v6 含 `/api -> 127.0.0.1:18110`）
- [x] TLS 抽检通过：
  - token: `May 29 02:25:37 2026 GMT`
  - v5: `May 29 07:48:00 2026 GMT`
  - v6: `May 29 10:48:07 2026 GMT`
- [x] Cloudflare 记录核验通过：
  - zone `residential-agent.com` 可读
  - `token/v5/v6` A 记录存在且目标 `154.37.208.72`
- [x] 凭据形态风险已记录：
  - `cloudflare-token` 在 `user/tokens/verify` 返回 `Invalid API Token`，需后续治理。

### 2026-03-07 域名切换回归（residential-agent.com / v6 / nayun.site）
- [x] Cloudflare DNS：`nayun.site` apex A 记录创建成功（`154.37.208.72`，proxied=true）。
- [x] Nginx 语法与重载通过：`nginx -t && systemctl reload nginx`。
- [x] `residential-agent.com` 回归通过：
  - `/` -> `200`，title=`NeutralNet V9`
  - `/dashboard/projects` -> `200`
  - `/api/healthz` -> `200`（`neutralnet-core`）
- [x] `v6.residential-agent.com` 回归通过：
  - `/` -> `200`，title=`NeutralNet V9`
  - `/dashboard/projects` -> `200`
  - `/api/healthz` -> `200`
- [x] `nayun.site` 回归通过（浏览器 UA）：
  - `/` -> `200`，title=`Residential-Ip`
  - `/api/healthz` -> `200`
- [x] TLS 验证：
  - `residential-agent.com` 证书：`CN=residential-agent.com`，issuer=`Let's Encrypt E7`
  - `v6.residential-agent.com` 证书：`CN=residential-agent.com`，issuer=`Let's Encrypt E7`
  - `nayun.site` 证书：`CN=nayun.site`，issuer=`Let's Encrypt E7`
- [x] 配置清理：`sites-enabled` 备份配置已移出，避免重复 `server_name` 干扰生效链路。
- [x] 风险说明：`residential-agent.com` zone 当前 `paused=true`，故未启用 Origin 证书作为公网证书；已采用公网受信任证书保障可访问。

### 2026-03-07 zone 启用后二次回归
- [x] Cloudflare 状态验证通过：`residential-agent.com` 已 `paused=False`。
- [x] 域名可用性通过：
  - `https://residential-agent.com/`、`/dashboard/projects`、`/api/healthz` -> `200`
  - `https://v6.residential-agent.com/`、`/dashboard/projects`、`/api/healthz` -> `200`
  - `https://nayun.site/`、`/api/healthz` -> `200`
- [x] 公网 TLS 验证通过：
  - `residential-agent.com` CN=`residential-agent.com`（LE E7）
  - `v6.residential-agent.com` CN=`v6.residential-agent.com`（LE E8）
  - `nayun.site` CN=`nayun.site`（LE E7）
- [x] 源站 TLS 验证通过（服务器本机 127.0.0.1 SNI）：
  - `residential-agent.com` -> Cloudflare Origin
  - `nayun.site` -> Cloudflare Origin
  - `v6.residential-agent.com` -> LE E8
- [x] 结论：zone 启用后链路已稳定；`residential-agent.com` 与 `nayun.site` 的证书策略按目标生效，`v6` 保持公网可验证。

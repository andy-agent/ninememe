# Change Record - coin-vpn

## Entry Template
- Date:
- Change:
- Reason:
- Scope:
- Risk and Rollback:

## Entries
### 2026-02-27
- Change: standardized project memory structure created at /doc.
- Reason: enable clear source traceability and regression rollback history.
- Scope: documentation bootstrap and migration path normalization.
- Risk and Rollback: low risk; revert by removing symlink and moving directory back if required.

### 2026-02-27 文档整理归并
- Change: 增加项目文档自动整理产物（项目说明/开发记录/文档清单/需求文档索引）。
- Reason: 将散落文档统一收敛到 `/doc`，降低后续检索与交接成本。
- Scope: 仅文档索引与归档，不改动原始业务代码。
- Risk and Rollback: 低风险；删除自动生成文件即可回滚。

### 2026-02-27 旧路径软连接移除
- Change: 移除 legacy 兼容软连接，统一 canonical 路径执行。
- Reason: 防止路径漂移与误用旧路径。
- Scope: 路径与配置更新，不涉及业务逻辑代码。
- Risk and Rollback: 若需回滚，可重建相同软连接指向 canonical 路径。

### 2026-02-27 Neutralnet 环境路径修复
- Change: 重建 `kimi开发/neutralnet/.venv312` 并重新安装 `requirements.txt`。
- Reason: 旧 shebang 指向 `/Users/cnyirui/coin-vpn`，软链删除后不可执行。
- Scope: Python 运行环境与依赖恢复。
- Risk and Rollback: 低风险；可再次重建 `.venv312`。

### 2026-02-27 检索快照与文档记录补齐
- Change: 新增目录与 Markdown 资产快照，并补齐 `run/change/regression` 记录条目。
- Reason: 按规则固化当前进度，确保后续会话可直接复用检索结果与回归证据。
- Scope: `doc/` 目录文档更新（不涉及业务代码）。
- Risk and Rollback: 风险低；如需回滚可删除本次新增段落并恢复到上一个版本。

### 2026-02-27 迁移/上线记录对齐
- Change: 将本地迁移状态与服务器同步状态写入项目文档基线。
- Reason: 保证项目级可追溯记录与当前真实运行态一致。
- Scope: 文档更新（project/run/change/regression records）。
- Risk and Rollback: 低风险；仅文档追加，回滚可删除本段记录。

### 2026-02-27 NeutralNet FR-014/FR-015 功能补齐
- Change: 新增 A2A 协议兼容适配层与管理后台策略审计/版本回滚能力，并补充契约与 E2E 测试。
- Reason: 收口剩余功能域，完成 15/15 需求实现并形成可验证回归证据。
- Scope: `kimi开发/neutralnet` 的 `control_plane`、`policy`、`tests` 与交付文档。
- Risk and Rollback: 中低风险；若线上发现兼容问题，可回滚到上一版本策略写入逻辑并禁用新增接口。

### 2026-02-28 token.residential-agent.com 部署上线
- Change: 新建 `token.residential-agent.com` 域名并发布前后端：前端静态站 + 后端 NeutralNet Core API（`/api` 反向代理）。
- Reason: 满足用户新增子域名并在开发服务器完成前后端部署的要求。
- Scope: Cloudflare DNS、154 服务器 systemd 服务（`token-neutralnet-core.service`）、Nginx 路由与 `key/server` 记录。
- Risk and Rollback: 中低风险；回滚可移除 Nginx server block、停止/禁用该 systemd 服务并删除对应 DNS 记录。

### 2026-02-28 token 证书与需求闭环补齐
- Change:
  - 修复 `token.residential-agent.com` TLS 证书，改为该域名独立 Let’s Encrypt 证书。
  - 后端 `discover` 增加 `needsResidential`、`needsSha` 路由参数和家庭IP能力筛选。
  - 新增区块链发布状态 API：`GET /v1/blockchain/status`。
  - 新增闭环演练 API：`POST /v1/demo/run`，以及前端验证页：`GET /v1/demo/page`。
  - 增加单元/集成测试覆盖上述能力。
- Reason: 解决证书不可用问题，并回应“区块链发布测试闭环”和“家庭IP节点如何在前后端体现”的缺口。
- Scope:
  - 代码: `codex开发/neutralnet-core/src/*` 与 `tests/*`。
  - 运维: 154 服务器 `nginx` + `certbot` + `token-neutralnet-core.service`。
  - 文档: `doc/需求文档/README.md`、运行/变更/回归记录。
- Risk and Rollback:
  - 风险中等（涉及线上证书与接口新增）。
  - 回滚方式:
    1. Nginx token server block 恢复到旧证书配置并 reload。
    2. 回滚 `neutralnet-core` 到上一版并重启服务。
    3. 保留新证书文件，不影响旧回滚路径。

### 2026-02-28 token 门户逻辑重构（前后端嵌套）
- Change:
  - 新增后端数据接口：
    - `GET /v1/project/intro`
    - `GET /v1/blockchain/records`
    - `GET /v1/blockchain/receipts`
    - `GET /v1/portal/admin`（后台页面）
  - 新增服务层查询能力：项目介绍、账本记录聚合、审计回执查询。
  - 新建前端门户静态站：`codex开发/neutralnet-portal`，包含嵌套导航与模块化页面：
    - 前端页面：项目介绍、区块链记录查询、闭环流程演练
    - 后端页面：运维看板、策略与审计、后台控制台嵌套
  - 线上替换根站点：`/var/www/token-marzban` 已替换为新门户（旧站已备份）。
- Reason: 用户确认现有前端逻辑不正确，要求严格按需求文档重做前后端页面设计逻辑并整体嵌套跑通。
- Scope:
  - 代码：`codex开发/neutralnet-core`、`codex开发/neutralnet-portal`
  - 部署：154 服务器前端目录替换 + 后端服务重启
  - 测试：新增集成测试 `portalPagesAndRecords`
- Risk and Rollback:
  - 风险中等（覆盖根站前端与API扩展）。
  - 回滚方式：
    1. 前端目录回滚到 `/var/www/token-marzban.backup-20260228-034354`。
    2. 后端代码回滚到上一版并重启 `token-neutralnet-core.service`。

### 2026-02-28 V24.1 修订与验收口径切换
- Change:
  - 新增并发布 `终局草案/NeutralNet_开发说明书_实现对齐_V24.1.md`。
  - 修复 V24 的 6 项差距（路径、回归结果、回归命令、Postgres 状态、扩展接口、验收清单）。
  - 明确 V24.1 为当前实现验收标准并完成一次全量验收执行。
- Reason: 用户要求统一标准并以修订稿判定“开发是否完成”。
- Scope:
  - 文档：V24.1 规范、`doc/` 需求索引与运行/回归记录
  - 验证：本地回归与线上关键接口 + 证书链校验
- Risk and Rollback:
  - 风险低（本次以文档标准化与验收证据为主）。
  - 若需回滚验收口径，可恢复引用到旧 V24 文档（不建议）。

### 2026-02-28 进度审计与遗留项建档
- Change:
  - 新增“V24.1 进度核对”记录到 `doc/run-record.md` 与 `doc/regression-record.md`。
  - 新建 beads 遗留任务：`git-l2s`（接口自动化回归补齐）、`git-ovc`（验收清单与证据矩阵回填）。
  - 新建 beads 史诗任务：`git-q03`（对齐开发流程长周期未落地项）。
- Reason: 用户要求基于文档明确“未完成项”与“未回归/未验收通过项”，并形成可追踪记录。
- Scope: 文档与任务跟踪层（`doc/*` + `bd`），未修改业务代码。
- Risk and Rollback: 低风险；若需回滚可删除本次追加条目并关闭新增 issue。

### 2026-02-28 缺口任务自动收口（代码+文档）
- Change:
  - 在 `portalPagesAndRecords` 集成测试中新增 `ops/dashboard`、`a2a/handshake`、`demo/page` 覆盖。
  - 修复 `scripts/load_test.mjs` 在 `amount` 模式下的参数构建错误，支持稳定 10k 请求压测。
  - 新增 runbook：`codex开发/neutralnet-core/docs/oncall-runbook.md`。
  - 新增长周期证据矩阵：`doc/long-cycle-alignment-report.md`。
  - 更新 V24.1 文档：回归结果改为 `17 tests`，验收清单勾选并补充证据矩阵。
- Reason: 按用户要求自动完成已识别缺口任务并形成可审计证据。
- Scope:
  - 代码：`neutralnet-core/tests`、`neutralnet-core/scripts`、`终局草案/V24.1`
  - 文档：`doc/run-record.md`、`doc/regression-record.md`、`doc/change-record.md`
- Risk and Rollback:
  - 风险低到中（涉及测试与压测脚本行为）。
  - 回滚方式：恢复上述文件到前一版本并重跑 `npm run regression` 验证。

### 2026-02-28 缺口任务关闭状态更新
- Change: 关闭 `git-l2s`、`git-ovc`、`git-q03`，仅保留 `git-kkl` 时间窗任务。
- Reason: 自动收口动作已完成并具备对应证据。
- Scope: beads 任务状态与 `doc/` 记录同步。
- Risk and Rollback: 低风险；如需恢复可重新打开对应 issue 并追加说明。

### 2026-02-28 web 静态页面功能嵌套
- Change:
  - 新增 `web/nested-modules.js` 与 `web/nested-modules.css`。
  - 批量为 `web/*.html` 注入嵌套脚本与样式引用。
  - 更新 `web/页面说明.md`，固化页面 -> 功能嵌套映射。
- Reason: 用户要求在本地静态页基础上自动嵌套后端能力并按 md 规则落地。
- Scope: `web/` 静态前端资产与项目记录文档。
- Risk and Rollback:
  - 风险中低（主要为前端展示层变更）。
  - 回滚方式：移除 html 中 `nested-modules` 引用并删除新增 `nested-modules.*` 文件。

### 2026-02-28 web 目录替换线上部署
- Change:
  - 将本地 `/Users/cnyirui/git/projects/coin-vpn/web` 直接替换发布到线上 `/var/www/token-marzban`。
  - 发布前创建备份：`/var/www/token-marzban.backup-20260228-134948`。
  - 完成在线可达性与动态嵌套功能回归（含 Playwright 页面级验证）。
- Reason: 用户明确要求“web 目录直接替换部署并在线回归”。
- Scope: 154 服务器前端静态目录 + 项目记录文档更新。
- Risk and Rollback:
  - 风险中等（线上前端直接替换）。
  - 回滚方式：`rsync` 或 `cp -a` 将备份目录恢复为当前 `token-marzban`，无需变更后端服务。

### 2026-02-28 web 多语言版本（10语言）
- Change:
  - 新增 `web/i18n.js`，实现统一语言管理、标题/文案翻译、placeholder 翻译、本地存储语言偏好与 DOM 动态更新。
  - 支持 10 种语言：`en/zh/es/fr/de/ja/ko/ru/ar/pt`，并对阿拉伯语启用 RTL。
  - 更新 `web/style.css`，新增语言切换器样式与 RTL 导航间距规则。
  - 批量更新 `web/*.html`，注入 `<script src="i18n.js" defer></script>`。
  - 发布到 token 前端目录并完成线上回归。
- Reason: 按用户要求在现有页面基础上提供可任意切换的多语言体验，并完成上线验证。
- Scope: `web/` 静态前端资产 + 154 服务器 `/var/www/token-marzban`。
- Risk and Rollback:
  - 风险中低（前端展示层变更，不影响后端接口）。
  - 回滚方式：恢复 `/var/www/token-marzban.backup-20260228-140336`，或移除 HTML 中 `i18n.js` 引用并回退 `style.css` / `i18n.js`。

### 2026-02-28 页面替换后全量重处理与后端接入
- Change:
  - 重写 `web/nested-modules.js`，升级为“全页面接入策略”：
    - 全页面默认接入 `project/intro + blockchain/status`
    - `admin_*` 页面追加 records/receipts + ops/policies + backend iframe
    - `host_*` 页面追加 flow + records + ops
    - 区块链/财务相关页面追加 records + ops
    - `docs.html` 接入完整链路（intro/records/flow/ops/embed）
  - 批量处理 `web/**/*.html`（含 `web/new/`）统一挂载：
    - `/nested-modules.css`
    - `/i18n.js`
    - `/nested-modules.js`
  - 恢复并同步语言切换样式：`web/style.css`、`web/new/style.css`。
  - 更新 `web/页面说明.md`，补充“全量接入规则”。
- Reason: 页面被新增与替换后，原先接入内容失效，需要按最新页面说明重新全量接入后端并确保线上可用。
- Scope: `web/` 静态前端资产 + 154 服务器 `/var/www/token-marzban`。
- Risk and Rollback:
  - 风险中等（一次性覆盖 136 页面挂载与接入策略）。
  - 回滚方式：恢复 `/var/www/token-marzban.backup-20260228-143246`。

### 2026-02-28 i18n 正文全量翻译修复
- Change:
  - 重写 `web/i18n.js`，将翻译策略升级为：
    - 全页面文本节点遍历（非 `pre/code/script/style/textarea/iframe`）
    - 手工词典优先
    - 自动翻译 API 兜底（`translate.googleapis.com`）
    - 本地缓存（`localStorage`）减少重复请求
    - 保持阿拉伯语 RTL
  - 同步 `web/new/i18n.js`。
- Reason: 修复“语言切换后正文仍英文”的核心缺陷，满足全量语言切换预期。
- Scope: 前端 `web/i18n.js` 与线上静态站同名脚本发布。
- Risk and Rollback:
  - 风险中等（引入外部翻译请求与缓存逻辑）。
  - 回滚方式：恢复 `/var/www/token-marzban/i18n.js.backup-20260228-144643`。
- Hotfix note: i18n auto-translate fallback no longer caches original English on transient API errors; next language switch will retry translation.

### 2026-02-28 v5 静态站部署（v5.residential-agent.com）
- Change:
  - 新增域名路由：`v5.residential-agent.com` 指向 v5 静态站目录 `/var/www/v5-residential-agent`。
  - 发布 `/Users/cnyirui/git/projects/coin-vpn/v5` 全量静态资源到服务器。
  - 配置并启用 TLS 证书（Let's Encrypt）。
- Reason:
  - 满足“将 `/v5` 页面部署到独立预览域名”的验收要求。
- Scope:
  - DNS（Cloudflare 记录）
  - Nginx 站点配置（`dev-projects.conf`）
  - 服务器静态目录（`/var/www/v5-residential-agent`）
  - 证书目录（`/etc/letsencrypt/live/v5.residential-agent.com`）
- Risk and Rollback:
  - 风险中等（涉及线上 Nginx 路由与证书）。
  - 回滚方式：
    - 移除 Nginx 对 `v5.residential-agent.com` 的 server block 并重载；
    - 恢复前一版 `sites-enabled/dev-projects.conf`；
    - 删除或停用 DNS 记录；
    - 保留 `/var/www/v5-residential-agent` 作为离线备份。

### 2026-02-28 kimi-3d 静态站部署（v6.residential-agent.com）
- Change:
  - 新增域名路由：`v6.residential-agent.com` 指向 `/var/www/v6-residential-agent`。
  - 将 `/Users/cnyirui/git/projects/coin-vpn/kimi-3d/app` 构建产物 `dist/` 全量发布到服务器。
  - 新签发并启用 TLS 证书（Let's Encrypt）用于 v6 独立域名。
  - 清理 `sites-enabled` 下误加载备份配置文件，减少同名 server 块冲突。
- Reason:
  - 满足“读取 `/kimi-3d` 并部署为 `https://v6.residential-agent.com`”的验收要求。
- Scope:
  - DNS（Cloudflare 记录）
  - Nginx 站点配置（`dev-projects.conf`）
  - 服务器静态目录（`/var/www/v6-residential-agent`）
  - 证书目录（`/etc/letsencrypt/live/v6.residential-agent.com`）
- Risk and Rollback:
  - 风险中等（涉及线上 Nginx 路由与证书切换）。
  - 回滚方式：
    - 移除 v6 server block 并重载 nginx；
    - 删除 `v6` DNS 记录；
    - 恢复发布前目录备份或重新同步旧版本静态文件。

### 2026-02-28 v5 重定向循环修复（v5/v6 双可用）
- Change:
  - 修复 `dev-projects.conf` 中错误的 `try_files / /index.html;`。
  - 恢复为 `try_files $uri $uri/ /index.html;` 并重载 nginx。
- Reason:
  - 解决 `v5.residential-agent.com` 无法打开（301 自循环）问题，并确保 `v6` 同时可访问。
- Scope:
  - 服务器 Nginx 配置：`/etc/nginx/sites-available/dev-projects.conf`
  - 生效配置：`/etc/nginx/sites-enabled/dev-projects.conf`
- Risk and Rollback:
  - 风险低到中（静态路由行为修复）。
  - 回滚方式：
    - 使用备份 `dev-projects.conf.bak_fix_tryfiles_*` 恢复并重载 nginx。

### 2026-02-28 v6 升级为 kimi-3d-v2 完整版
- Change:
  - 对比确认 `kimi-3d-v2/app` 为更完整实现（console 多页面 + 路由完善）。
  - 将 v6 发布源从 `kimi-3d/app` 切换为 `kimi-3d-v2/app`。
  - 发布前备份线上目录：`/var/www/v6-residential-agent.backup-20260228-124014`。
  - 同步新构建产物到 `/var/www/v6-residential-agent`。
- Reason:
  - 用户要求基于目录差异判断完整版本并更新 v6。
- Scope:
  - 本地目录：`/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app`
  - 线上目录：`/var/www/v6-residential-agent`
  - 线上域名：`v6.residential-agent.com`
- Risk and Rollback:
  - 风险中低（静态站发布替换）。
  - 回滚方式：
    - 直接恢复备份目录 `v6-residential-agent.backup-20260228-124014` 并校验首页与资源返回码。

### 2026-02-28 v5 切换发布源为 gpt-3d-v1
- Change:
  - 将 `v5.residential-agent.com` 的静态内容从旧 `v5` 版本替换为 `gpt-3d-v1`。
  - 线上目录 `/var/www/v5-residential-agent` 已全量覆盖同步。
  - 发布前创建备份：`/var/www/v5-residential-agent.backup-20260228-124549`。
- Reason:
  - 用户明确要求“将 `/gpt-3d-v1` 发布为 `https://v5.residential-agent.com`”。
- Scope:
  - 本地目录：`/Users/cnyirui/git/projects/coin-vpn/gpt-3d-v1`
  - 线上目录：`/var/www/v5-residential-agent`
  - 线上域名：`v5.residential-agent.com`
- Risk and Rollback:
  - 风险中低（静态站替换发布）。
  - 回滚方式：
    - 恢复备份目录 `v5-residential-agent.backup-20260228-124549`；
    - 验证 `v5` 根路径与关键页面返回 `200`。

### 2026-02-28 v6 覆盖更新为最新 kimi-3d-v2
- Change:
  - 基于用户更新内容，重新构建并覆盖发布 `kimi-3d-v2/app/dist` 到 `v6` 线上目录。
  - 发布前备份：`/var/www/v6-residential-agent.backup-20260228-130338`。
- Reason:
  - 用户明确要求“`/kimi-3d-v2` 已更新，覆盖更新到 `https://v6.residential-agent.com`”。
- Scope:
  - 本地目录：`/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app`
  - 线上目录：`/var/www/v6-residential-agent`
  - 线上域名：`v6.residential-agent.com`
- Risk and Rollback:
  - 风险中低（静态站覆盖发布）。
  - 回滚方式：
    - 恢复目录 `v6-residential-agent.backup-20260228-130338`；
    - 验证 `v6` 首页与关键资源返回 `200`。

### 2026-02-28 v6 设计优先对齐 + 前后端嵌套闭环
- Change:
  - 前端 `vite` 构建基路径改为绝对根路径，修复 `/dashboard/*` 直链资源加载失败。
  - 控制台 `Overview` 从纯 mock 改为 API 驱动（`/api/v1/ops/dashboard`、`/api/v1/ops/alerts`、`/api/v1/ops/hosts`）。
  - 后端新增 `GET /v1/ops/hosts`，并兼容 `needsSHA` / snake_case 路由参数写法。
  - 新增自动化脚本 `scripts/deploy_v6_nested.sh`，支持本地+服务器一键部署与回归。
  - 服务器 `v6.residential-agent.com` 增加 `/api/` 反向代理至 `127.0.0.1:18110`。
- Scope: `kimi-3d-v2/app`、`codex开发/neutralnet-core`、154 服务器 Nginx。
- Risk and Rollback:
  - 若异常可回滚前端目录至先前 dist 版本；
  - 后端接口可回滚到上一个部署目录并重启服务；
  - Nginx 可回滚 `dev-projects.conf` 备份并 reload。

### 2026-02-28 新增 v6 四轮自动回归脚本
- Change: 新增 `scripts/run_v6_4round_regression.mjs`。
- Purpose: 读取 `vpn` 项目既有节点并模拟 host 输入，执行 4 轮网站逻辑与用户回归。
- Scope:
  - 网站逻辑检查（关键前端路由 + `/api/healthz`）
  - 用户闭环调用（discover/handshake/invoke/close/settle）
  - 链上/账本证据回查（ledger/receipt/records/receipts）
- Output: `doc/reports/v6-4round-regression-*.json|md`

### 2026-02-28 gpt-3d 上线 v5 + Console 链接一致性重构
- Change:
  - 发布源由 `gpt-3d-v1` 升级为 `gpt-3d` 最新目录，并覆盖到 `v5.residential-agent.com`。
  - Console 全量内链从遗留 `*.html` 重构为目录式绝对路径 `/dashboard/.../`。
  - 新增 `dashboard/reports|kyc|treasury|disputes|notifications` 路由页，避免统一后出现空路由。
  - `index.html` 与 `en/index.html` 的 Three.js 依赖由 jsDelivr CDN 改为本地 `vendor/three/`。
- Reason:
  - 满足用户“发布 `/gpt-3d` 到 v5、内部导航彻底统一 `/dashboard/.../`、且不影响 v6”的要求。
  - 避免 CDN 受限导致 V9 Stage 依赖加载失败。
- Scope:
  - 本地目录：`/Users/cnyirui/git/projects/coin-vpn/gpt-3d`
  - 线上目录：`/var/www/v5-residential-agent`
  - 域名：`v5.residential-agent.com`（主变更），`v6.residential-agent.com`（旁路验证）
- Risk and Rollback:
  - 风险中低（静态内容替换 + 链接重构）。
  - 回滚方式：
    - 服务器回滚目录：`/var/www/v5-residential-agent.backup-20260228-224515`；
    - 保持 Nginx 配置不变，仅恢复静态目录并 reload nginx。

### 2026-02-28 v5 Nginx dashboard 深链路由修正
- Change:
  - 修正 v5 站点 Nginx 路由：将 section fallback 正则中的 `dashboard` 移除。
  - 增加 dashboard 目录深链 rewrite：`/dashboard/<path>/` 映射到 `/dashboard/<path>/index.html`。
  - 同步 `sites-available` 到 `sites-enabled`，并移除 `sites-enabled` 中冲突备份文件。
- Reason:
  - 修复发布后 `/dashboard/*/` 深链误回退首页的问题，确保 `/dashboard/.../` 路由可直接访问模块页。
- Scope:
  - 服务器配置文件：`/etc/nginx/sites-available/dev-projects.conf`
  - 生效配置：`/etc/nginx/sites-enabled/dev-projects.conf`
- Risk and Rollback:
  - 风险低（Nginx 路由规则调整）。
  - 回滚方式：恢复 `dev-projects.conf.bak_v5_dashboard_route_*` 或 `dev-projects.conf.bak_v5_dashboard_rewrite_*` 并 reload nginx。

### 2026-03-01 v6 多语言原型并入与回归脚本增强
- Change:
  - 合并 v3 多语言资源到 kimi-3d-v2/app（新增 10 个语种资源目录并扩展语言切换菜单）。
  - 保留 v2 的 API 驱动控制台逻辑，避免回退到 mock-only Overview。
  - 增强 scripts/run_v6_4round_regression.mjs：支持 split-origin/same-origin、显式用户与区块模拟数据、vpn 节点 host 模拟报告化。
  - 发布到 v6 并执行本地/线上四轮回归。
- Reason: 用户要求以 v3 多语言原型更新 v6，并完成本地和服务器自动化回归。
- Scope: kimi-3d-v2/app、scripts/run_v6_4round_regression.mjs、doc/reports、docs/*。
- Risk and Rollback:
  - 风险中低（前端展示与回归脚本变更）。
  - 回滚方式：恢复 kimi-3d-v2/app 变更前版本并重新执行 deploy_v6_nested.sh。

### 2026-03-01 v3 原型刷新发布
- Change:
  - 更新源切换为 /kimi-3d-v3-多国语言版本/app（最新原型）。
  - 同步多语言资源与导航文案到运行前端。
  - 复用既有后端嵌套链路并重新发布 v6。
- Reason: 用户要求按最新 v3 多语言原型进行更新发布。
- Scope: kimi-3d-v2/app（i18n + Navigation）与线上 v6 发布。
- Risk and Rollback:
  - 风险中低（前端资源替换）。
  - 回滚方式：恢复此前 dist 并执行 deploy_v6_nested.sh。

### 2026-03-01 coin-vpn 文档状态清理
- Change:
  - 修正 `doc/PROJECT_SUMMARY.md` 过时任务状态（`git-1nr`、`git-8sr`）。
  - 重写 `docs/TASK_RECORD.md` 的活跃任务分区，移除 closed 任务误挂。
  - 新增本次在线核验证据到 `docs/development-log.md` 与 `docs/regression-report.md`。
- Reason:
  - 用户要求核查 `/coin-vpn` 全量业务文档并清除过时信息，确保项目状态口径正确。
- Scope:
  - `doc/PROJECT_SUMMARY.md`
  - `docs/TASK_RECORD.md`
  - `docs/development-log.md`
  - `docs/regression-report.md`
  - `doc/run-record.md`、`doc/regression-record.md`、`doc/task-record.md`、`doc/task-review.md`
- Risk and Rollback:
  - 低风险（文档与记录修订）。
  - 回滚方式：恢复修订前版本，但会重新引入任务状态漂移。

### 2026-03-01 服务器/域名/账号长期维护台账更新
- Change:
  - 更新 `docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md`：
    - 补充 Cloudflare 域名管理信息（账号标识、Zone、NS、凭据文件路径）。
    - 补充业务前后台账号现状（当前为“无独立登录账号”）。
    - 回填 token/v5/v6 域名、API、SSH、Nginx 路由、TLS、Cloudflare DNS 的实测结果。
  - 同步本次证据到 canonical 与 `doc` 运行/回归/任务文档。
- Reason:
  - 用户要求从 md 中提取并验证“服务器、域名、管理账号、后台、前台”信息，形成可长期维护文档。
- Scope:
  - `docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md`
  - `docs/development-log.md`
  - `docs/regression-report.md`
  - `doc/run-record.md`
  - `doc/regression-record.md`
  - `doc/task-record.md`
  - `doc/task-review.md`
  - `docs/TASK_RECORD.md`
  - `doc/PROJECT_SUMMARY.md`
- Risk and Rollback:
  - 低风险（文档层变更，无业务代码改动）。
  - 回滚方式：恢复以上文档到修订前版本，但将丢失最新验证证据与 Cloudflare 凭据形态告警信息。

### 2026-03-07 域名交换发布（v6/residential-agent.com 与 nayun.site）
- Change:
  - 将 `v6` 站点挂载到 `residential-agent.com`（保留 `v6.residential-agent.com` 兼容访问）。
  - 将原 `residential-agent.com` 站点块迁移到 `nayun.site`。
  - 通过 Cloudflare API 创建 `nayun.site` apex A 记录并启用代理。
  - 部署 nayun 与 residential 的 Origin 证书到源站。
  - 清理 `sites-enabled` 中历史备份配置，消除重复 server_name 警告与潜在路由漂移。
- Reason:
  - 满足用户提出的域名迁移与 DNS 配置需求。
- Scope:
  - 源站配置：`/etc/nginx/sites-available/dev-projects.conf` 与 `sites-enabled` 同步
  - 源站证书：`/etc/nginx/ssl/*.origin.{crt,key}`
  - Cloudflare DNS：`nayun.site` zone apex A record
- Risk and Rollback:
  - 风险中等（域名入口与证书链路变更）。
  - 回滚方式：
    - 恢复 `dev-projects.conf.bak_domain_swap_*` / `dev-projects.conf.bak_v6_cert_revert_*` 并 reload nginx；
    - Cloudflare 将 `nayun.site` A 记录回退或删除。
- Note:
  - `residential-agent.com` zone 当前 `paused=true` 且 token 无权修改该项，故公网证书采用 LE wildcard 以保证用户侧 HTTPS 正常。

### 2026-03-07 residential-agent.com zone 启用后的证书策略调整
- Change:
  - 将 `v6 + residential` 合并 server 拆分为两块：
    - `residential-agent.com` 使用 Origin 证书（按用户指定路径落盘）
    - `v6.residential-agent.com` 使用 LE 公网证书
  - 维持 `nayun.site` 使用 Origin 到源站（公网由 Cloudflare 边缘证书提供）。
- Reason:
  - 在 zone 启用后，确保 `residential-agent.com` 满足 Origin 链路目标，同时 `v6` 对公网保持受信任证书与稳定可访问。
- Scope:
  - `/etc/nginx/sites-available/dev-projects.conf`
  - `/etc/nginx/sites-enabled/dev-projects.conf`
- Risk and Rollback:
  - 风险低到中（证书与 server_name 绑定调整）。
  - 回滚：恢复 `dev-projects.conf.bak_v6_split_*` 前版本并 reload。

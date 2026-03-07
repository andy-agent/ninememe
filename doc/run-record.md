# Run Record - coin-vpn

## Entry Template
- Time:
- Context:
- Commands:
- Result:
- Next:

## Entries
### 2026-02-27 21:32:40 CST
- Context: project path migration and long-term memory initialization.
- Commands: move directory, create symlink, initialize /doc records.
- Result: migration completed with legacy path compatibility.
- Next: append runtime and deployment logs on each operation.

### 2026-02-27 文档整理归并
- Time: 2026-02-27 21:50:06
- Context: 逐项目文档整理与归并（自动执行）。
- Commands: 扫描项目文档来源，生成/更新 `doc/项目说明.md`、`doc/开发记录.md`、`doc/文档整理清单.md`，并归档需求文档到 `doc/需求文档/`。
- Result: 各项目文档归并完成，需求文档已按规则汇总。
- Next: 新增文档优先写入 `doc/` 并定期执行同流程。

### 2026-02-27 旧路径软连接移除
- Time: 2026-02-27 21:57:55
- Context: canonical 路径切换完成后执行软连接移除。
- Commands: 更新生效配置引用 -> 回归检查 -> 删除 `/Users/cnyirui/*` legacy symlink。
- Result: 旧路径软连接已移除，项目仅通过 canonical 路径访问。
- Next: 后续自动化仅允许 `/Users/cnyirui/git/projects/*`。

### 2026-02-27 检索与记录更新
- Time: 2026-02-27 22:33:58 CST
- Context: 按用户请求检索目录、Markdown 记录与当前进度，并按规则更新项目文档记忆。
- Commands:
  - `find . -maxdepth 2 -type d | sort`
  - `rg --files -g '*.md'`
  - `bd status --json`
  - `bd list --all --json --limit 20`
  - `git -C codex开发/neutralnet-core status --short --branch`
  - `git -C kimi开发/neutralnet status --short --branch`
  - `bd create ...`, `bd update git-97s --status in_progress --json`, `bd close git-97s ... --json`, `bd sync`
- Result: 完成目录/文档/任务进度检索，记录文件已更新，本次任务 `git-97s` 已关闭并同步。
- Next: 后续新增文档时重复执行同检索流程并追加回归证据。

### 2026-02-27 迁移/上线基线同步
- Time: 2026-02-27 23:04:16 CST
- Context: 根据最新全局迁移与上线状态，更新项目运行基线记录。
- Commands: 本地路径映射核验、canonical 工作目录核验、服务器同步结果写入文档。
- Result: 本地 canonical 路径确认，legacy 兼容路径可回退；项目已按“本地为准”同步到 /root/code/coin-vpn。
- Next: 后续发布仅基于 canonical 路径执行并追加回归证据。

### 2026-02-27 FR-014/015 开发与回归收口
- Time: 2026-02-27 23:22:45 CST
- Context: 核验开发服务器部署状态，并完成 NeutralNet 剩余 FR-014/FR-015 功能开发与回归。
- Commands:
  - `PYTHONPATH="$PWD" ./.venv312/bin/pytest tests/contract/test_a2a_compatibility.py tests/e2e/test_admin_audit.py -q`
  - `PATH="$PWD/.venv312/bin:$PATH" PYTHONPATH="$PWD" bash scripts/run_regression_tests.sh`
  - `bd status --json`
  - `bd list --all --json --limit 300`
- Result: FR-014/FR-015 已实现并通过定向测试；NeutralNet 回归测试 7/7 通过；开发服务器部署状态确认为已完成。
- Next: 按 `git-kkl` 持续执行 7 天 soak 证据累积并结项。

### 2026-02-28 token.residential-agent.com 前后端部署
- Time: 2026-02-28 00:29:32 CST
- Context: 新增 `token.residential-agent.com` 并部署前端静态站与后端 API 到 154 开发服务器。
- Commands:
  - `/Users/cnyirui/git/key/server/new-project-domain.sh "coin-vpn-token"`（prefix=`token`）
  - `rsync` 前端：`/Users/cnyirui/git/projects/vpn/marzban -> /var/www/token-marzban`
  - `rsync` 后端：`codex开发/neutralnet-core -> /root/code/coin-vpn/codex开发/neutralnet-core`
  - 服务器执行：`npm ci && npm run build`，创建并启动 `token-neutralnet-core.service`
  - Nginx 更新：`token.residential-agent.com` 静态站 + `/api` 反代 `127.0.0.1:18110`
- Result: 域名已生效并可访问，前端 `200`，后端 `https://token.residential-agent.com/api/healthz` 返回 `200`。
- Next: 继续按 `git-kkl` 执行 7 天 soak 证据累积。

### 2026-02-28 token 证书修复 + 区块链/家庭IP闭环上线
- Time: 2026-02-28 11:30:22 CST
- Context: 处理 `token.residential-agent.com` 证书不匹配问题，并按 V23 需求补齐区块链状态与家庭IP节点路由闭环。
- Commands:
  - 服务器证书修复: `apt-get install certbot` + `certbot certonly --webroot -w /var/www/token-marzban -d token.residential-agent.com`
  - Nginx 配置: token 站点挂载 `/etc/letsencrypt/live/token.residential-agent.com/{fullchain,privkey}.pem`
  - 本地回归: `npm test`, `npm run build`（`codex开发/neutralnet-core`）
  - 发布: `rsync` 同步后端到 `/root/code/coin-vpn/codex开发/neutralnet-core`，重启 `token-neutralnet-core.service`
  - 在线验证:
    - `curl https://token.residential-agent.com/api/v1/blockchain/status`
    - `curl https://token.residential-agent.com/api/v1/demo/page`
    - `curl -X POST https://token.residential-agent.com/api/v1/demo/run ...`
- Result:
  - 证书已生效，TLS 证书 `CN=token.residential-agent.com`（Let’s Encrypt）。
  - 新增接口上线：`/api/v1/blockchain/status`、`/api/v1/demo/page`、`/api/v1/demo/run`。
  - `discover` 已支持 `needsResidential`、`needsSha`，家庭IP路由可验证。
- Next: 继续 `git-kkl` 的 7 天 soak；补做 `git-ay5` 的容器部署链路验证。

### 2026-02-28 token 前后端门户重构发布
- Time: 2026-02-28 11:44:58 CST
- Context: 用户指出当前前端逻辑错误，要求按需求文档重做“项目介绍/记录查询/闭环演练/后台嵌套”前后端页面并整体跑通。
- Commands:
  - 后端开发：新增 `project intro`、`blockchain records/receipts query`、`portal admin page` 路由与服务。
  - 前端开发：新建静态门户 `codex开发/neutralnet-portal`（index/styles/app），嵌套“前端页面 + 后端页面”导航。
  - 本地回归：`npm test`（16/16）+ `npm run build` + `npm run lint`（`neutralnet-core`）。
  - 服务器发布：
    - 备份旧前端目录：`/var/www/token-marzban.backup-20260228-034354`
    - 前端替换：`neutralnet-portal -> /var/www/token-marzban`
    - 后端同步并重启：`token-neutralnet-core.service`
  - 线上验证：
    - `https://token.residential-agent.com`
    - `/api/v1/project/intro`
    - `/api/v1/blockchain/records`
    - `/api/v1/blockchain/receipts`
    - `/api/v1/portal/admin`
- Result:
  - 根站前端已替换为 NeutralNet 门户，不再是旧 marzban 逻辑页面。
  - 前端页面支持项目介绍、区块链记录查询、闭环演练、运维策略、后台页面嵌套。
  - 后端页面与查询接口已联调通过并在线可用。
- Next: 继续 `git-kkl` 7天 soak；补齐 `git-ay5` 容器链路验证。

### 2026-02-28 token 证书回退故障修复（ERR_CERT_AUTHORITY_INVALID）
- Time: 2026-02-28 12:03:18 CST
- Context: 用户反馈浏览器提示 `net::ERR_CERT_AUTHORITY_INVALID`。
- Commands:
  - 远程排查：`nginx -T` + `openssl s_client` + `curl -vkI`
  - 修复 `token` vhost 证书：恢复
    - `/etc/letsencrypt/live/token.residential-agent.com/fullchain.pem`
    - `/etc/letsencrypt/live/token.residential-agent.com/privkey.pem`
  - 清理冲突配置备份文件：`/etc/nginx/sites-enabled/dev-projects.conf.bak.*`
  - `nginx -t && systemctl reload nginx`
- Result:
  - 证书已恢复为 Let’s Encrypt 正常链路，`CN=token.residential-agent.com`。
  - `curl` 校验结果：`SSL certificate verify ok`。
- Next: 继续 `git-kkl` 7天 soak；保持 token 证书配置变更受控。

### 2026-02-28 V24.1 修订稿发布并按其验收
- Time: 2026-02-28 12:14:22 CST
- Context: 用户要求输出 `V24.1` 修订稿、以修订稿为验收标准并完成全部开发收口。
- Commands:
  - 编写文档：`终局草案/NeutralNet_开发说明书_实现对齐_V24.1.md`
  - 执行验收回归：`npm run regression`
  - 线上验收：
    - `GET /`、`GET /api/healthz`
    - `GET /api/v1/project/intro`
    - `GET /api/v1/blockchain/records`
    - `GET /api/v1/blockchain/receipts`
    - `GET /api/v1/portal/admin`
    - `POST /api/v1/demo/run`
    - `openssl s_client` 证书链校验
- Result:
  - `V24.1` 已发布并替代 V24 作为实现验收基线。
  - 回归通过：`10 files / 16 tests`，日志 `regression-20260228-121335.log`。
  - 线上接口与证书验收通过（token 域名证书链正常）。
- Next: 开发项按 V24.1 已收口；保留 `git-kkl` 作为运行期证据累积任务。

### 2026-02-28 V24.1 进度核对与遗留盘点
- Time: 2026-02-28 12:20:17 CST
- Context: 按用户要求基于指定文档确认当前开发进度，输出“未完成项 / 未回归或未验收通过项”并形成可追溯记录。
- Commands:
  - `bd ready --json` / `bd status --json` / `bd list --all --json --limit 300`
  - `rg -n "未完成|回归|验收|缺口|R23|soak" 终局草案/*.md doc/*.md`
  - `rg -n "<核心/扩展接口>" codex开发/neutralnet-core/tests codex开发/neutralnet-core/src/api`
  - `date '+%Y-%m-%d %H:%M:%S %Z'`
  - `bd create ...`（创建遗留项 issue）
- Result:
  - 当前 open issue 从 1 个增加为 4 个：
    - `git-kkl`：R23 7天 soak 证据累积与结项（既有未完成项）
    - `git-l2s`：补齐 `/v1/ops/dashboard`、`/v1/a2a/handshake`、`/v1/demo/page` 自动化回归覆盖
    - `git-ovc`：补齐 V24.1 第8章验收清单勾选与证据矩阵
    - `git-q03`：对齐开发流程长周期未落地项（SRE/QA 路线图）
  - 已确认 V24.1 已有回归/线上证据，但仍存在“运行期证据未结项 + 个别接口自动化缺口 + 验收清单未勾选”三类遗留。
- Next: 按 `git-l2s` -> `git-ovc` -> `git-kkl` 顺序推进并闭环。

### 2026-02-28 缺口任务自动收口（l2s/ovc/q03）
- Time: 2026-02-28 12:35:36 CST
- Context: 用户要求“自动完成缺口任务”，执行自动化覆盖补齐、验收文档回填、长周期证据对齐。
- Commands:
  - `npm test -- tests/integration/portalPagesAndRecords.test.ts`
  - `npm run regression`
  - `LOAD_TEST_AMOUNT=10000 LOAD_TEST_CONNECTIONS=200 LOAD_TEST_WORKERS=4 npm run load-test`
  - `npm test -- tests/integration/circuitBreaker.test.ts`
  - `PATH="$PWD/.venv312/bin:$PATH" PYTHONPATH="$PWD" python -m pytest tests/e2e/test_admin_audit.py -q`（`kimi开发/neutralnet`）
- Result:
  - 已补齐自动化回归覆盖：`/v1/ops/dashboard`、`/v1/a2a/handshake`、`/v1/demo/page`。
  - 回归升级为 `10 files / 17 tests`，日志 `regression-20260228-123626.log`。
  - 已更新 V24.1 第8章验收清单为勾选通过，并新增证据矩阵。
  - 已补齐长周期证据落档：`doc/long-cycle-alignment-report.md`；新增 on-call runbook：`codex开发/neutralnet-core/docs/oncall-runbook.md`。
- Next: 关闭 `git-l2s`、`git-ovc`、`git-q03`；保留 `git-kkl`（7天 soak 时间窗未到）。

### 2026-02-28 缺口任务状态同步
- Time: 2026-02-28 12:37:06 CST
- Context: 同步缺口任务闭环状态到任务系统。
- Commands:
  - `bd close git-l2s ...`
  - `bd close git-ovc ...`
  - `bd close git-q03 ...`
- Result:
  - `git-l2s`、`git-ovc`、`git-q03` 均已关闭。
  - 当前仅剩 `git-kkl`（R23 7天 soak 证据）处于 open。
- Next: 继续执行 `git-kkl` 周期证据累积并在满 7 天后结项。

### 2026-02-28 web 静态页功能嵌套改造
- Time: 2026-02-28 13:47:52 CST
- Context: 用户要求读取 `/coin-vpn/web` 页面与 md，并自动进行页面功能嵌套。
- Commands:
  - 扫描：`find web -maxdepth 3 -type f`、读取 `web/页面说明.md` 与关键页面。
  - 新增：`web/nested-modules.js`、`web/nested-modules.css`。
  - 批量注入：为 `web/*.html` 挂载 nested css + js。
  - 校验：`node --check web/nested-modules.js`、`rg nested-modules`、线上 API curl。
- Result:
  - 已完成静态页功能嵌套：按页面名自动挂载项目介绍、区块链状态、记录/回执查询、闭环演练、运维看板、策略读取与后台 iframe。
  - `web/页面说明.md` 已补充“功能嵌套规则（自动）”。
  - 线上接口抽查可用：`/api/v1/project/intro`、`/api/v1/blockchain/status`、`/api/v1/ops/dashboard`、`/api/v1/a2a/handshake`。
- Next: 关闭 `git-4oi` 并同步 beads；继续保留 `git-kkl` 作为唯一未完成项。

### 2026-02-28 web 目录替换部署到 token 前端并在线回归
- Time: 2026-02-28 13:51:50 CST
- Context: 用户要求将 `/Users/cnyirui/git/projects/coin-vpn/web` 直接替换部署到 `token.residential-agent.com` 前端目录并执行在线回归。
- Commands:
  - 服务器备份：`cp -a /var/www/token-marzban /var/www/token-marzban.backup-20260228-134948`
  - 发布同步：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/web/ -> root@154.37.208.72:/var/www/token-marzban/`
  - 线上回归：
    - `curl -I https://token.residential-agent.com`
    - `curl -I https://token.residential-agent.com/nested-modules.js`
    - `curl -I https://token.residential-agent.com/nested-modules.css`
    - `curl https://token.residential-agent.com/docs.html`
    - `curl /api/v1/project/intro`、`/api/v1/blockchain/status`、`/api/v1/ops/dashboard`
    - `POST /api/v1/demo/run` 闭环烟测
    - Playwright 打开 `docs.html`、`index.html` 验证嵌套模块渲染与闭环执行
- Result:
  - `web` 已成功替换线上前端目录，根站返回 `200`。
  - 嵌套资源 `nested-modules.js/css` 均返回 `200`，页面已加载引用。
  - 嵌套模块在线可用：`docs.html` 与 `index.html` 动态模块可成功拉取接口数据，`index.html` 一键闭环执行成功（含 session 结果）。
- Next: 关闭 `git-mgw` 并同步 `bd`；继续仅保留 `git-kkl`。

### 2026-02-28 web 10 语言切换上线（token）
- Time: 2026-02-28 14:05:03 CST
- Context: 用户要求基于当前 `web` 页面实现多语言版本，支持用户任意切换 10 种主流语言，并部署到 `token.residential-agent.com`。
- Commands:
  - 本地改造：新增 `web/i18n.js`，批量注入 `web/*.html` 引用，补充 `web/style.css` 语言切换器样式。
  - 校验：`node --check web/i18n.js`、`rg -n 'src="i18n.js"' web/*.html`。
  - 发布：
    - 备份：`/var/www/token-marzban.backup-20260228-140336`
    - 同步：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/web/ -> root@154.37.208.72:/var/www/token-marzban/`
  - 在线回归：
    - `curl -I https://token.residential-agent.com/index.html`
    - `curl -I https://token.residential-agent.com/i18n.js`
    - Playwright 验证 `index.html`、`docs.html` 语言切换与 RTL。
- Result:
  - 已支持 10 语言切换：`en/zh/es/fr/de/ja/ko/ru/ar/pt`。
  - 全量 `29` 个 HTML 页面已挂载 `i18n.js`。
  - 线上切换验证通过：葡萄牙语与阿拉伯语可切换，阿拉伯语 `dir=rtl` 生效。
- Next:
  - 保持 `git-kkl` 7 天 soak 证据累积；本次多语言任务可结项。

### 2026-02-28 页面替换后全量重接入（含 /new）
- Time: 2026-02-28 14:37:22 CST
- Context: 用户新增并替换了页面内容，要求依据最新页面说明重新全量处理页面并接入后端。
- Commands:
  - 扫描核对：`find web -type f -name '*.html'`，确认总数 `136`（含 `web/new/`）。
  - 重建后端接入规则：重写 `web/nested-modules.js`（全页面默认 intro，按 admin/host/区块链财务/文档页追加模块）。
  - 批量注入：为 `web/**/*.html` 统一挂载 `/nested-modules.css`、`/i18n.js`、`/nested-modules.js`。
  - 多语言样式恢复：更新 `web/style.css` 并同步 `web/new/style.css`。
  - 发布：
    - 备份：`/var/www/token-marzban.backup-20260228-143246`
    - 同步：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/web/ -> root@154.37.208.72:/var/www/token-marzban/`
  - 校验：本地语法检查 + 线上页面/API + 远端全量挂载统计。
- Result:
  - `136/136` 页面已完成后端接入资源挂载（含 `/new` 子路径）。
  - 线上页面与关键后端接口均返回 `200`。
  - 远端目录统计确认：`nested_css/i18n/nested_js` 均为 `136`。
- Next:
  - 保持 `git-kkl` soak 任务继续累积；本次全量重接入任务可结项。

### 2026-02-28 多语言正文未翻译修复
- Time: 2026-02-28 14:47:58 CST
- Context: 用户反馈切换语言后仅导航翻译，正文大段文本仍为英文。
- Commands:
  - 重写 `web/i18n.js`：从“固定词典选择器翻译”升级为“全页面文本节点翻译（词典优先 + 自动翻译兜底 + 缓存）”。
  - 同步 `web/new/i18n.js`。
  - 本地仿真回归：`jsdom` 执行 i18n 脚本，验证正文段落随语言切换。
  - 线上发布：
    - 备份 `i18n.js`：`/var/www/token-marzban/i18n.js.backup-20260228-144643`
    - 同步到 `/var/www/token-marzban/{i18n.js,new/i18n.js}`
  - 线上仿真回归：基于线上 `index.html + i18n.js` 进行 `jsdom` 语言切换验证。
- Result:
  - 已实现正文级全量翻译，不再仅限导航/标题。
  - 切换 `zh/pt/ar` 时，`title + nav + h2 + paragraph` 均发生翻译；阿拉伯语保持 RTL。
- Next:
  - 继续保留 `git-kkl` 作为唯一未结项任务（7天 soak）。

### 2026-02-28 v5 静态站部署到 v5.residential-agent.com
- Time: 2026-02-28 16:49:26 CST
- Context: 用户要求将 `/Users/cnyirui/git/projects/coin-vpn/v5` 作为静态前端部署到服务器，并通过 `v5.residential-agent.com` 在线查看页面效果。
- Commands:
  - DNS:
    - Cloudflare 新增 A 记录：`v5.residential-agent.com -> 154.37.208.72`（proxied）。
  - 发布:
    - 创建目录：`mkdir -p /var/www/v5-residential-agent`
    - 同步文件：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/v5/ -> root@154.37.208.72:/var/www/v5-residential-agent/`
  - Nginx:
    - 在 `dev-projects.conf` 增加 `server_name v5.residential-agent.com`（`root /var/www/v5-residential-agent`，`try_files $uri $uri/ /index.html`）。
    - 修复 `sites-enabled` 与 `sites-available` 内容不一致后重载 nginx。
  - 证书:
    - `certbot certonly --webroot -w /var/www/v5-residential-agent -d v5.residential-agent.com --non-interactive --agree-tos --register-unsafely-without-email`
    - 配置证书：
      - `/etc/letsencrypt/live/v5.residential-agent.com/fullchain.pem`
      - `/etc/letsencrypt/live/v5.residential-agent.com/privkey.pem`
  - 回归:
    - `curl -I http://v5.residential-agent.com`
    - `curl -I https://v5.residential-agent.com`
    - `openssl s_client -servername v5.residential-agent.com -connect v5.residential-agent.com:443`
    - 全量 HTML 在线检查：`find v5 -name '*.html'` + `curl` 循环。
- Result:
  - `http://v5.residential-agent.com` 与 `https://v5.residential-agent.com` 均返回 `200`。
  - 证书签发成功（Let's Encrypt, CN=`v5.residential-agent.com`，有效期至 `2026-05-29`）。
  - `v5` 目录下所有 HTML 页面在线访问结果均为 `200`（`ALL_HTML_200`）。
- Next:
  - 本任务完成，可直接通过 `https://v5.residential-agent.com` 验收页面效果。

### 2026-02-28 kimi-3d 部署到 v6.residential-agent.com
- Time: 2026-02-28 19:47:00 CST
- Context: 用户要求读取 `/Users/cnyirui/git/projects/coin-vpn/kimi-3d` 并部署为 `https://v6.residential-agent.com` 供在线查看。
- Commands:
  - 本地构建:
    - `cd /Users/cnyirui/git/projects/coin-vpn/kimi-3d/app`
    - `npm ci`
    - `npm run build`
  - DNS:
    - Cloudflare 新增 A 记录：`v6.residential-agent.com -> 154.37.208.72`（proxied）。
  - 发布:
    - 创建目录：`mkdir -p /var/www/v6-residential-agent`
    - 同步文件：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/kimi-3d/app/dist/ -> root@154.37.208.72:/var/www/v6-residential-agent/`
  - Nginx:
    - 在 `dev-projects.conf` 增加 `server_name v6.residential-agent.com`（`root /var/www/v6-residential-agent`，`try_files $uri $uri/ /index.html`）。
    - 清理 `sites-enabled` 中误纳管的备份文件 `dev-projects.conf.bak_20260228_164606_sync_available`，消除重复加载冲突。
    - 修复发布过程中的转义错误：`try_files \$uri` -> `try_files $uri`。
  - 证书:
    - `certbot certonly --webroot -w /var/www/v6-residential-agent -d v6.residential-agent.com --non-interactive --agree-tos --register-unsafely-without-email`
    - 配置证书：
      - `/etc/letsencrypt/live/v6.residential-agent.com/fullchain.pem`
      - `/etc/letsencrypt/live/v6.residential-agent.com/privkey.pem`
- Result:
  - `http://v6.residential-agent.com` 与 `https://v6.residential-agent.com` 均返回 `200`。
  - 证书签发并接入成功（Let's Encrypt，CN=`v6.residential-agent.com`，有效期至 `2026-05-29`）。
  - `dist` 全量文件在线访问通过：`ALL_DIST_FILES_200`。
- Next:
  - 本任务完成，可直接通过 `https://v6.residential-agent.com` 预览 kimi-3d 页面效果。

### 2026-02-28 v5 打不开修复（保障 v5/v6 同时可用）
- Time: 2026-02-28 19:54:28 CST
- Context: 用户反馈 `v5.residential-agent.com` 无法打开，要求 `v5` 与 `v6` 同时可访问。
- Commands:
  - 排查:
    - `curl -I/ -IL` 检测 `v5/v6` HTTP/HTTPS
    - `openssl s_client` 检查 v5 证书
    - 服务器侧 `nginx -T` + `grep try_files`
  - 发现:
    - `dev-projects.conf` 中多个站点被误改为 `try_files / /index.html;`（缺失 `$uri`），导致 `v5` 重定向循环。
  - 修复:
    - 备份配置：`/etc/nginx/sites-available/dev-projects.conf.bak_fix_tryfiles_*`
    - 批量修正：`try_files / /index.html;` -> `try_files $uri $uri/ /index.html;`
    - 同步 `sites-enabled/dev-projects.conf`
    - `nginx -t && systemctl reload nginx`
- Result:
  - `v5` 重定向循环已消除。
  - `http://v5.residential-agent.com` 与 `https://v5.residential-agent.com` 均恢复 `200`。
  - `v6` 持续 `200` 未受影响，实现 `v5/v6` 同时可访问。
- Next:
  - 本次修复完成，可直接双域名验收。

### 2026-02-28 kimi-3d 与 kimi-3d-v2 对比并升级 v6
- Time: 2026-02-28 20:40:39 CST
- Context: 用户要求对比 `/kimi-3d` 与 `/kimi-3d-v2` 差异，若 `kimi-3d-v2` 更完整则更新到 `https://v6.residential-agent.com`。
- Commands:
  - 差异对比：
    - `diff -ru --exclude node_modules --exclude dist kimi-3d/app kimi-3d-v2/app`
    - `find .../src/pages/console/*.tsx` 列表对比
  - 构建：
    - `cd /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app`
    - `npm ci && npm run build`
  - 发布：
    - 备份线上目录：`/var/www/v6-residential-agent.backup-20260228-124014`
    - 同步：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app/dist/ -> root@154.37.208.72:/var/www/v6-residential-agent/`
  - 回归：
    - `curl -I https://v6.residential-agent.com`
    - `curl https://v6.residential-agent.com` 检查最新 `index-*.js/css`
    - `curl -I` 验证新 chunk：`Projects/Overview/AuditLogs`
    - `curl -I https://v5.residential-agent.com` 交叉验证不受影响
- Result:
  - 结论：`kimi-3d-v2` 为更完整版本（`console` 页面由 1 个提升到 14 个，且路由从统一 `Overview` 切换为独立页面组件）。
  - `v6` 已切换到 `kimi-3d-v2` 构建产物，首页与新增 chunk 均返回 `200`。
  - `v5` 继续可访问（`200`）。
- Next:
  - 本次对比与升级完成，可直接在 `v6` 验收完整 console 页面能力。

### 2026-02-28 gpt-3d-v1 发布到 v5.residential-agent.com
- Time: 2026-02-28 20:48:24 CST
- Context: 用户要求将 `/Users/cnyirui/git/projects/coin-vpn/gpt-3d-v1` 发布为 `https://v5.residential-agent.com`。
- Commands:
  - 发布前检查：
    - 核对目录结构，确认 `gpt-3d-v1` 为可直接发布静态站（根目录含完整 html/js/css，`source_app` 为源码副本）。
  - 发布：
    - 备份线上目录：`/var/www/v5-residential-agent.backup-20260228-124549`
    - 同步：`rsync -az --delete --exclude '.DS_Store' /Users/cnyirui/git/projects/coin-vpn/gpt-3d-v1/ -> root@154.37.208.72:/var/www/v5-residential-agent/`
  - 回归：
    - `curl -I https://v5.residential-agent.com`
    - `curl -I http://v5.residential-agent.com`
    - `curl https://v5.residential-agent.com`（抽查页面头部与资源引用）
    - `openssl s_client` 校验证书
    - 全量页面回归：遍历 `gpt-3d-v1/**/*.html` 并访问 `https://v5.residential-agent.com/<path>`
    - 交叉验证：`curl -I https://v6.residential-agent.com`
- Result:
  - `v5` 已切换到 `gpt-3d-v1`，HTTP/HTTPS 均返回 `200`。
  - `v5` 证书仍有效（CN=`v5.residential-agent.com`，到期 `2026-05-29`）。
  - `gpt-3d-v1` 全量 html 页面在线回归通过：`ALL_HTML_200`。
  - `v6` 持续可用（`200`）未受影响。
- Next:
  - 本次发布完成，可通过 `https://v5.residential-agent.com` 直接验收 `gpt-3d-v1` 页面效果。

### 2026-02-28 修复 v5 `/security/components.html` 无渲染
- Time: 2026-02-28 21:02:17 CST
- Context: 用户反馈 `https://v5.residential-agent.com/security/components.html` 页面无渲染效果。
- Commands:
  - 复现与定位：
    - `curl` 访问 `security/components.html` 发现返回页面主体但样式/脚本请求异常。
    - 关键资源 `https://v5.residential-agent.com/security/style.css`、`/security/app.js` 返回 `text/html`（命中首页回退），确认路径回退逻辑导致资源错配。
  - 修复：
    - 更新 v5 的 Nginx server block，新增子路径回退规则：
      - `location ~ ^/(architecture|host|tokenomics|security|docs|dashboard)/(.+)$ { try_files $uri /$2 /index.html; }`
    - `nginx -t && systemctl reload nginx`。
  - 回归：
    - 页面：`/security/components.html` -> `200`
    - 资源：`/security/style.css`、`/security/mobile.css`、`/security/v9.css`、`/security/app.js` -> 正确 MIME（css/js）
    - 关联页：`/security/kyc.html`、`/security/legal.html`、`/security/bug_bounty.html`、`/security/status.html` -> `200`
    - 旁路：`https://v6.residential-agent.com` -> `200`
- Result:
  - `security/components.html` 已恢复渲染链路，样式和脚本加载正常。
  - `security` 子目录内相对链接跳转到根目录同名页面的场景已可用。
  - `v6` 未受影响。
- Next:
  - 本次缺陷修复完成，可直接刷新页面验收。

### 2026-02-28 kimi-3d-v2 覆盖更新到 v6
- Time: 2026-02-28 21:02:17 CST
- Context: 用户确认 `/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2` 内容已更新，要求覆盖发布到 `https://v6.residential-agent.com`。
- Commands:
  - 构建：
    - `cd /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app`
    - `npm ci && npm run build`
  - 发布：
    - 备份线上目录：`/var/www/v6-residential-agent.backup-20260228-130338`
    - 同步：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app/dist/ -> root@154.37.208.72:/var/www/v6-residential-agent/`
  - 回归：
    - `curl -I https://v6.residential-agent.com`
    - 抽查新构建资源：`index-B4QjMvhx.js`、`Home-BiMdQU4k.js`、`Projects-BTzPUzEx.js`、`Settings-DEXtZBPr.js`
    - 全量文件在线回归：遍历 `kimi-3d-v2/app/dist` 全文件并访问线上同路径
    - 交叉验证：`https://v5.residential-agent.com`、`https://v5.residential-agent.com/security/components.html`
- Result:
  - `v6` 已完成覆盖更新，首页加载新构建文件（`index-B4QjMvhx.js` + `index-oWTVAwsZ.css`）。
  - 新资源抽查全部 `200`，全量文件回归结果 `ALL_DIST_FILES_200`。
  - `v5` 站点与 `security/components.html` 仍正常（`200`）。
- Next:
  - 本次覆盖发布完成，可直接在线验收 `v6` 最新版本。

### 2026-02-28 v6 设计优先自动化执行
- Context: 以 `https://v6.residential-agent.com` 为页面真源，完成本地与服务器前后端嵌套自动化。
- Actions:
  - 本地：
    - 后端测试：`cd codex开发/neutralnet-core && npm test`
    - 前端构建：`cd kimi-3d-v2/app && npm run build`
  - 脚本新增并执行：`./scripts/deploy_v6_nested.sh`
    - 构建前端与后端
    - 同步到 154 服务器
    - 重启 `token-neutralnet-core.service`
    - 在线回归 `/`、`/dashboard`、`/dashboard/projects`、`/api/healthz`
  - 服务器修复：
    - `v6` 站点增加 `location /api/` 反代到 `127.0.0.1:18110`
    - 同步 `sites-available` 与 `sites-enabled` 配置并 reload nginx
- Result:
  - `https://v6.residential-agent.com/dashboard/projects` 深链可直接打开。
  - `https://v6.residential-agent.com/api/healthz` 返回 `{"status":"ok","service":"neutralnet-core"}`。
  - Dashboard Overview 显示 `Live API mode` 并加载后端主机状态数据。

### 2026-02-28 v6 四轮自动回归执行记录
- Context: 用户要求使用 `vpn` 现有节点模拟 host，执行 4 轮网站逻辑与用户回归。
- Actions:
  - 新增脚本: `scripts/run_v6_4round_regression.mjs`
  - 执行: `node scripts/run_v6_4round_regression.mjs`
  - 输入来源: `vpn` 节点 URI + 状态指标 JSON
  - 回归对象: `https://v6.residential-agent.com`
- Result:
  - 4 轮用户回归全部通过；网站逻辑检查全部通过。
  - 输出报告已落盘到 `doc/reports/`（JSON + MD）。

### 2026-02-28 gpt-3d 发布到 v5 + Console 链接彻底清洗
- Time: 2026-02-28 22:47:11 CST
- Context: 用户要求读取 `/gpt-3d` 说明文档，发布到 `https://v5.residential-agent.com`，并将 Console 内部导航统一为 `/dashboard/.../`，且不影响 `v6`。
- Commands:
  - 文档与现状核对：
    - `sed -n` 阅读 `gpt-3d/DELIVERY_NOTES.md`、`strategy_docs/03_site_structure.md`、`strategy_docs/08_console_ia_v9.md`
    - `rg -n` 扫描 `gpt-3d/dashboard` 遗留 `*.html` 链接
  - 代码改造：
    - 新增 dashboard 路由页面：`reports/kyc/treasury/disputes/notifications`
    - 批量替换链接为绝对路由（`/dashboard/.../`），并修复顶部错误导航（`叙事首页 -> /`，品牌入口 -> `/dashboard/`）
    - 按 `DELIVERY_NOTES.md` 做 Three.js 本地兜底：下载脚本到 `gpt-3d/vendor/three/`，并将 `index.html` 与 `en/index.html` 的脚本引用改为本地 `vendor/`
  - 本地回归：
    - 路由存在性检查：`ALL_DASHBOARD_ROUTES_EXIST`
    - 本地 HTTP 回归：关键路由与 `vendor/three` 脚本均 `200`
  - 线上发布：
    - 备份：`/var/www/v5-residential-agent.backup-20260228-224515`
    - 发布：`rsync -az --delete /Users/cnyirui/git/projects/coin-vpn/gpt-3d/ -> root@154.37.208.72:/var/www/v5-residential-agent/`
    - 生效：`nginx -t && systemctl reload nginx`
  - 线上回归：
    - `v5` 关键路径 `200`：`/`、`/en/`、`/dashboard/`、`/dashboard/endpoints/detail/`、`/dashboard/sessions/trace/`、`/dashboard/billing/invoice/`、`/dashboard/incidents/rca/`、`/dashboard/reports/`、`/dashboard/kyc/`、`/dashboard/treasury/`、`/dashboard/disputes/`、`/dashboard/notifications/`
    - `vendor` 资源 `200`：`/vendor/three/build/three.min.js`、`/vendor/three/examples/js/postprocessing/EffectComposer.js`
    - 在线页面内容校验：`/dashboard/` 已无 `endpoints.html/events.html` 旧链接，存在 `/dashboard/endpoints/`、`/dashboard/incidents/`
    - 交叉验证：`https://v6.residential-agent.com` `200`
    - TLS 校验：
      - `v5` -> `CN=v5.residential-agent.com`（issuer `E7`）
      - `v6` -> `CN=v6.residential-agent.com`（issuer `E8`）
- Result:
  - `v5` 已切换为 `/Users/cnyirui/git/projects/coin-vpn/gpt-3d` 最新内容。
  - Console 内链已完成“彻底清洗版”统一：内部导航使用 `/dashboard/.../` 目录式路由。
  - Three.js 关键依赖已本地化到 `vendor/three`，规避外网 CDN 受限风险。
  - `v6` 持续可用且未受本次发布影响。
- Next:
  - 可继续按页面体验进行细节验收（视觉与文案层），发布链路已稳定。

### 2026-02-28 v5 dashboard 深链回退修复（发布后补丁）
- Time: 2026-02-28 22:56 CST
- Context: 发布后发现 `https://v5.residential-agent.com/dashboard/endpoints/` 等目录深链返回 Landing 首页，而非模块页面。
- Root Cause:
  - `sites-enabled/dev-projects.conf` 与 `sites-available/dev-projects.conf` 内容不一致，线上实际生效为旧规则。
  - 旧规则中 `location ~ ^/(...|dashboard)/(.+)$ { try_files $uri /$2 /index.html; }` 使 dashboard 深链回退到根首页。
- Commands:
  - 对齐配置：`cp /etc/nginx/sites-available/dev-projects.conf -> /etc/nginx/sites-enabled/dev-projects.conf`
  - v5 路由修复：
    - 从 section fallback 正则中移除 `dashboard`
    - 新增 dashboard 专用 rewrite：`^/dashboard/(.+)/$ -> /dashboard/$1/index.html`
    - 保留 `location /dashboard/` 与 `location /` 的 `try_files` 兜底
  - 清理冲突：将 `sites-enabled` 中备份文件移出，消除重复 server_name 告警
  - 生效：`nginx -t && systemctl reload nginx`
- Verification:
  - 直连源站（SNI= v5）抽检 title：
    - `/dashboard/endpoints/` -> `端点 · NeutralNet`
    - `/dashboard/endpoints/detail/` -> `端点详情 · NeutralNet`
    - `/dashboard/sessions/trace/` -> `会话追踪 · NeutralNet`
    - `/dashboard/incidents/` -> `事件中心 · NeutralNet`
    - `/dashboard/incidents/rca/` -> `事件 RCA · NeutralNet`
    - `/dashboard/reports/` -> `报告与分析 · NeutralNet`
  - 公网域名回归：上述路径全部 `200`，且不再出现旧式 `*.html` 内链。
  - 旁路验证：`https://v6.residential-agent.com` 仍 `200`。
- Result:
  - v5 dashboard 目录路由已恢复正确映射，发布目标与链接一致性验收闭环。

### 2026-03-01 v6 多语言原型并入 + 本地/线上四轮回归
- Time: 2026-03-01 12:26:58 CST
- Context: 以 v6 页面为基线，合并 kimi-3d-v3 多语言版本到运行中的 kimi-3d-v2，并保持后端嵌套联调。
- Commands:
  - 构建: npm run build (kimi-3d-v2/app)
  - 发布: bash scripts/deploy_v6_nested.sh
  - 回归(本地split-origin): REGRESSION_BASE_URL=http://127.0.0.1:4173 REGRESSION_API_BASE_URL=https://v6.residential-agent.com REGRESSION_REPORT_TAG=local node scripts/run_v6_4round_regression.mjs
  - 回归(线上same-origin): REGRESSION_BASE_URL=https://v6.residential-agent.com REGRESSION_API_BASE_URL=https://v6.residential-agent.com REGRESSION_REPORT_TAG=server-postdeploy node scripts/run_v6_4round_regression.mjs
- Result: 多语言前端已上线 v6；本地与线上 4 轮网站逻辑/用户回归均 4/4 通过；报告落盘到 doc/reports。
- Next: 如需扩展语言质量，可补充页面级 i18n 文案验收清单与自动化快照断言。

### 2026-03-01 v3 新原型再次更新到 v6
- Time: 2026-03-01 13:39:23 CST
- Context: 用户要求按最新 /kimi-3d-v3-多国语言版本 原型再次更新 v6，并保持后端嵌套。
- Commands:
  - 同步: rsync v3 app i18n + Navigation -> kimi-3d-v2/app
  - 构建: npm run build (kimi-3d-v2/app)
  - 发布: bash scripts/deploy_v6_nested.sh
  - 回归: REGRESSION_REPORT_TAG=server-v3update node scripts/run_v6_4round_regression.mjs
- Result: 发布成功；线上4轮网站逻辑+用户回归 4/4 通过。

### 2026-03-01 文档全量核查与状态纠偏
- Time: 2026-03-01 23:29 CST
- Context: 用户要求检查 `/coin-vpn` 下 `docs` 与其他 md，确认项目现状并清理过时信息。
- Commands:
  - 文档扫描：`find . -name '*.md'`（排除 `node_modules` 噪声口径）
  - 状态核对：`bd show git-1nr git-8sr git-kkl --json`
  - 在线验证：`curl -I`（token/v5/v6）+ `curl /api/healthz` + SSH 到 `154.37.208.72` 查看服务与路径
  - 证书抽检：`openssl s_client ... | openssl x509 -noout -dates`
- Result:
  - beads 对账确认：`git-1nr=closed`、`git-8sr=closed`、`git-kkl=in_progress`。
  - 在线状态确认：`token/v5/v6` 全部 `200`，`token/v6 /api/healthz` 返回 `ok`。
  - 服务状态确认：`token-neutralnet-core.service`、`nginx` 均 `active`。
  - 已修正过时文档：`doc/PROJECT_SUMMARY.md`、`docs/TASK_RECORD.md`。
- Next:
  - 后续保持“每次状态变更后先对账 beads，再更新 summary/task 文档”的顺序，防止状态漂移。

### 2026-03-01 服务器/域名/账号台账建立与在线复核
- Time: 2026-03-01 23:49 CST
- Context: 用户要求集中整理“服务器、域名、管理账号、后台信息、前台信息”，并验证后形成可长期维护文档。
- Commands:
  - 时间序文档扫描：
    - `find docs doc -type f -name '*.md' | stat/sort`
    - `rg -n "(服务器|域名|账号|admin|dashboard|Cloudflare|token)" docs doc`
    - `sed -n` 读取 `key/server/projects/20260228-002701-coin-vpn-token.md`
  - 在线核验：
    - `curl` 抽检 token/v5/v6 与 dashboard/API 入口
    - `openssl s_client | openssl x509 -noout -enddate` 抽检证书有效期
    - `ssh root@154.37.208.72` 检查 `nginx`、`token-neutralnet-core.service`、监听端口、`nginx -T` 路由
  - Cloudflare 核验：
    - 使用 `global-api-key + X-Auth-Email` 查询 zone 与 DNS 记录
    - 使用 `cloudflare-token` 访问 `user/tokens/verify` 校验 token 形态
- Result:
  - 服务器、域名、前后台入口均在线，服务状态正常（`nginx`/`token-neutralnet-core.service` 均 `active`）。
  - token/v5/v6 三域名证书均有效（到期日均为 `2026-05-29`）。
  - Cloudflare zone 与 DNS 记录可读，三条 A 记录均指向 `154.37.208.72`。
  - 发现并记录凭据治理项：`cloudflare-token` 在 `tokens/verify` 返回 `Invalid API Token`。
  - 更新长期台账：`docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md`。
- Next:
  - 后续每次部署后按本台账第 6 节清单执行并更新时间戳。

### 2026-03-07 域名切换：v6 -> residential-agent.com；旧 residential-agent.com -> nayun.site
- Time: 2026-03-07 11:33 CST
- Context: 用户要求把 `v6.residential-agent.com` 对外主域切换到 `residential-agent.com`，并把原 `residential-agent.com` 站点迁移到 `nayun.site`，同时按指定证书路径配置 SSL，`nayun.site` 需通过 Cloudflare API 先完成 DNS 指向。
- Commands:
  - 证书与配置读取：
    - `/Users/cnyirui/git/key/ssl/residential-agent.com/key.md`
    - `/Users/cnyirui/git/key/ssl/nayun.site/key.md`
    - `/etc/nginx/sites-enabled/dev-projects.conf`
  - Cloudflare API：
    - 查询 zone：`residential-agent.com`、`nayun.site`
    - 新增 apex A 记录：`nayun.site -> 154.37.208.72`（proxied=true）
  - 证书落盘（源站）：
    - `/etc/nginx/ssl/residential-agent.com.origin.crt|key`
    - `/etc/nginx/ssl/nayun.site.origin.crt|key`
  - Nginx 域名切换：
    - 原 `server_name residential-agent.com` 块改为 `server_name nayun.site`
    - v6 块改为 `server_name v6.residential-agent.com residential-agent.com`
    - `sites-available` 与 `sites-enabled` 同步
    - 清理 `sites-enabled` 内 `dev-projects.conf.bak-*`，避免重复 server_name
  - 证书可用性修正：
    - 发现 `residential-agent.com` zone 为 `paused=true`（Cloudflare 代理链路未生效）
    - API token 无权限解除 pause（403）
    - 为避免公网证书不受信任，v6+residential 站点证书回退为公网可验证：
      - `/etc/letsencrypt/live/residential-agent.com-wildcard/fullchain.pem`
      - `/etc/letsencrypt/live/residential-agent.com-wildcard/privkey.pem`
- Result:
  - `residential-agent.com` 已切换到 v6 内容（NeutralNet V9）。
  - `v6.residential-agent.com` 继续可访问（与 residential 同站点内容）。
  - `nayun.site` 已通过 Cloudflare API 指向并生效，承载原 `residential-agent.com` 站点内容（首页 title=`Residential-Ip`）。
  - SSL 状态：
    - `residential-agent.com` / `v6.residential-agent.com`：Let's Encrypt E7（公网可验证）
    - `nayun.site`：公网 TLS 正常（Cloudflare 边缘证书），源站已准备 nayun Origin 证书。

### 2026-03-07 zone 启用后验证与证书链路校正
- Time: 2026-03-07 11:45 CST
- Context: 用户确认 `residential-agent.com` zone 已启用，要求验证并处理。
- Verification:
  - Cloudflare zone 状态：
    - `residential-agent.com`: `status=active`, `paused=False`
    - `nayun.site`: `status=active`, `paused=False`
  - 线上可用性：
    - `residential-agent.com`、`v6.residential-agent.com`、`nayun.site` 关键页面/API 均 `200`
- Fixes Applied:
  - 发现初次切换后 `v6` 对外可能暴露 Origin 证书链路，导致客户端校验风险。
  - 将原合并块拆分为两个 server：
    - `residential-agent.com`：使用 Origin 证书（`/etc/nginx/ssl/residential-agent.com.origin.crt|key`）
    - `v6.residential-agent.com`：使用公开 LE 证书（`/etc/letsencrypt/live/v6.residential-agent.com/*`）
  - `user/admin` 证书链路保持 LE，不受影响。
  - 同步 `sites-available -> sites-enabled` 并 `nginx -t && reload`。
- Result:
  - 对外证书（公网）全部受信任：
    - `residential-agent.com` -> LE E7
    - `v6.residential-agent.com` -> LE E8
    - `nayun.site` -> LE E7
  - 源站证书（本机 127.0.0.1 SNI）符合预期：
    - `residential-agent.com` -> Cloudflare Origin
    - `nayun.site` -> Cloudflare Origin
    - `v6.residential-agent.com` -> LE E8

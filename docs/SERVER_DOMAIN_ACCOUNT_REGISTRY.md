# Coin-VPN 服务器/域名/账号维护台账

> 项目: `coin-vpn (NeutralNet)`  
> 维护目标: 长期维护时快速定位服务器、域名、管理入口、前后台映射  
> 首次建立: 2026-03-01 23:45 CST  
> 最近验证: 2026-03-01 23:49 CST

---

## 1. 使用规则

1. 本文档只记录可公开运维元信息，不写明文密码、完整 token。
2. 每次部署或配置变更后必须更新“最近验证”时间与验证结果。
3. 任务状态以 `bd` 为真源；本文档只保留运行维护相关信息。

---

## 2. 服务器台账

| 项目 | 值 | 验证状态 |
|------|-----|----------|
| 主服务器 IP | `154.37.208.72` | ✅ 已连通 |
| SSH 管理账号 | `root` | ✅ 已验证 |
| SSH 方式 | 密钥登录（`/Users/cnyirui/git/key/id_ed25519_154_37_208_72`） | ✅ 已验证 |
| Web 服务 | `nginx` | ✅ `active` |
| 后端服务 | `token-neutralnet-core.service` | ✅ `active` |
| 后端监听 | `*:18110` | ✅ 已验证 |

服务文件（实测）:
- `/etc/systemd/system/token-neutralnet-core.service`
  - `WorkingDirectory=/root/code/coin-vpn/codex开发/neutralnet-core`
  - `Environment=PORT=18110`
  - `User=root`

---

## 3. 域名与前后台映射

| 域名 | 前台路径 | 后台/API 路径 | 当前状态 |
|------|----------|---------------|----------|
| `token.residential-agent.com` | `/var/www/token-marzban` | `/api/ -> http://127.0.0.1:18110/` | ✅ 200 |
| `v5.residential-agent.com` | `/var/www/v5-residential-agent` | 无（纯前端） | ✅ 200 |
| `v6.residential-agent.com` | `/var/www/v6-residential-agent` | `/api/ -> http://127.0.0.1:18110/` | ✅ 200 |

Nginx 关键映射（实测）:
- `server_name token.residential-agent.com` + `root /var/www/token-marzban`
- `server_name v5.residential-agent.com` + `root /var/www/v5-residential-agent`
- `server_name v6.residential-agent.com` + `root /var/www/v6-residential-agent`
- token/v6 站点均存在 `location /api/ { proxy_pass http://127.0.0.1:18110/; }`

---

## 4. 管理入口与账号信息

### 4.1 基础设施管理
- 管理账号: `root`（服务器级）
- 认证方式: SSH 密钥（不在本文存放明文凭据）
- 敏感凭据存放: `key/server` 目录（受控）

### 4.2 域名/DNS 管理（Cloudflare）
- 主账号标识（API 回包）: `System@cnyirui.cn's Account`
- Zone: `residential-agent.com`（`ead182ce0c862e58d55c71e2fe47d76c`）
- Name Servers: `james.ns.cloudflare.com`、`linda.ns.cloudflare.com`
- 凭据文件:
  - `/Users/cnyirui/git/key/cloudflare/global-api-key`
  - `/Users/cnyirui/git/key/cloudflare/origin-ca-key`
  - `/Users/cnyirui/git/key/cloudflare/cloudflare-token`
  - `/Users/cnyirui/git/key/cloudflare/cloudflare-zones.env`
- 当前验证结论:
  - 使用 `X-Auth-Email + X-Auth-Key` 可读取 zone 与 DNS 记录（token/v5/v6 记录存在且指向 `154.37.208.72`）。
  - `cloudflare-token` 对 `user/tokens/verify` 返回 `Invalid API Token`，后续建议更换为明确可验证的 API Token 并更新脚本调用方式。

### 4.3 业务前后台账号（应用层）
- 来源: `key/server/projects/20260228-002701-coin-vpn-token.md`
- Token 前端账号: `无`
- Token 后端账号: `无`
- v5 前端账号: `无`
- v6 前端账号: `无`
- 说明: 当前站点以静态页面 + API 直接访问为主，未启用独立登录账户体系。

### 4.4 后台/API 管理入口
- 健康检查:
  - `https://token.residential-agent.com/api/healthz`
  - `https://v6.residential-agent.com/api/healthz`
- 管理接口:
  - `https://token.residential-agent.com/api/v1/admin/policies`
  - `https://token.residential-agent.com/api/v1/portal/admin`

说明:
- 当前验证结果为 `HTTP 200`，未观测到额外登录挑战（如 `401` 基本认证挑战）。
- 若后续接入鉴权，需在本节增加“账号体系与授权方式”。

### 4.5 前台/后台页面入口
- 前台入口:
  - `https://token.residential-agent.com/`
  - `https://token.residential-agent.com/docs.html`
  - `https://v5.residential-agent.com/`
  - `https://v6.residential-agent.com/`
  - `https://v5.residential-agent.com/dashboard/`
  - `https://v6.residential-agent.com/dashboard/`
- 后台页面（静态管理页）:
  - `https://token.residential-agent.com/admin_dashboard.html`
  - `/admin_analytics.html`
  - `/admin_endpoints.html`
  - `/admin_governance.html`
  - `/admin_hosts.html`
  - `/admin_kyc.html`
  - `/admin_marketing.html`
  - `/admin_support.html`
  - `/admin_treasury.html`
  - `/admin_users.html`

---

## 5. 在线验证摘要（2026-03-01 23:49 CST）

### 5.1 前台可用性
- `token.residential-agent.com` -> `200`
- `v5.residential-agent.com` -> `200`
- `v6.residential-agent.com` -> `200`
- `v6.residential-agent.com/dashboard/` -> `200`

### 5.2 后台/API 可用性
- `token.residential-agent.com/api/healthz` -> `{"status":"ok","service":"neutralnet-core","backend":"file"}`
- `v6.residential-agent.com/api/healthz` -> `{"status":"ok","service":"neutralnet-core","backend":"file"}`
- `token.residential-agent.com/api/v1/admin/policies` -> `200`
- `token.residential-agent.com/api/v1/portal/admin` -> `200`

### 5.3 服务器运行态（SSH 抽检）
- `hostname` -> `ser834761672262`
- `nginx` -> `active`
- `token-neutralnet-core.service` -> `active`
- 监听端口 -> `80/443/18110`
- Nginx 映射确认:
  - `token.residential-agent.com` -> `/var/www/token-marzban` + `/api -> 127.0.0.1:18110`
  - `v5.residential-agent.com` -> `/var/www/v5-residential-agent`
  - `v6.residential-agent.com` -> `/var/www/v6-residential-agent` + `/api -> 127.0.0.1:18110`

### 5.4 TLS 有效期（抽检）
- token: `notAfter=May 29 02:25:37 2026 GMT`
- v5: `notAfter=May 29 07:48:00 2026 GMT`
- v6: `notAfter=May 29 10:48:07 2026 GMT`

---

## 6. 维护更新清单（每次改动后执行）

1. 线上检查 `token/v5/v6` 首页 + `token/v6 /api/healthz`。
2. SSH 到 `154.37.208.72` 检查 `nginx` 与 `token-neutralnet-core.service`。
3. 若域名/证书有变更，更新本文件第 3/5 节。
4. 将变更写入：
   - `doc/run-record.md`
   - `doc/change-record.md`
   - `doc/regression-record.md`
   - `docs/development-log.md`
   - `docs/regression-report.md`

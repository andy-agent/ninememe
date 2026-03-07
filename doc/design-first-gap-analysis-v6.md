# Design-First Gap Analysis (v6 Baseline)

- Baseline page: `https://v6.residential-agent.com` (captured on 2026-02-28)
- Code baseline: `kimi-3d-v2/app` + `codex开发/neutralnet-core`
- Requirement reference: `研究草案/gpt-v19.md`, `研究草案/kimi-v19.md`, `doc/需求文档/README.md`

## 功能对照表（仅列 ⚠️ / ❌）

| 模块 | 页面基线 | 代码初始状态 | 处理结果 |
|---|---|---|---|
| Dashboard 深链访问 | `/dashboard/*` 需可直接打开 | ⚠️ `vite.config.ts` 使用 `base: './'`，生产环境深链会请求 `/dashboard/assets/*` | ✅ 改为 `base: '/'`，并发布上线验证 `/dashboard/projects` 可直接打开 |
| Overview 实时数据 | 页面标注 `Live API mode` 与实时指标 | ⚠️ `Overview.tsx` 全量 mock，未接后端 | ✅ 接入 `/api/v1/ops/dashboard`、`/api/v1/ops/alerts`、`/api/v1/ops/hosts`，失败时 fallback，成功时空态显示 |
| 端点状态数据源 | Endpoint Status 需要真实后端支撑 | ❌ 后端无主机列表接口 | ✅ 新增 `GET /v1/ops/hosts` 并补集成测试 |
| API 参数命名兼容 | 页面文档示例存在 `needsSHA` | ⚠️ 后端仅接受 `needsSha` | ✅ 后端兼容 `needsSHA`、`needs_sha`、`needs_residential`（统一归一到 `needsSha`/`needsResidential`） |
| v6 前后端嵌套部署 | 同域 `前端 + /api` | ❌ v6 nginx 仅静态站，`/api/healthz` 返回 HTML | ✅ v6 server block 增加 `/api` 反代到 `127.0.0.1:18110`，线上返回 JSON |
| 本地+服务器自动化 | 需要一键化发布与回归 | ❌ 无统一脚本 | ✅ 新增 `scripts/deploy_v6_nested.sh`（build/sync/restart/regression） |

## AI 推演补全说明

1. 页面显示 `Live API mode`，但初始实现为纯 mock，因此推导必须接后端实时数据接口（符合“以页面可见行为为准”）。
2. 页面文档使用 `needsSHA`，而后端契约使用 `needsSha`，为避免页面示例与联调失败，推导后端应做别名兼容。
3. 用户要求“本地和服务器全自动化前后端嵌套”，推导最小可执行闭环为：本地双端构建 + 远端同步 + 服务重启 + 在线回归。

## 需求冲突标注

1. `// TODO: 需求冲突（命名口径）`  
   页面/API示例中存在 `needsSHA`（大写 SHA），需求与后端实现口径为 `needsSha`。  
   当前处理：后端兼容两种写法；后续建议统一外部文档到 `needsSha`。

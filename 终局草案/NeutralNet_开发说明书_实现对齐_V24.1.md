# NeutralNet 开发说明书（实现对齐版 V24.1）

**文档类型**：功能需求解释 + 功能实现描述 + 开发规范 + 回归验证标准  
**适用对象**：未接触过本项目的新研发/测试/SRE/Agent  
**生效时间**：2026-02-28  
**状态**：替代 `NeutralNet_开发说明书_实现对齐_V24.md` 作为实现验收基线  
**代码目录（Canonical）**：`/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core`

---

## 0. V24 -> V24.1 修订说明（一次性修正 6 项）

1. 修正代码路径：由旧路径 `.../研究草案/neutralnet-core` 更新为 canonical 路径 `.../codex开发/neutralnet-core`。  
2. 修正回归结果：从历史 `5 files / 7 tests` 更新为当前可复现实测结果（见第 7 章）。  
3. 修正回归命令口径：`npm run regression` 实际包含 `db:migrate + typecheck + lint + test + build + postgres:smoke`。  
4. 修正“下一步”描述：PostgreSQL + migration 已落地，不再作为未来项。  
5. 补充新增实现能力：项目介绍、区块链记录查询、回执查询、后台聚合页面等接口纳入标准。  
6. 新增统一验收清单：明确“以 V24.1 为验收标准”的通过门槛和证据要求。

---

## 1. 开发意图

- 构建 NeutralNet 可运行核心后端，实现会话路由、经济握手、离链账本、风控熔断、申诉、审计回执。
- 支持前后端一体化门户，提供项目介绍、区块链记录查询、闭环演练、运维与策略可视化。
- 提供可自动回归、可追溯、可持续接力开发的工程基线。

---

## 2. 工程结构

- `src/api`：HTTP 接口层（请求校验、路由、错误码、页面输出）。
- `src/services`：业务服务层（FR 逻辑实现与聚合查询）。
- `src/domain`：状态机、存储抽象、WAL/snapshot、PostgreSQL store。
- `src/types`：统一数据模型。
- `tests/unit`：算法与状态机单元测试。
- `tests/integration`：全链路与门户/查询集成测试。
- `scripts`：bootstrap、migrate、regression、joint-debug、load-test。
- `artifacts`：回归与联调证据输出目录。
- 前端门户：`/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-portal`。

---

## 3. 功能需求解释与实现描述（FR 对齐）

### FR-001 节点注册与发现
- 说明：按区域发现可用节点。
- 实现：`POST /v1/sessions/discover`，返回候选 host 列表。

### FR-002 显式分级路由
- 说明：支持显式能力约束并提供 fallback。
- 实现：`needsResidential`、`needsSha` 入参；L2>L1>L0 + score 排序；区域无可用时全局回退。

### FR-003 经济握手
- 说明：调用前必须通过预算与挑战校验。
- 实现：`POST /v1/sessions/handshake`，校验 `budgetNc`、`unitPriceNc`、`challengeNonce`，计算 quota。

### FR-004 会话状态机
- 说明：会话状态按合法路径流转，非法流转拒绝。
- 实现：`src/domain/stateMachine.ts`，非法流转返回 `NN-4003`。

### FR-005 SHA 账号池自动切换
- 说明：active/standby 账号池异常自动切换。
- 实现：`store.failoverProvider()` + invoke 调试触发路径 `simulateProviderFailover`。

### FR-006 调用适配层
- 说明：统一调用行为与计费记录。
- 实现：`POST /v1/sessions/{id}/invoke`，统一 usage 账本输出与响应结构。

### FR-007 NC 离链账本
- 说明：调用与结算事件必须持久化并可恢复。
- 实现：file store（`snapshot + WAL`）与 PostgreSQL store 双后端。

### FR-008 分账与风险池
- 说明：按策略分配 host/platform/risk 并写风险池账本。
- 实现：`POST /v1/settlements/netting`。

### FR-009 Iron Dome 熔断
- 说明：连续失败触发告警与状态升级。
- 实现：`warning -> degraded -> blocked`，blocked 节点不参与 discover。

### FR-010 申诉工单
- 说明：支持工单创建与审批赔付。
- 实现：`POST /v1/appeals`、`PATCH /v1/appeals/{id}`。

### FR-011 SLA 与惩罚
- 说明：输出成功率、P95 延迟与惩罚值。
- 实现：`GET /v1/hosts/{id}/sla`。

### FR-012 可验证审计回执
- 说明：会话回执可追溯可校验。
- 实现：`GET /v1/audit/receipts/{sessionId}`，返回 `digest + signature`。

### FR-013 运维看板与告警
- 说明：提供运行态总览与告警读取。
- 实现：`GET /v1/ops/dashboard`、`GET /v1/ops/alerts`。

### FR-014 A2A Phase-1 预留
- 说明：保留协议预留位。
- 实现：`POST /v1/a2a/handshake` 返回协议版本信息。

### FR-015 管理后台策略能力
- 说明：支持策略读取与变更。
- 实现：`GET/PATCH /v1/admin/policies`。

---

## 4. 扩展能力（V24.1 纳入验收）

### EX-001 区块链状态可观测
- `GET /v1/blockchain/status`
- 输出链路模型、链上发布阶段、测试入口与证据 API。

### EX-002 项目介绍聚合接口
- `GET /v1/project/intro`
- 输出架构摘要、FR 覆盖状态、证据接口清单。

### EX-003 区块链记录查询
- `GET /v1/blockchain/records`
- 支持 `clientId`、`sessionId`、`type`、`limit` 过滤，输出汇总与明细。

### EX-004 区块链回执查询
- `GET /v1/blockchain/receipts`
- 支持 `sessionId`、`limit` 过滤，输出审计回执列表。

### EX-005 后台聚合页面
- `GET /v1/portal/admin`
- 提供后台聚合查询页面（项目介绍、状态、记录、回执、运维、策略）。

### EX-006 闭环演练页面/接口
- `GET /v1/demo/page`
- `POST /v1/demo/run`
- 一次调用完成 discover->handshake->invoke->close->settle。

---

## 5. 功能接口清单（V24.1）

### 5.1 核心接口
- `POST /v1/sessions/discover`
- `POST /v1/sessions/handshake`
- `POST /v1/sessions/{id}/invoke`
- `POST /v1/sessions/{id}/close`
- `POST /v1/settlements/netting`
- `GET /v1/ledger/{clientId}`
- `POST /v1/appeals`
- `PATCH /v1/appeals/{id}`
- `GET /v1/hosts/{id}/sla`
- `GET /v1/audit/receipts/{sessionId}`
- `GET /v1/ops/dashboard`
- `GET /v1/ops/alerts`
- `POST /v1/a2a/handshake`
- `GET /v1/admin/policies`
- `PATCH /v1/admin/policies`

### 5.2 扩展接口
- `GET /v1/blockchain/status`
- `GET /v1/project/intro`
- `GET /v1/blockchain/records`
- `GET /v1/blockchain/receipts`
- `GET /v1/portal/admin`
- `GET /v1/demo/page`
- `POST /v1/demo/run`

---

## 6. 开发规范

- 所有请求必须经过 zod schema 校验。
- 所有业务错误使用统一错误码（`NN-400x`、`NN-500x`）。
- 关键状态变更必须持久化（file: snapshot+WAL；postgres: 表级持久化）。
- 关键业务变更必须具备对应 unit/integration test。
- 交付前必须执行：`npm run regression`。
- 发布后必须执行线上关键接口核验（healthz + core + extended）。

---

## 7. 回归验证标准（当前可复现）

### 7.1 回归命令（实际）
- `npm run regression`
- 内含：
  - `npm run db:migrate:all`
  - `npm run typecheck`
  - `npm run lint`
  - `npm run test`
  - `npm run build`
  - `npm run postgres:smoke`

### 7.2 当前回归结果（2026-02-28）
- Test Files：`10 passed`
- Tests：`17 passed`
- 回归日志：
  - `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core/artifacts/regression/regression-20260228-123626.log`
  - `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core/artifacts/regression/regression-20260228-123244.log`
  - `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core/artifacts/regression/regression-20260228-121335.log`
- 补充说明：
  - 已补齐自动化覆盖：`/v1/ops/dashboard`、`/v1/a2a/handshake`、`/v1/demo/page`（集成测试）。

### 7.3 线上验证最小集合（token 环境）
- `GET https://token.residential-agent.com` -> 200
- `GET https://token.residential-agent.com/api/healthz` -> 200
- `GET https://token.residential-agent.com/api/v1/project/intro` -> 200
- `GET https://token.residential-agent.com/api/v1/blockchain/records` -> 200
- `GET https://token.residential-agent.com/api/v1/blockchain/receipts` -> 200
- `GET https://token.residential-agent.com/api/v1/portal/admin` -> 200
- `POST https://token.residential-agent.com/api/v1/demo/run` -> 200

---

## 8. 验收清单（以 V24.1 为标准）

### 8.1 必须全部通过
- [x] FR-001 ~ FR-015 对应接口可用且测试覆盖。
- [x] EX-001 ~ EX-006 扩展能力全部可用。
- [x] `npm run regression` 全量通过。
- [x] token 线上关键接口全量通过。
- [x] 证书链有效（`token.residential-agent.com`，公有 CA 可验证）。
- [x] 文档与运行记录更新到最新时间点。

### 8.2 证据矩阵（2026-02-28）
| 验收项 | 结果 | 证据 |
|---|---|---|
| FR-001~FR-015 接口与测试覆盖 | 通过 | `tests/integration/*.test.ts`、`tests/unit/*.test.ts`、`npm run test`（17 passed） |
| EX-001~EX-006 扩展能力 | 通过 | `GET /v1/blockchain/status`、`GET /v1/project/intro`、`GET /v1/blockchain/records`、`GET /v1/blockchain/receipts`、`GET /v1/portal/admin`、`GET /v1/demo/page`、`POST /v1/demo/run` |
| 全量回归 | 通过 | `npm run regression`，日志：`artifacts/regression/regression-20260228-123626.log` |
| token 线上关键接口 | 通过 | `https://token.residential-agent.com` + `/api/healthz` + `/api/v1/project/intro` + `/api/v1/blockchain/records` + `/api/v1/blockchain/receipts` + `/api/v1/portal/admin` + `/api/v1/demo/run` |
| token 证书链 | 通过 | `CN=token.residential-agent.com`，Issuer=`Let's Encrypt E8` |
| 记录文档同步 | 通过 | `doc/run-record.md`、`doc/regression-record.md`、`doc/change-record.md` 最新条目 |

### 8.3 不通过判定
- 任何核心/扩展接口返回 5xx 或语义不一致。
- regression 任一步骤失败。
- 线上证书链异常（例如 `ERR_CERT_AUTHORITY_INVALID`）。

---

## 9. 本地运行说明（Canonical）

1. `cd /Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core`
2. `npm run bootstrap`
3. `npm run dev`
4. 健康检查：`GET http://127.0.0.1:3100/healthz`

---

## 10. 当前边界与下一步（V24.1）

- 当前已具备 file/postgres 双后端与迁移能力（不再是待办）。
- 仍建议后续增强：
  - 引入消息队列与异步结算任务。
  - 增加压测与混沌自动化场景。
  - 管理页鉴权与权限分层（当前 token 门户默认无登录）。

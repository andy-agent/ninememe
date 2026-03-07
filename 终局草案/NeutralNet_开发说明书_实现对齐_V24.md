# NeutralNet 开发说明书（实现对齐版 V24）

**文档类型**：功能需求解释 + 功能实现描述 + 开发规范 + 回归验证标准  
**适用对象**：未接触过本项目的新研发/测试/SRE/Agent  
**代码目录**：`/Users/cnyirui/coin-vpn/研究草案/neutralnet-core`

---

## 1. 开发意图

- 构建 NeutralNet 的可运行核心后端，实现会话路由、经济握手、离链账本、风控熔断、申诉、审计回执。
- 提供可自动回归和可追溯的工程基线，确保后续 Agent 可以直接接力开发。

---

## 2. 工程结构

- `src/api`：HTTP 接口层（请求校验、路由、错误码）。
- `src/services`：业务服务层（FR 逻辑实现）。
- `src/domain`：状态机、数据存储、WAL/snapshot 持久化。
- `src/types`：统一数据模型。
- `tests/unit`：算法与状态机单元测试。
- `tests/integration`：全链路集成测试。
- `scripts`：环境 bootstrap、回归、联合调试脚本。
- `artifacts`：回归与联调证据输出目录。

---

## 3. 功能需求解释与实现描述

### FR-001 节点注册与发现
- 说明：按区域发现可用节点。
- 实现：`POST /v1/sessions/discover`，返回候选 host 列表。

### FR-002 显式分级路由
- 说明：优先高等级高分节点，支持 fallback。
- 实现：`src/services/router.ts`，L2>L1>L0 + score 排序，区域无可用时全局回退。

### FR-003 经济握手
- 说明：会话调用前必须完成预算和挑战校验。
- 实现：`POST /v1/sessions/handshake`，校验 `budgetNc`、`unitPriceNc`、`challengeNonce`，计算 quota。

### FR-004 会话状态机
- 说明：会话状态必须按合法路径流转。
- 实现：`src/domain/stateMachine.ts`，阻断非法流转并返回 `NN-4003`。

### FR-005 SHA 账号池自动切换
- 说明：账号池 active/standby，异常时自动切换。
- 实现：`src/domain/store.ts` + `simulateProviderFailover` 调试路径。

### FR-006 调用适配层
- 说明：统一调用行为，隔离上游差异。
- 实现：`POST /v1/sessions/{id}/invoke`，统一 usage 计费与返回结构。

### FR-007 NC 离链账本
- 说明：调用与结算事件必须持久化并可恢复。
- 实现：`data/snapshot.json` + `data/ledger.wal.log`。

### FR-008 分账与风险池
- 说明：结算时分配 host/platform/risk。
- 实现：`POST /v1/settlements/netting`，按策略百分比分账并写风险池账本。

### FR-009 Iron Dome 熔断
- 说明：连续失败触发 P2/P1/P0 风险状态升级。
- 实现：`warning -> degraded -> blocked`，blocked 节点不再参与 discover。

### FR-010 申诉工单
- 说明：支持工单创建和审批。
- 实现：`POST /v1/appeals`、`PATCH /v1/appeals/{id}`，支持审批赔付。

### FR-011 SLA 与惩罚
- 说明：对 host 成功率和延迟进行量化。
- 实现：`GET /v1/hosts/{id}/sla`，返回 successRate、p95、penalty。

### FR-012 可验证审计回执
- 说明：每个会话可生成可校验回执。
- 实现：`GET /v1/audit/receipts/{sessionId}`，返回 `digest + signature`。

### FR-013 运维看板与告警
- 说明：提供运行态总览与告警读取。
- 实现：`GET /v1/ops/dashboard`、`GET /v1/ops/alerts`。

### FR-014 A2A Phase-1 预留
- 说明：保留后续 Agent 对接协议位。
- 实现：`POST /v1/a2a/handshake` 返回协议版本信息。

### FR-015 管理后台策略能力
- 说明：支持策略读取与变更。
- 实现：`GET/PATCH /v1/admin/policies`。

---

## 4. 功能接口清单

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

---

## 5. 开发规范

- 所有请求必须走 zod schema 校验。
- 所有业务错误必须输出统一错误码（`NN-400x`、`NN-500x`）。
- 关键状态变更必须持久化到 snapshot + WAL。
- 关键业务变更必须有对应单元或集成测试。
- 交付前必须执行：`npm run regression`。

---

## 6. 回归验证标准

### 回归命令
- `npm run regression`
- 内含：`typecheck + lint + vitest`

### 当前回归结果
- Test Files：5 passed
- Tests：7 passed
- 回归日志：
  - `/Users/cnyirui/coin-vpn/研究草案/neutralnet-core/artifacts/regression/regression-20260218-001920.log`
  - `/Users/cnyirui/coin-vpn/研究草案/neutralnet-core/artifacts/regression/regression-20260218-002104.log`

### 联合调试结果
- 命令：`npm run joint-debug`
- 结果：discover -> handshake -> invoke -> close -> settle 全链路通过。
- 联调日志：
  - `/Users/cnyirui/coin-vpn/研究草案/neutralnet-core/artifacts/joint-debug/20260218-001928/result.json`
  - `/Users/cnyirui/coin-vpn/研究草案/neutralnet-core/artifacts/joint-debug/20260218-002113/result.json`

---

## 7. 本地运行说明

1. `cd /Users/cnyirui/coin-vpn/研究草案/neutralnet-core`
2. `npm run bootstrap`
3. `npm run dev`
4. 健康检查：`GET http://127.0.0.1:3100/healthz`

---

## 8. 当前边界与下一步

- 当前实现为单服务基线，便于验证与迭代。
- 下一步建议：
  - 持久层切换到 PostgreSQL + migration。
  - 引入消息队列与异步结算任务。
  - 增加压测与混沌自动化场景覆盖。

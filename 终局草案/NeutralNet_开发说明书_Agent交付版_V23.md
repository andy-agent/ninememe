# NeutralNet 开发说明书（Agent交付版）V23

**文档类型**：功能需求说明书（FRD）+ 技术设计说明书（TDD）+ 开发规范 + 回归验证标准  
**版本**：V23.0  
**日期**：2026-02-17  
**读者对象**：从未接触过本项目资料的新成员（产品、研发、测试、SRE、执行型 Agent）  
**文档目标**：让新人仅凭本文件即可理解开发意图、完整功能、实现方式、开发约束与可回归验证标准，并据此执行开发。  

---

## 0. 文档使用说明

### 0.1 如何使用本文件
1. 先读第 1~3 章，建立业务与术语上下文。  
2. 再读第 4~8 章，明确功能需求与实现边界。  
3. 然后读第 9~12 章，按规范编码与测试。  
4. 最后按第 13~15 章执行发布与开发计划。  

### 0.2 本文件与其它文档关系
- 本文件是**唯一执行主文档**。  
- 若与旧文档冲突，以本文件为准。  
- 旧文档仅作背景参考，不作为执行依据。  

---

## 1. 开发意图（新人必须先理解）

### 1.1 业务意图
NeutralNet 要解决的问题不是“模型能力不足”，而是“跨主权区 AI 服务不可用或不稳定”。系统通过分层网络与托管执行能力，把跨区访问与结算从人工流程变成标准化服务。

### 1.2 产品意图
构建一套可运营、可观测、可审计、可扩展的基础设施，支持：
- 稳定访问（L0/L1/L2）
- 托管能力（SHA）
- 成本前置防滥用（Economic Handshake）
- 风控闭环（Iron Dome）
- 高频结算（NC 离链记账 + 周期净额）

### 1.3 技术意图
把复杂问题拆为可独立开发的平面与服务，确保：
- 模块边界清晰
- 高并发可扩展
- 故障可隔离可回滚
- 指标可量化可回归

---

## 2. 一页系统概览（给零上下文人员）

### 2.1 核心定义
- `L0 = Relay-only`
- `L1 = Shared Exit`
- `L2 = Dedicated Exit + SHA`

### 2.2 核心对象
- **Client/Agent**：调用方
- **Relay**：中继
- **Exit**：出口
- **SHA**：托管执行者（账号池/适配层/申诉）
- **NC**：消费点数（离链）
- **NEUT**：质押与治理资产

### 2.3 四平面架构
1. Data Plane：Relay / Exit / SHA  
2. Control Plane：Registry / Route / Policy / Reputation  
3. Economic Plane：Ledger / Settlement / Stake / Risk Pool  
4. Ops Plane：Telemetry / Circuit Breaker / Audit / SRE  

---

## 3. 术语表（执行口径）

| 术语 | 定义 | 执行口径 |
|---|---|---|
| Session | 一次完整调用生命周期 | 必须状态机驱动 |
| Economic Handshake | 建连前预算与风险校验 | 必须先于调用执行 |
| Quota | 可用调用资源额度 | 由函数计算，不可硬编码 |
| Iron Dome | 风控执行系统 | 三级熔断，配置化阈值 |
| Risk Pool | 风险资金池 | 按规则赔付，不做“洗白”承诺 |
| SLA | 服务等级协议 | 指标化 + 惩罚机制 |
| Audit Receipt | 可校验执行回执 | 必须签名并可追溯 |

---

## 4. 功能需求总览（FR）

### 4.1 功能域
- FR-A：接入与发现
- FR-B：路由与会话
- FR-C：托管执行（SHA）
- FR-D：经济系统与结算
- FR-E：风控与熔断
- FR-F：申诉与 SLA
- FR-G：审计与可观测
- FR-H：运营管理

### 4.2 功能优先级
- P0：必须首期上线（无此项不可运行）
- P1：增强稳定性与可运营性（首期后 1 个迭代）
- P2：平台化扩展（中期）

---

## 5. 详细功能需求（功能解释 + 实现描述 + 验收）

## FR-001 节点注册与发现（P0）

**功能需求解释**：系统必须支持 Relay/Exit/SHA 节点注册、健康状态维护、能力标签检索。  
**功能实现描述**：
- 实现 Endpoint Registry 服务。  
- 支持 `register/update/heartbeat/query`。  
- 节点元数据含 `type/tier/region/model_family/pricing/sla/reputation/stake`。  

**验收标准**：
- 注册后 3 秒内 discover 可见。  
- 失联超过阈值自动标记 `degraded/down`。  

**回归用例**：TC-001, TC-002, TC-003。

---

## FR-002 显式分级路由（P0）

**功能需求解释**：客户端通过显式字段决定 L0/L1/L2，不允许通过流量猜测路由。  
**功能实现描述**：
- 输入字段 `needs_residential`、`needs_sha`。  
- 输出 `primary + fallback` endpoint。  
- 路由评分函数可配置。  

**验收标准**：
- 相同输入在同配置下输出稳定一致。  
- primary 节点失效时 1 秒内切换 fallback。  

**回归用例**：TC-010, TC-011, TC-012。

---

## FR-003 经济握手（P0）

**功能需求解释**：调用前必须完成预算签名校验与预付校验，必要时触发挑战。  
**功能实现描述**：
- 接口：`POST /v1/sessions/handshake`。  
- 校验：`budget_signature`、`prepay_nc`。  
- 策略：PoW/追加质押/限流。  

**验收标准**：
- 无有效签名请求不得进入 RUNNING。  
- 高风险请求触发挑战并可追踪原因。  

**回归用例**：TC-020, TC-021, TC-022。

---

## FR-004 会话状态机（P0）

**功能需求解释**：所有会话必须按统一状态机流转。  
**功能实现描述**：
- 状态：`NEW -> DISCOVERED -> HANDSHAKE_PENDING -> ESTABLISHED -> RUNNING -> SETTLING -> CLOSED`。  
- 失败状态：`FAILED`（任意可达）。  
- 非法转移必须拒绝并记录日志。  

**验收标准**：
- 非法状态转移拒绝率 100%。  
- 状态事件可完整重放。  

**回归用例**：TC-030, TC-031, TC-032。

---

## FR-005 SHA 账号池与自动切换（P0）

**功能需求解释**：L2 服务必须具备 active/standby 账号池，账号异常可自动切换。  
**功能实现描述**：
- SHA Runtime 管理账号健康。  
- 异常检测触发 failover。  
- 适配层统一 OpenAI-compatible 接口。  

**验收标准**：
- active 异常后自动切换成功率 >99%。  
- 平均切换时长 <= 2 秒。  

**回归用例**：TC-040, TC-041, TC-042。

---

## FR-006 调用适配层（P0）

**功能需求解释**：不同模型族调用必须通过统一接口对外提供。  
**功能实现描述**：
- Provider Adapter 抽象（gpt/claude/gemini/kimi/deepseek/doubao）。  
- 统一输入输出结构。  
- 统一错误映射与重试策略。  

**验收标准**：
- 同一业务请求在不同 provider 的响应结构一致。  
- 适配层错误码可追踪到 provider 原因。  

**回归用例**：TC-050, TC-051。

---

## FR-007 NC 离链账本（P0）

**功能需求解释**：高频消费必须离链记账，避免逐笔链上性能瓶颈。  
**功能实现描述**：
- 账本事件写入 `ledger_entries`。  
- 采用 WAL + 快照 + 重放恢复。  
- 日度净额结算。  

**验收标准**：
- 宕机恢复后无账本丢失。  
- 对账一致性 100%。  

**回归用例**：TC-060, TC-061, TC-062。

---

## FR-008 分账与风险池（P0）

**功能需求解释**：结算必须将收益与风险资金按规则分配。  
**功能实现描述**：
- 分账规则：Host/Platform/RiskPool（配置化）。  
- 风险池支持 funding/payout/reserve 调整。  
- 理赔流程状态机可追溯。  

**验收标准**：
- 分账金额与账本金额严格一致。  
- 理赔单全链路可追踪。  

**回归用例**：TC-070, TC-071。

---

## FR-009 Iron Dome 三级熔断（P0）

**功能需求解释**：异常流量必须触发渐进式熔断，避免系统级扩散。  
**功能实现描述**：
- Level1：Throttle + Notify  
- Level2：Reset + Freeze  
- Level3：Isolate + Ban  
- 阈值策略按 tier 与 region 配置化。  

**验收标准**：
- 各级熔断触发与动作一致。  
- 误杀可回滚并留痕。  

**回归用例**：TC-080, TC-081, TC-082。

---

## FR-010 申诉工单系统（P1）

**功能需求解释**：封禁后必须可发起、跟踪、完成申诉流程。  
**功能实现描述**：
- `appeal_cases` 生命周期管理。  
- SLA 窗口计时与超时处理。  
- 申诉结果回写信誉与奖惩。  

**验收标准**：
- 工单状态完整可追踪。  
- 超时触发惩罚逻辑正确。  

**回归用例**：TC-090, TC-091。

---

## FR-011 SLA 计算与惩罚（P1）

**功能需求解释**：SLA 不只是展示指标，必须触发约束行为。  
**功能实现描述**：
- 计算 `availability/latency/appeal_success/recovery_time/dispute_rate`。  
- 惩罚动作：降级/扣分/罚没/限流。  
- 生成 Host SLA 周报。  

**验收标准**：
- SLA 指标日度计算准确。  
- 违约动作自动执行率 100%。  

**回归用例**：TC-100, TC-101。

---

## FR-012 可验证执行与审计回执（P1）

**功能需求解释**：系统必须可证明“执行了什么规则”。  
**功能实现描述**：
- 规则哈希登记。  
- 配置签名版本化。  
- 抽样探测记录。  
- `audit_receipts` 签名输出。  

**验收标准**：
- 任意会话可追溯规则版本。  
- 回执签名可校验通过。  

**回归用例**：TC-110, TC-111。

---

## FR-013 运维看板与告警（P1）

**功能需求解释**：系统必须提供可观测能力，支持主动运维。  
**功能实现描述**：
- 采集 metrics/logs/traces。  
- 核心看板：成功率、延迟、账本一致性、SLA、熔断。  
- 告警等级：P0/P1/P2。  

**验收标准**：
- 关键链路追踪覆盖率 >95%。  
- P0 告警平均触达时间 <1 分钟。  

**回归用例**：TC-120, TC-121。

---

## FR-014 A2A Phase-1 接口预留（P2）

**功能需求解释**：支持客观能力交易的最小协议与结算接口。  
**功能实现描述**：
- 定义 discover/list/invoke/settle 基础对象。  
- 不在首期实现复杂主观仲裁。  

**验收标准**：
- 协议对象兼容现有 Session/Settlement 体系。  

**回归用例**：TC-130。

---

## FR-015 管理后台能力（P2）

**功能需求解释**：运营侧需可配置策略与审计。  
**功能实现描述**：
- 阈值配置、权重配置、冻结策略、理赔审核。  
- 配置变更审计日志。  

**验收标准**：
- 所有策略变更有操作者与时间戳。  

**回归用例**：TC-140。

---

## 6. 非功能需求（NFR）

| 编号 | 要求 | 标准 |
|---|---|---|
| NFR-001 | 可用性 | 系统成功率 >99% |
| NFR-002 | 性能 | 同区 P95 <200ms |
| NFR-003 | 可靠性 | 账本一致性 100% |
| NFR-004 | 可恢复性 | 故障恢复 RTO <= 15min |
| NFR-005 | 可观测性 | 核心链路追踪覆盖 >95% |
| NFR-006 | 可扩展性 | 10k 并发基线可通过压测 |
| NFR-007 | 审计性 | 关键操作可追溯率 100% |

---

## 7. 接口规范（新人可直接实现）

## 7.1 核心 API
- `POST /v1/sessions/discover`
- `POST /v1/sessions/handshake`
- `POST /v1/sessions/{id}/invoke`
- `POST /v1/sessions/{id}/close`
- `POST /v1/settlements/netting`
- `GET /v1/ledger/{client_id}`
- `POST /v1/appeals`
- `PATCH /v1/appeals/{id}`
- `GET /v1/hosts/{id}/sla`
- `GET /v1/audit/receipts/{session_id}`

## 7.2 最小请求示例

```json
{
  "needs_residential": true,
  "needs_sha": true,
  "target_region": "US",
  "model_family": "gpt",
  "latency_budget_ms": 800,
  "budget_nc": 120
}
```

## 7.3 错误码规范（首版）
- `NN-4001`：Invalid Request
- `NN-4002`：Invalid Signature
- `NN-4003`：Insufficient Budget
- `NN-4004`：Quota Exceeded
- `NN-5001`：Registry Unavailable
- `NN-5002`：Ledger Inconsistency
- `NN-5003`：SHA Provider Error

---

## 8. 协议对象（JSON）

```json
{
  "protocol": "neutralnet-v23",
  "objects": {
    "Session": {
      "id": "string",
      "tier": "L0|L1|L2",
      "needs": {"residential": "bool", "sha": "bool"},
      "budget_nc": "number",
      "quota": "number",
      "state": "NEW|DISCOVERED|HANDSHAKE_PENDING|ESTABLISHED|RUNNING|SETTLING|CLOSED|FAILED"
    },
    "Endpoint": {
      "id": "string",
      "type": "relay|exit|sha_api",
      "region": "string",
      "model_family": "string",
      "pricing": {"seat_fee_nc": "number", "per_call_nc": "number", "per_token_nc": "number"},
      "sla": {"availability": "number", "p95_latency_ms": "number", "appeal_success_rate": "number"}
    },
    "LedgerEntry": {
      "id": "string",
      "session_id": "string",
      "amount_nc": "number",
      "type": "usage|refund|penalty|reward",
      "status": "pending|settled|disputed|reversed"
    },
    "Receipt": {
      "session_id": "string",
      "usage_nc": "number",
      "route_summary": "object",
      "signed": "bool"
    }
  }
}
```

---

## 9. 功能实现描述（模块级）

### 9.1 控制平面
- Registry：多副本高可用，支持健康状态订阅。  
- Route：实时评分与回退决策。  
- Policy：阈值、权重、惩罚策略配置中心。  

### 9.2 数据平面
- Relay：连接复用、限流、会话转发。  
- Exit：区域身份出口与会话隔离。  
- SHA：托管执行、适配调用、账号切换。  

### 9.3 经济平面
- Ledger：WAL + 快照 + 重放。  
- Settlement：日度净额结算。  
- Risk Pool：理赔状态机和资金流水。  

### 9.4 运维平面
- Telemetry：连接级指标采集。  
- Circuit Breaker：三级熔断执行器。  
- Audit：回执签名与查询。  

---

## 10. 开发规范（必须遵守）

### 10.1 代码规范
- 所有接口必须有契约测试。  
- 关键路径函数必须有单元测试。  
- 禁止魔法常量，配置项必须可管理。  
- 所有错误必须使用统一错误码。  

### 10.2 分支与提交规范
- 分支：`feature/<module>-<short-name>`  
- 提交格式：`feat|fix|refactor|test|docs: <scope> <summary>`  
- PR 必须包含：变更说明、测试结果、风险与回滚。  

### 10.3 安全规范
- 凭证禁止明文落盘。  
- 关键操作必须审计。  
- 最小权限原则。  
- 风险事件必须保留证据。  

### 10.4 文档规范
- 新增功能必须同步更新 FR 与 TC 映射。  
- 任何口径变更必须更新术语表与状态机。  

---

## 11. 回归验证标准说明书（重点）

## 11.1 测试层级
1. 单元测试：算法、状态机、计算逻辑。  
2. 集成测试：discover->handshake->invoke->settle 全链路。  
3. E2E 测试：跨模块真实调用流程。  
4. 压测：10k 并发基线。  
5. 混沌测试：节点故障、网络抖动、账本恢复。  
6. 回归测试：每次发布前执行全套 TC。  

## 11.2 回归用例矩阵（FR -> TC）

| FR | 回归用例ID | 验证重点 |
|---|---|---|
| FR-001 | TC-001~003 | 节点注册、心跳、发现 |
| FR-002 | TC-010~012 | 分级路由与回退 |
| FR-003 | TC-020~022 | 握手预算与挑战 |
| FR-004 | TC-030~032 | 状态机合法流转 |
| FR-005 | TC-040~042 | 账号池切换 |
| FR-006 | TC-050~051 | 适配层一致性 |
| FR-007 | TC-060~062 | 账本一致性与恢复 |
| FR-008 | TC-070~071 | 分账与理赔 |
| FR-009 | TC-080~082 | 熔断触发与回滚 |
| FR-010 | TC-090~091 | 申诉工单流程 |
| FR-011 | TC-100~101 | SLA 指标与惩罚 |
| FR-012 | TC-110~111 | 审计回执可校验 |
| FR-013 | TC-120~121 | 监控告警链路 |
| FR-014 | TC-130 | A2A Phase-1 协议兼容 |
| FR-015 | TC-140 | 管理后台策略审计 |

## 11.3 回归通过门槛
- 核心链路通过率 100%。  
- 对账一致性 100%。  
- P95 延迟符合阈值。  
- P0/P1 缺陷必须清零。  
- 无未评估高风险变更。  

## 11.4 发布前必跑命令（示例）
- `make test-unit`
- `make test-integration`
- `make test-e2e`
- `make test-regression`
- `make test-load`
- `make test-chaos`

---

## 12. 开发前计划（paln）与开发流程

### Phase 0：口径冻结（已完成）
- 冻结 L0/L1/L2 定义
- 冻结结算口径
- 冻结申诉 KPI 口径

### Phase 1：基础骨架（Week 1-2）
- 建仓与模块目录
- gRPC/Protobuf 首版契约
- Registry HA 方案评审

### Phase 2：核心链路（Week 3-5）
- 状态机
- 显式路由
- primary/fallback

### Phase 3：经济与账本（Week 6-9）
- Economic Handshake
- Ledger WAL/快照/重放
- Settlement + RiskPool

### Phase 4：SHA 与申诉（Week 10-13）
- 账号池与 failover
- 申诉工单系统
- SLA 指标与惩罚

### Phase 5：风控与证据链（Week 14-17）
- 熔断阈值配置化
- 规则哈希与签名配置
- 审计回执服务

### Phase 6：测试与发布（Week 18-24）
- 测试矩阵执行
- 观测与告警完善
- 灰度与回滚流程

---

## 13. Go/No-Go 条件（进入编码前必须满足）

必须全部满足：
- 架构口径冻结无冲突。  
- API 契约与状态机已评审通过。  
- Registry HA 与账本容灾方案已通过评审。  
- 回归矩阵与发布门槛已定义。  
- 负责人明确并完成任务分配。  

---

## 14. Agent 执行指令（可直接同步）

给执行 Agent 的固定输入：
1. 本文档 `NeutralNet_开发说明书_Agent交付版_V23.md`  
2. `终局裁决.md`  
3. `开发流程.md`  

Agent 执行规则：
- 按 Phase 顺序推进，不跳过门槛。  
- 每个 Task 提交：变更文件、测试结果、风险点、回滚方案。  
- 每次合并前必须完成对应 FR 的回归用例。  

**本文件即“功能需求解释 + 功能实现描述 + 开发规范 + 回归验证标准”一体化说明书。**

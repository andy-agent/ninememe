# NeutralNet 完整开发说明书 V20

**文档类型**：System Design + Implementation Specification  
**版本**：V20.0  
**日期**：2026-02-17  
**适用范围**：NeutralNet 跨主权访问与结算系统全栈研发  
**说明**：按你的要求，本说明书不以各国法律约束为设计前提，仅以工程可行性、商业闭环、可运营性为优先。

---

## 1. 目标与边界

### 1.1 系统目标
- 提供跨主权 AI 服务访问能力（CN/US 优先，后续可扩展）。
- 提供三层服务（L0/L1/L2）并支持显式路由。
- 提供托管账号能力（SHA）与封禁恢复机制。
- 提供经济握手、反滥用、风险池与双轨结算（NEUT + NC）。
- 提供企业级可观测性、SLA、审计与对账能力。

### 1.2 非目标
- 不做基础模型训练与推理框架研发。
- 不做通用钱包链基础设施替代。
- 不做法律裁决引擎。

---

## 2. 术语与对象

- **Relay**：高带宽入口/中继节点。
- **Exit**：住宅出口节点，提供网络身份。
- **SHA**：Host 托管账号服务节点，提供 API 能力与申诉维护。
- **L0/L1/L2**：Relay-only / Shared Exit / Dedicated Exit + SHA。
- **NEUT**：可交易治理与质押资产。
- **NC**：USD 计价不可转让消费信用点。
- **Risk Pool**：风险赔付池。
- **Economic Handshake**：连接前预算签名与成本前置机制。

---

## 3. 总体架构

## 3.1 架构分层

1. **Data Plane（数据平面）**
- Relay Mesh
- Exit Gateway
- SHA Runtime

2. **Control Plane（控制平面）**
- Route Orchestrator
- Endpoint Registry
- Policy Distribution
- Reputation Engine

3. **Economic Plane（经济平面）**
- NC Ledger（离链账本）
- Settlement Engine
- NEUT Staking Service
- Risk Pool Engine

4. **Ops Plane（运维平面）**
- Telemetry Pipeline
- Alerting + Circuit Breaker
- SLA Dashboard
- Audit Report Generator

## 3.2 核心设计原则
- 显式路由优先于流量猜测。
- 成本前置优先于被动扩容。
- 可验证执行优先于不可证伪宣传。
- 账本一致性优先于极致链上化。

---

## 4. 服务拆分与职责

## 4.1 API Gateway（入口层）
- 鉴权、限流、预算签名校验。
- L0/L1/L2 路由请求接入。
- 统一错误码和回退策略。

## 4.2 Route Orchestrator（路由编排）
- 综合 `latency`, `cost`, `reputation`, `sla`, `risk` 打分。
- 输出 primary + fallback endpoint。
- 支持实时熔断和灰度切换。

## 4.3 Endpoint Registry（节点注册中心）
- 管理 Relay/Exit/SHA 元数据。
- 保存可用区、模型族、SLA、价格、质押状态。
- 接入健康检测和版本兼容信息。

## 4.4 Economic Handshake Service
- 校验预付 NC 预算签名。
- 执行风险分层挑战（PoW/追加质押/提额拒绝）。
- 动态分配会话配额。

## 4.5 Iron Dome Engine
- 连接级遥测分析（不解密业务负载）。
- 三级熔断：Throttle / Reset&Freeze / Isolate。
- 输出滥用事件与赔付建议。

## 4.6 SHA Runtime
- 账号池管理（主账号 + 备账号）。
- API 适配（OpenAI-compatible + provider adapters）。
- 封禁检测、申诉任务、自动切换。

## 4.7 Settlement Engine
- NC 离链高频记账。
- 周期净额结算（Host、平台、风险池）。
- 账本对账、争议冻结、退款与回滚。

## 4.8 Reputation & SLA Engine
- 计算节点信誉分与等级。
- 触发惩罚（slash/downgrade）与奖励（priority/fee_discount）。
- 对外输出 SLA 证明与历史曲线。

---

## 5. 数据模型设计（PostgreSQL 主存）

## 5.1 核心表

### `hosts`
- `id` (uuid, pk)
- `region` (varchar)
- `status` (active/suspended/exited)
- `neut_stake` (numeric)
- `reputation_score` (numeric)
- `created_at`, `updated_at`

### `endpoints`
- `id` (uuid, pk)
- `host_id` (uuid, fk -> hosts)
- `type` (relay/exit/sha_api)
- `tier` (L0/L1/L2)
- `sovereignty` (CN/US/EU/OTHER)
- `model_family` (array)
- `pricing_json` (jsonb)
- `sla_json` (jsonb)
- `health_status` (healthy/degraded/down)

### `sessions`
- `id` (uuid, pk)
- `client_id` (uuid)
- `tier` (L0/L1/L2)
- `endpoint_id` (uuid)
- `budget_nc` (numeric)
- `quota_granted` (bigint)
- `status` (open/closed/blocked)
- `opened_at`, `closed_at`

### `ledger_entries`
- `id` (uuid, pk)
- `session_id` (uuid)
- `payer_id` (uuid)
- `payee_id` (uuid)
- `amount_nc` (numeric)
- `entry_type` (usage/refund/penalty/reward)
- `status` (pending/settled/disputed/reversed)
- `created_at`

### `sla_events`
- `id` (uuid, pk)
- `host_id` (uuid)
- `metric` (availability/latency/appeal_success/recovery_time)
- `value` (numeric)
- `threshold` (numeric)
- `result` (pass/fail)
- `penalty_action` (nullable)
- `event_time`

### `abuse_events`
- `id` (uuid, pk)
- `session_id` (uuid)
- `host_id` (uuid)
- `severity` (1/2/3)
- `signal_json` (jsonb)
- `action_taken` (throttle/reset/isolate)
- `created_at`

### `appeal_cases`
- `id` (uuid, pk)
- `host_id` (uuid)
- `provider` (gpt/claude/gemini/kimi/deepseek/doubao/other)
- `account_ref` (varchar)
- `opened_at`
- `resolved_at`
- `result` (success/failed/pending)
- `recovery_hours` (numeric)

### `risk_pool_ledger`
- `id` (uuid, pk)
- `entry_type` (funding/payout/reserve_adjust)
- `amount_nc` (numeric)
- `source_ref` (varchar)
- `created_at`

---

## 6. 对外 API 规范（v1）

## 6.1 会话发现与建连

### `POST /v1/sessions/discover`
**用途**：按任务需求返回候选 endpoint。

请求示例：
```json
{
  "needs_residential": true,
  "needs_sha": true,
  "sovereignty": "US",
  "model_family": "gpt",
  "latency_budget_ms": 800,
  "budget_nc": 120
}
```

响应示例：
```json
{
  "candidates": [
    {
      "endpoint_id": "ep_123",
      "tier": "L2",
      "score": 0.92,
      "pricing": {"seat_fee_nc": 50, "per_call_nc": 0.01},
      "sla": {"availability": 0.996, "p95_latency_ms": 620}
    }
  ],
  "fallback": ["ep_456", "ep_789"]
}
```

### `POST /v1/sessions/handshake`
**用途**：完成经济握手，获取会话 token。

请求示例：
```json
{
  "endpoint_id": "ep_123",
  "budget_signature": "sig_xxx",
  "prepay_nc": 20,
  "client_reputation": 0.7
}
```

响应示例：
```json
{
  "session_id": "sess_abc",
  "quota_granted": 20000,
  "challenges": [],
  "expires_in_sec": 1800
}
```

## 6.2 调用与结算

### `POST /v1/sessions/{id}/invoke`
**用途**：执行统一协议调用（OpenAI-compatible）。

### `POST /v1/settlement/close`
**用途**：关闭会话并触发净额结算。

### `GET /v1/ledger/{client_id}`
**用途**：查询 NC 消费与对账明细。

## 6.3 申诉与运维

### `POST /v1/appeals`
**用途**：创建封禁申诉任务。

### `PATCH /v1/appeals/{id}`
**用途**：更新申诉状态与证据。

### `GET /v1/hosts/{id}/sla`
**用途**：查询 Host 的 SLA 历史表现与处罚记录。

---

## 7. 协议对象（JSON 协议层）

```json
{
  "protocol": "neutralnet-v20",
  "entities": {
    "Session": {
      "id": "string",
      "tier": "L0|L1|L2",
      "needs": {"residential": "bool", "sha": "bool"},
      "budget_nc": "number",
      "quota": "number",
      "status": "open|closed|blocked"
    },
    "Endpoint": {
      "id": "string",
      "type": "relay|exit|sha_api",
      "sovereignty": "CN|US|EU|OTHER",
      "model_family": "string",
      "pricing": {"seat_fee_nc": "number", "per_call_nc": "number", "per_token_nc": "number"},
      "sla": {"availability": "number", "p95_latency_ms": "number", "appeal_success_rate": "number"},
      "reputation_score": "number"
    },
    "LedgerEntry": {
      "id": "string",
      "type": "usage|refund|reward|penalty",
      "amount_nc": "number",
      "status": "pending|settled|disputed|reversed"
    }
  }
}
```

---

## 8. 关键流程设计

## 8.1 会话生命周期
1. 客户端发起 `discover`。
2. Route Orchestrator 返回候选和回退链。
3. 客户端发起 `handshake`，提交预算签名。
4. Economic Handshake Service 分配 quota。
5. 客户端在会话内调用 SHA/Exit。
6. Session close，Settlement Engine 净额结算。
7. SLA/风险事件回写信誉系统。

## 8.2 封禁申诉流程
1. SHA Runtime 检测封禁事件。
2. 自动切换到备账号（若可用）。
3. 创建 `appeal_case` 并推送 Host。
4. Host 在 48h 窗口提交申诉证据。
5. 申诉成功：恢复主路由并加分。
6. 申诉失败：处罚 + 降级 + 风险池赔付判定。

## 8.3 风险熔断流程
1. Iron Dome 检测异常行为。
2. Level1 限速并告警。
3. Level2 重置会话并冻结预算/押金。
4. Level3 隔离 endpoint 并阻断后续调度。

---

## 9. 算法与策略

## 9.1 路由评分
`route_score = w1*availability + w2*latency_score + w3*cost_score + w4*reputation - w5*risk_penalty`

建议权重（可治理）：
- `w1=0.30`
- `w2=0.20`
- `w3=0.20`
- `w4=0.20`
- `w5=0.10`

## 9.2 配额函数
`quota = a*prepay_nc + b*sqrt(stake_neut) + c*reputation`

触发额外挑战条件：
- 新账户 + 高频突发
- 失败握手率超过阈值
- 风险分超过阈值

## 9.3 反作弊激励权重
`reward_weight = external_payer_count * retention_factor * quality_score * anti_collusion_factor`

- `anti_collusion_factor=0`：判定为同控制集。
- `quality_score` 由成功率、争议率、退款率、延迟共同计算。

---

## 10. 部署架构

## 10.1 环境划分
- `dev`：单区低成本环境，快速迭代。
- `staging`：全链路验证与压测。
- `prod`：多区容灾（US/CN 可拆分运营区）。

## 10.2 基础设施建议
- 容器编排：Kubernetes
- 服务网格：Istio 或 Linkerd
- 数据库：PostgreSQL（主）+ Redis（缓存）
- 消息队列：Kafka 或 NATS
- 时序监控：Prometheus + VictoriaMetrics
- 日志：OpenSearch / Loki
- 追踪：OpenTelemetry + Jaeger

## 10.3 高可用策略
- 控制平面双活。
- 账本服务主从 + 定时一致性校验。
- Registry、Route Orchestrator、Settlement 全部无状态化横向扩容。

---

## 11. 可观测性与 SRE

## 11.1 核心指标
- 会话成功率
- P95/P99 延迟
- 熔断触发率
- 申诉成功率与恢复时间
- 账本延迟与一致性
- Host churn rate

## 11.2 告警分级
- **P0**：全局会话失败率飙升、账本不一致。
- **P1**：单区域 SLA 下降、熔断异常。
- **P2**：局部 Host 性能退化。

## 11.3 审计输出
- 每日风控执行报告
- 每周账本对账报告
- 每月 Host SLA 排名与处罚报告

---

## 12. 测试与验收

## 12.1 测试分层
- 单元测试：路由算法、配额函数、账本规则。
- 集成测试：discover->handshake->invoke->settle 全链路。
- 压测：10k 并发会话、持续 1h。
- 混沌测试：节点失效、网络抖动、账本延迟注入。
- 回归测试：关键 API 与结算一致性。

## 12.2 验收门槛
| 类别 | 验收标准 |
|---|---|
| 成功率 | >99% |
| 延迟 | P95 < 200ms（同区） |
| 账本一致性 | 100% |
| 申诉恢复 | P50 < 48h |
| 误杀率 | <5% |
| 漏报率 | <1% |

---

## 13. 研发计划（建议）

### Milestone M1（第 1-6 周）
- Registry、Route、Handshake、Ledger 最小闭环。
- L0/L1 基础可用。

### Milestone M2（第 7-12 周）
- SHA Runtime、申诉流程、自动 failover。
- Iron Dome Level1/2 上线。

### Milestone M3（第 13-18 周）
- 风险池、SLA 引擎、惩罚与奖励机制。
- 企业级对账与报表。

### Milestone M4（第 19-24 周）
- A2A Phase-1 市场接口。
- 治理参数面板与灰度发布平台。

---

## 14. 运维手册关键动作（摘要）

- 新 Host 入网：质押 -> 健康探针 -> 试运营 -> 正式上线。
- 账号封禁：自动切换 -> 创建工单 -> 48h 申诉 -> 评分回写。
- 节点异常：降级路由 -> 熔断 -> 自动恢复或隔离。
- 账本争议：冻结条目 -> 复核 -> 退款/重结算。

---

## 15. 结论

本开发说明书将 NeutralNet 从“概念商业计划”推进到“可实施工程系统”，关键点是：
- 架构上把稀缺身份资源与可扩展传输资源解耦。
- 机制上把安全与风控转化为可调经济系统。
- 运营上把 Host 申诉能力标准化为 SLA 生产线。
- 结算上以 NC 离链净额实现高频低成本，并通过 NEUT 绑定治理与供给安全。

**按该说明书执行，可在 6 个月内形成可验证的跨主权访问与结算 MVP，12 个月内形成可规模化商业闭环。**

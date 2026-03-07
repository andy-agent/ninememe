# NeutralNet 完整开发说明书（GPT-Codex-V21）

**文档类型**：Engineering System Specification  
**版本**：V21.0（终局整合实现版）  
**日期**：2026-02-17  
**适用范围**：NeutralNet 全栈研发、测试、部署、运营交付  
**设计约束**：按要求不考虑各国法律，仅以工程可行性、性能、稳定性、可运营性为优先。  

---

## 0. 扩散性分析（开发视角定盘）

### 0.1 我赞同点（开发向）

| # | 我赞同点 | 赞同理由 |
|---|---|---|
| 1 | Relay–Exit–SHA 分层 | 资源类型清晰，便于扩容与故障隔离。 |
| 2 | L0/L1/L2 显式路由 | 减少推断逻辑复杂度，接口行为更稳定。 |
| 3 | 经济握手 + 配额函数 | 能在握手层抑制滥用，降低数据面压力。 |
| 4 | Iron Dome 三级熔断 | 风险处置梯度明确，易于自动化。 |
| 5 | NEUT+NC 双轨结算 | 将高频记账与治理质押解耦，便于工程落地。 |
| 6 | 账号池冗余与 failover | 可显著提升 L2 服务连续性。 |
| 7 | 离链账本 + 周期净额 | 微支付场景性能和成本可控。 |
| 8 | POC 指标门控迭代 | 研发推进可验证、可复盘。 |

### 0.2 我反对点（开发向）

| # | 我反对点 | 反对理由 |
|---|---|---|
| 1 | 端口隔离作为核心安全证明 | 不足以支撑系统级信任，需证据链补强。 |
| 2 | 模块无边界的大一统实现 | 会导致耦合过高、交付不可控。 |
| 3 | 逐笔链上实时结算 | 性能和成本均不可接受。 |
| 4 | 无状态监控的“拍脑袋调参” | 缺少观测就无法稳定运营。 |
| 5 | 不设降级与回退策略 | 高并发下会放大故障半径。 |
| 6 | 申诉链路纯人工处理 | 无法规模化，且 SLA 不可控。 |

### 0.3 我提升点（开发向）

| # | 我提升点 | 提升理由 |
|---|---|---|
| 1 | 增加 Verifiable Execution 服务 | 形成配置签名+规则哈希+探测报告闭环。 |
| 2 | 引入 Credential Vault 抽象层 | 凭证治理与调用执行解耦，降低泄露面。 |
| 3 | 增加 TEE 可选执行域 | 高价值场景下提供最小信任执行能力。 |
| 4 | 建立统一状态机 | 避免各模块状态漂移与竞态问题。 |
| 5 | 强化反作弊控制集引擎 | 让奖励计算可解释、可审计。 |
| 6 | 建立发布门控（SLO 驱动） | 防止未达标功能进入生产。 |

---

## 1. 目标与边界

### 1.1 系统目标
- 提供跨主权 AI 访问与执行服务（L0/L1/L2）。
- 提供标准化 SHA 能力（账号池、适配层、申诉、切换）。
- 提供经济握手、风控熔断、风险池赔付、NC 结算。
- 提供可观测性、审计回执、SLA 运营面板。

### 1.2 非目标
- 不做底层大模型训练。
- 不做通用链基础设施替代。
- 不做全功能法律流程系统。

---

## 2. 总体架构

## 2.1 四平面架构

1. **Data Plane**
- Relay Gateway
- Exit Gateway
- SHA Runtime

2. **Control Plane**
- Endpoint Registry
- Route Orchestrator
- Policy/Quota Engine
- Reputation & SLA Engine

3. **Economic Plane**
- NC Ledger（off-chain）
- Settlement Engine
- NEUT Stake Service
- Risk Pool Engine

4. **Ops Plane**
- Telemetry Pipeline
- Circuit Breaker Controller
- Audit/Receipt Service
- Observability Stack

## 2.2 核心原则
- 显式输入优先于推断。
- 成本前置优先于事后补救。
- 自动化回退优先于人工救火。
- 证据链优先于口头可信。

---

## 3. 服务拆分与职责

## 3.1 API Gateway
- 统一鉴权、限流、签名校验。
- 暴露 discover/handshake/invoke/settle 等 API。

## 3.2 Endpoint Registry
- 管理 Relay/Exit/SHA 元数据。
- 维护价格、SLA、可用区、信誉、质押状态。

## 3.3 Route Orchestrator
- 评分并选择 primary/fallback。
- 支持实时熔断和降级路由。

## 3.4 Economic Handshake Service
- 校验 `budget_signature` 与 `prepay_nc`。
- 风险分层挑战（PoW/追加质押/限流）。
- 配额分配并回写会话状态。

## 3.5 Iron Dome Service
- 最小必要遥测采集。
- 三级熔断执行与事件上报。
- 输出风险处置证据。

## 3.6 SHA Runtime
- 账号池管理（active + standby）。
- OpenAI-compatible 适配层。
- 封禁检测、申诉编排、自动切换。

## 3.7 Settlement Engine
- NC 离链事件聚合与日度净额。
- Host/平台/风险池分账。
- 对账、争议冻结、回滚处理。

## 3.8 Audit & Receipt Service
- 生成会话审计回执。
- 输出配置签名与规则哈希引用。

---

## 4. 核心流程与状态机

## 4.1 会话状态机

`NEW -> DISCOVERED -> HANDSHAKE_PENDING -> ESTABLISHED -> RUNNING -> SETTLING -> CLOSED`

失败路径：任意状态可进入 `FAILED`；`FAILED` 可触发 `RETRYING` 或 `TERMINATED`。

## 4.2 标准调用流程
1. 客户端 `discover` 查询候选 endpoint。
2. 客户端 `handshake` 提交预算签名。
3. 系统返回 quota 与 session token。
4. 客户端通过 `invoke` 发起调用。
5. Iron Dome 运行时监控并可能熔断。
6. `settle` 结算并生成回执。

## 4.3 封禁恢复流程
1. SHA 检测账号异常。
2. 立即切换至 standby 账号。
3. 创建申诉工单并触发计时。
4. 在 SLA 窗口内完成恢复或替换。
5. 根据结果执行奖惩与信誉回写。

---

## 5. 数据模型（PostgreSQL + Redis）

## 5.1 主表设计

### `hosts`
- `id`, `region`, `status`, `stake_neut`, `reputation_score`, `created_at`

### `endpoints`
- `id`, `host_id`, `type`, `tier`, `model_family`, `pricing_json`, `sla_json`, `health`

### `sessions`
- `id`, `client_id`, `tier`, `endpoint_id`, `budget_nc`, `quota`, `state`, `opened_at`, `closed_at`

### `ledger_entries`
- `id`, `session_id`, `payer_id`, `payee_id`, `amount_nc`, `entry_type`, `status`, `created_at`

### `abuse_events`
- `id`, `session_id`, `severity`, `signals_json`, `action_taken`, `created_at`

### `appeal_cases`
- `id`, `host_id`, `provider`, `account_ref`, `opened_at`, `resolved_at`, `result`, `recovery_hours`

### `risk_pool_ledger`
- `id`, `entry_type`, `amount_nc`, `source_ref`, `created_at`

### `audit_receipts`
- `id`, `session_id`, `receipt_json`, `signature`, `created_at`

---

## 6. API 规范（v21）

## 6.1 Discovery & Handshake

### `POST /v1/sessions/discover`
请求示例：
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

### `POST /v1/sessions/handshake`
请求示例：
```json
{
  "endpoint_id": "ep_xxx",
  "budget_signature": "sig_xxx",
  "prepay_nc": 20,
  "client_reputation": 0.75
}
```

响应示例：
```json
{
  "session_id": "sess_xxx",
  "quota_granted": 20000,
  "expires_in_sec": 1800,
  "challenges": []
}
```

## 6.2 Invoke & Settle
- `POST /v1/sessions/{id}/invoke`
- `POST /v1/sessions/{id}/close`
- `POST /v1/settlements/netting`
- `GET /v1/ledger/{client_id}`

## 6.3 Appeal & SLA
- `POST /v1/appeals`
- `PATCH /v1/appeals/{id}`
- `GET /v1/hosts/{id}/sla`
- `GET /v1/audit/receipts/{session_id}`

---

## 7. 协议层 JSON（Agent 视角）

```json
{
  "protocol": "neutralnet-v21",
  "objects": {
    "Session": {
      "id": "string",
      "tier": "L0|L1|L2",
      "needs": {"residential": "bool", "sha": "bool"},
      "budget_nc": "number",
      "quota": "number",
      "state": "NEW|HANDSHAKE|RUNNING|SETTLING|CLOSED|FAILED"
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
    }
  }
}
```

---

## 8. 算法与策略

## 8.1 路由评分
`score = w1*availability + w2*latency + w3*cost + w4*reputation - w5*risk`

建议默认权重：
- `w1=0.30`
- `w2=0.20`
- `w3=0.20`
- `w4=0.20`
- `w5=0.10`

## 8.2 配额函数
`quota = a*prepay_nc + b*sqrt(stake_neut) + c*reputation`

触发挑战条件：
- 新账号高频突发
- 握手失败率异常
- 风险得分超阈值

## 8.3 反作弊权重
`reward_weight = external_payers * retention * quality * anti_collusion_factor`

- 同控制集判定：`anti_collusion_factor = 0`
- 企业内部白名单允许调用，但不触发挖矿奖励

---

## 9. 部署与基础设施

## 9.1 环境分层
- `dev`：开发验证
- `staging`：全链路压测与灰度验证
- `prod`：多区高可用部署

## 9.2 技术栈建议
- 后端：Go + Python（按模块拆分）
- 网关：Envoy/Nginx
- 数据库：PostgreSQL + Redis
- 事件流：Kafka/NATS
- 容器编排：Kubernetes
- 观测：OpenTelemetry + Prometheus + Grafana + Loki

## 9.3 高可用策略
- 控制平面双活
- 数据平面横向扩展
- 会话级快速回退
- 自动化故障转移

---

## 10. 可观测性与 SRE

## 10.1 核心指标
- 成功率、P95/P99 延迟
- 账本一致性
- 熔断触发率
- 申诉成功率与恢复时长
- Host churn 与供给健康度

## 10.2 告警级别
- **P0**：全局失败率异常、账本不一致
- **P1**：单区 SLA 异常
- **P2**：节点局部退化

## 10.3 审计产物
- 日报：风控执行与异常处置
- 周报：对账一致性与争议处理
- 月报：Host SLA 排名与奖惩

---

## 11. 测试与验收

## 11.1 测试层级
- 单元测试：路由/配额/账本规则
- 集成测试：discover->handshake->invoke->settle
- 压测：10k 并发会话
- 混沌测试：节点故障/网络抖动/账本延迟
- 回归测试：关键协议兼容性

## 11.2 验收标准
| 指标 | 标准 |
|---|---|
| 调用成功率 | >99% |
| P95 延迟 | <200ms（同区） |
| 账本一致性 | 100% |
| 申诉恢复 P50 | <48h |
| 误杀率 | <5% |
| 漏报率 | <1% |

---

## 12. 研发路线图（24周）

### M1（1-6周）
- Registry + Route + Handshake + Ledger MVP
- L0/L1 基本可用

### M2（7-12周）
- SHA Runtime + 申诉工单 + 自动 failover
- Iron Dome Level1/2 上线

### M3（13-18周）
- 风险池 + SLA 奖惩 + 审计回执
- 企业对账能力

### M4（19-24周）
- A2A Phase 1 能力市场
- 策略面板与灰度发布

---

## 13. 运维手册关键动作
- 新 Host 上线：认证 -> 质押 -> 试运营 -> 正式准入
- 账号封禁：自动切换 -> 申诉工单 -> 奖惩回写
- 节点异常：熔断 -> 路由降级 -> 恢复/隔离
- 对账争议：冻结 -> 复核 -> 回滚/重结算

---

## 14. 结论

V21 开发说明书实现了从“概念方案”到“工程交付规范”的收敛：
- 结构上：四平面分层清晰，模块职责可落地。
- 机制上：安全、结算、SLA、风控形成闭环。
- 运营上：供给侧（Host）与需求侧（客户端）均可量化治理。

**按本说明书实施，6个月可形成可验证 MVP，12个月可形成可规模化生产系统。**

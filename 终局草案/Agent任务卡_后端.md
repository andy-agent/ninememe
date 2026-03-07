# Agent任务卡（后端）

**角色**：Backend Agent  
**输入主文档**：`/Users/cnyirui/coin-vpn/终局草案/NeutralNet_开发说明书_Agent交付版_V23.md`  
**工作目标**：完成核心业务链路实现（接入、路由、会话、SHA、经济、风控、审计）。

---

## 1. 负责范围

### 必做 FR
- FR-001 节点注册与发现
- FR-002 显式分级路由
- FR-003 经济握手
- FR-004 会话状态机
- FR-005 SHA 账号池与自动切换
- FR-006 调用适配层
- FR-007 NC 离链账本
- FR-008 分账与风险池
- FR-009 Iron Dome 三级熔断
- FR-010 申诉工单系统
- FR-011 SLA 计算与惩罚
- FR-012 可验证执行与审计回执

### 协作 FR
- FR-013 运维看板与告警（与 SRE 协作）
- FR-015 管理后台能力（与平台/前端协作）

---

## 2. 不可变约束
- L0/L1/L2 定义不可更改。
- 不允许以逐笔链上作为主结算路径。
- 所有会话必须经过 Economic Handshake。
- 所有会话必须遵守统一状态机。
- 端口隔离不能作为核心安全证明，必须输出审计证据链。

---

## 3. 开发顺序（必须按序）

### 阶段 A（Week 1-2）骨架与契约
1. 建立服务骨架：gateway/registry/router/handshake/ledger/sha/appeal/audit。  
2. 定义 gRPC/Protobuf 内部契约。  
3. 定义错误码体系（NN-400x / NN-500x）。

### 阶段 B（Week 3-5）会话与路由
1. 实现状态机与状态校验。  
2. 实现显式分级路由与 fallback。  
3. 实现 Endpoint Query + Score 选择。

### 阶段 C（Week 6-9）经济与账本
1. 实现预算签名校验与预付校验。  
2. 实现 quota 计算与挑战策略。  
3. 实现 ledger_entries 写入、WAL、快照、重放。  
4. 实现日度净额与分账。

### 阶段 D（Week 10-13）SHA 与申诉
1. 实现账号池 active/standby。  
2. 实现 provider adapter 统一层。  
3. 实现异常检测与自动 failover。  
4. 实现申诉工单与 SLA 处罚。

### 阶段 E（Week 14-17）风控与审计
1. 实现 Iron Dome 三级熔断（配置化阈值）。  
2. 实现规则哈希 + 配置签名 + 抽样探测。  
3. 实现审计回执签名输出。

### 阶段 F（Week 18-24）稳定化
1. 性能优化与资源占用优化。  
2. 缺陷修复与回归通过。  
3. 交付上线候选版本。

---

## 4. 关键接口清单（后端必须交付）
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

---

## 5. 数据层交付清单
- 表模型：hosts/endpoints/sessions/ledger_entries/abuse_events/appeal_cases/risk_pool_ledger/audit_receipts。  
- 数据保护：WAL + 快照 + 重放恢复机制。  
- 一致性：账本与分账对账脚本。

---

## 6. 测试与回归映射（后端）
- FR-001 -> TC-001~003
- FR-002 -> TC-010~012
- FR-003 -> TC-020~022
- FR-004 -> TC-030~032
- FR-005 -> TC-040~042
- FR-006 -> TC-050~051
- FR-007 -> TC-060~062
- FR-008 -> TC-070~071
- FR-009 -> TC-080~082
- FR-010 -> TC-090~091
- FR-011 -> TC-100~101
- FR-012 -> TC-110~111

---

## 7. 每阶段交付格式（强制）
每次提交必须包含：
1. 变更文件列表  
2. 接口变更说明  
3. 数据结构变更说明  
4. 测试结果（通过/失败）  
5. 已知风险与回滚方案

---

## 8. 完成标准（DoD）
- 功能满足对应 FR 描述。
- 对应 TC 回归通过。
- 无 P0/P1 缺陷遗留。
- 与 SRE/QA 联调通过。
- 文档与代码一致。

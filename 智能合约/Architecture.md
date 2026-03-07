# Architecture

## 1) 框架思想（为什么这样设计）

### 方案
- 主治理放在 EVM（Diamond 标准，治理/升级/紧急控制统一）。
- 结算凭证放在 Solana（高吞吐队列 + 证明校验 + 最终结算状态）。

### 为什么这么做
- EVM 生态适合治理、审计与升级流程（多签、Timelock、链上治理工具成熟）。
- Solana 更适合高频消息排队和低延迟结算凭证写入。
- 双层模型把“治理安全性”与“结算吞吐”分离，降低单链瓶颈。

### 优点
- 治理升级与业务结算解耦，便于独立扩容。
- Diamond 分面可热升级，保持数据持久。
- 结算层可引入 ZK + 乐观窗口双轨验证。

### 缺点
- 跨链一致性复杂度上升，验证与回放流程更重。
- 运维面更复杂（双链监控、双链故障恢复）。
- 证明系统（BLS/Groth16）对实现和审计要求高。

## 2) 合约设计原理、方向与升级方向

### 当前设计原理
- EVM：
  - `DiamondCutFacet`：升级入口。
  - `GovernanceFacet`：阈值、挑战参数、角色、对端链参数。
  - `BridgeCoreFacet`：固定 253 字节消息解码、防重放、防重入、Gas 上限回调。
  - `EmergencyFacet`：暂停/恢复/Safe Mode。
  - 存储统一走 `LibAppStorage`，逻辑分面无状态变量。
- Solana：
  - `initialize_bridge` 初始化 PDA：`BridgeConfig/MessageQueue/Stakes`。
  - `process_message` 做消息格式、最终性、阈值校验后入队。
  - `execute_settlement` 走 ZK 或乐观窗口。
  - `emergency_pause` 3/5 guardian 停机保护。

### 升级方向
1. 把 EVM 侧 BLS 校验从阈值位图 stub 升级到真实 BLS12-381 聚合签名验证器。
2. 增加 `validator_set_epoch` 与签名集合轮换流程（治理提案+延迟生效）。
3. Solana 侧将 `verify_groth16_proof_stub` 替换为真实 groth16 verifier CPI/precompile。
4. 增加挑战合约与罚没金库，实现可审计的 slash/bounty 分配。
5. 引入链上存储布局哈希校验（升级前后强制提交）。

## 3) 调用与数据流

```mermaid
flowchart LR
    U[Relayer/Watcher] --> E1["EVM BridgeCoreFacet.processMessage"]
    E1 --> E2["AppStorage nonce mark + security checks"]
    E2 --> E3["EVM recipient call (gas <= 100k)"]
    E1 --> S1["Solana process_message"]
    S1 --> S2["MessageQueue enqueue"]
    S2 --> S3["execute_settlement (ZK or optimistic)"]
    G[GovernanceFacet] --> E1
    EM[EmergencyFacet] --> E1
```

## 4) 固定消息布局
- 字节总长：253
- 字段：nonce/source_chain/dest_chain/sender/recipient/amount/payload_hash/timestamp/signature/bitmap
- EVM 与 Solana 统一采用该布局，并使用大端读取。

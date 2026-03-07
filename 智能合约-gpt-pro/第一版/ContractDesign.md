# ContractDesign — 合约设计原理、方向、可升级方向

> 本文把“需求里给出的参数/格式”视为 **V1 硬协议**，并在不破坏 V1 的前提下补齐缺失点与可升级方向。

---

## 1. 模块划分（严格遵循 Diamond Facets）

### 1.1 DiamondCutFacet（升级管理）

- 提供 `diamondCut`（Add/Replace/Remove selectors）
- **权限**：`ADMIN`（推荐由多签/Timelock 持有）
- **额外建议**：加入“两阶段升级”（schedule → execute），降低密钥泄露风险

### 1.2 BridgeCoreFacet（跨链消息处理）

核心职责（V1）：

1. **接收 Solana 结算 root 的提案**（relayer 提交）
2. 按 **Optimistic challenge window（14400s）** 管理 `Pending → Finalized/Rejected`
3. 为每个 Finalized root 提供 **Merkle claim**（用户或系统在 EVM 侧领取/落地）

> 注：Solana 作为“回执层”，EVM 侧需要一个“可信入口”来接纳 Solana 回执。  
> V1 入口支持：  
> - **Optimistic 模式**：BLS(3/5) + 4h 挑战窗口  
> - **ZK 模式**：Groth16 证明（被挑战时强制提交，或主动提交以加速 finality）

### 1.3 GovernanceFacet（治理逻辑）

- Relayer set（5 个节点）管理：地址 + BLS pubkey
- 参数管理（可治理）：
  - `challengeWindow = 14400`
  - `forcedInclusionDelay = 600`
  - `minimumStake = 50 ETH`
  - `threshold = 3/5`
- stake 管理：质押、解押、slash
- verifier 管理：
  - `blsVerifier`（可替换）
  - `groth16Verifier`（可替换）

### 1.4 EmergencyFacet（紧急暂停/恢复）

- `pause()` / `unpause()`
- **权限**：`GUARDIAN`（建议为 3/5 多签或更高）
- 暂停语义：
  - **禁止**：新提案、新 claim、新出入金
  - **允许**：只读查询、challenge/resolve（防止“暂停即免罚”）

---

## 2. 核心协议数据结构

### 2.1 跨链消息格式（精确字节布局，253 bytes）

```
Bytes 0-7:    nonce (uint64, big-endian)
Bytes 8-11:   source_chain (uint32)
Bytes 12-15:  dest_chain (uint32)
Bytes 16-47:  sender (32 bytes, EVM 左补零)
Bytes 48-79:  recipient (32 bytes)
Bytes 80-111: amount (uint256)
Bytes 112-143: payload_hash (keccak256)
Bytes 144-151: timestamp (uint64)
Bytes 152-247: signature (BLS12-381 G2, 96 bytes)
Bytes 248-252: bitmap (5 bytes, 5 个节点)
```

**V1 补齐约定（必须落地，否则容易被实现细节击穿）**

- **bitmap 位序**：按 relayer index 0..4，从 bitmap[0] 的最低位开始（LSB first）  
  - `bit(i) = (bitmap[i/8] >> (i%8)) & 1`
- **签名域分离**（domain separation）：  
  - `msgHash = keccak256( "NN_MSG_V1" || bytes[0..152) )`  
  其中 `bytes[0..152)` 不含 signature 与 bitmap（避免循环依赖）。
- **时间漂移**（Solana clock 与 EVM block.timestamp 漂移）：  
  - 接收方允许 `timestamp <= now + MAX_DRIFT`（建议 120s）  
  - 过旧消息可拒绝或进入“需人工/治理放行”路径（防止重放与缓存投毒）

> 为什么要域分离：避免同一签名被拿去别的协议/合约复用导致重放攻击。

### 2.2 Merkle 树规范（高度 10）

- 高度：10（1024 叶子）
- 哈希：Keccak256（EVM 与 Solana 统一）
- 叶子：`leaf = keccak256(abi.encodePacked(nonce, sender32, recipient32, amount))`
- 空叶子：`EMPTY = keccak256("0")`

**V1 补齐约定**

- `sender32`：EVM 地址 20 bytes 左补零到 32 bytes  
  `sender32 = bytes32(uint256(uint160(sender)))`
- 对于 EVM claim（recipient 是 `address`），在 leaf 中用同样规则转为 `recipient32`  
  `recipient32 = bytes32(uint256(uint160(recipient)))`

### 2.3 乐观验证参数（精确数值）

- Challenge Window：`14400` 秒（4 小时）
- Challenge Bond：`max(10 ETH, batch_value * 0.1)`
- Minimum Stake：`50 ETH`（中继节点）
- Signature Threshold：`3/5`
- Forced Inclusion Delay：`600` 秒（10 分钟）

---

## 3. EVM（主治理）↔ Solana（凭证层）协议流

> 这里明确一个 **可落地且满足参数的 V1 流程**：  
> - Solana 出具批次回执（Merkle root / state_root）  
> - EVM 接纳回执（optimistic → 可挑战 → 被挑战触发 ZK）  
> - EVM 上允许 Merkle claim（落地为资金释放或凭证铸造）

### 3.1 Solana 侧：产出“结算凭证”

Solana program 负责：

1. `process_message`：接收 EVM 发来的消息（需 BLS 3/5 验签），写入 `MessageAccount` 与 `MessageQueue`
2. `execute_settlement`：执行结算（需 ZK 证明或乐观窗口）后，将结算结果累积到本 program 的状态（例如：批次号、Merkle accumulator 或 receipt list）
3. 对外暴露：某个批次 `batch_id → merkle_root/state_root` 的可查询接口（链上状态即可）

> V1 里 Solana 不直接向 EVM 主动发消息；由 Relayer 读取 Solana 状态并向 EVM 提交。

### 3.2 EVM 侧：接纳 Solana 批次 root（Optimistic + ZK fallback）

#### 3.2.1 propose

Relayer（必须满足 stake≥50 ETH 且角色为 RELAYER）调用：

- `proposeSolanaRoot(batchId, solanaBlockHash, stateRoot, validatorSetHash, batchValue, blsSig, bitmap)`  
- 同时 `msg.value == bondRequired(batchValue)` 锁定保证金

合约做：

- BLS(3/5) 验证：至少 3 个 relayer 对该提案签名
- 写入 `Proposal{challengeEnd=now+14400, bond, proposer}`

#### 3.2.2 challenge

任何人可在 4h 内 challenge：

- `challengeProposal(batchId)` 并支付同额 `challengeBond`

合约做：

- 标记 `challenged=true`，记录 challenger 与 challengerBond

#### 3.2.3 证明/解决

- 若被 challenge：proposer 必须在窗口内提交 `proveWithGroth16(batchId, proof, publicInputs)`  
  - proof 验证通过 → proposal Finalized；challengerBond 被罚没（进入 treasury 或归 proposer）
- 若挑战窗口结束仍未提交有效 proof → `resolveChallenge(batchId)`：proposal Rejected；proposerBond 被罚没（赔付 challenger），并可额外 slash proposer stake

> 该机制的意义：**大多数情况下无需 ZK**，只有发生争议时才付出 ZK 成本；同时 challenger 也要付出成本，防止骚扰。

### 3.3 EVM 侧：Merkle claim（资金释放/凭证落地）

当某个 batch root Finalized 后，用户/系统可调用：

- `claim(batchId, nonce, sender32, recipient, amount, merkleProof[10], leafIndex)`

合约做：

1. 验证 batch 已 Finalized
2. 验证 `nonce` 未被执行（立即标记，防跨链重入）
3. 验证 Merkle proof
4. 从 **独立 BridgeVault** 以 `call{gas:100k}` 向 `recipient` 支付 `amount`（或铸造凭证）

> 为什么需要 vault：满足“用户资金与协议资金分离”的红线。

---

## 4. 可升级方向（不破坏存储，只追加）

### 4.1 升级方向 A：从“单 root”到“多 root 类型”

- 当前 root 表示“结算叶子集”的 Merkle root
- 未来可以扩展：
  - `state_root`（program state commitment）
  - `receipt_root`（回执集合）
  - `fraud_root`（挑战/惩罚记录）

做法：在 proposal struct 里追加 `rootType`（uint8），并把域分离 hash 加入 `rootType`

### 4.2 升级方向 B：payload 安全性增强

当前 Merkle leaf 不含 `payload_hash`。  
若未来需要“执行 payload（跨链调用）”，必须升级 leaf 计算为：

`leafV2 = keccak256(abi.encodePacked(nonce, sender32, recipient32, amount, payload_hash))`

并在合约中以 `leafVersion` 区分（存储只追加）。

### 4.3 升级方向 C：ZK always-on（取代 optimistic）

当 prover 成本下降时，可把流程切换为：

- 默认必须提交 Groth16 proof
- optimistic 仅作为 fallback（例如 prover 离线）

### 4.4 升级方向 D：Relayer Set 扩容

从固定 5 个 relayer 扩到 N（例如 13/21），bitmap 扩大为 `ceil(N/8)` bytes。  
V1 仍保留 5 bytes bitmap；升级版通过 `messageVersion` 或 `peer config` 区分。

---

## 5. 与 NeutralNet 业务层的对齐（最小耦合、强可验证）

NeutralNet 的开发说明书里明确了两类“链上对齐点”：

1. **离链账本（NC）**：高频会话与计费必须持久化（snapshot + WAL），并支持按会话/时间窗口查询净额结算。  
2. **可验证审计回执**：需要把审计回执的 `digest + signature` 作为链上可校验凭证，并对外提供 `/v1/blockchain/records` 与 `/v1/blockchain/receipts` 等查询入口（供第三方审计/对账）。

因此本跨链协议建议把 `payload_hash` 明确定义为：

- `payload_hash = keccak256(audit_receipt_digest)`（或 `keccak256(settlement_report_digest)`）
- signature（BLS）只对“message header”签名，用于跨链传输与门限同意；  
  **业务审计签名**（例如审计方签名）不与 BLS 混用，避免语义重叠。

### 5.1 链上/链下字段映射（建议）

| NeutralNet 字段/对象 | 链上锚点 | 说明 |
|---|---|---|
| 会话净额结算（netting） | `payload_hash` | 链上只存摘要，明文留链下 |
| 审计回执 digest | `payload_hash` / receipt account | 以 hash 做 join key |
| 结算批次（batchId） | `batchId`（proposal/receipt） | 与离链 batch_id 对齐 |
| 结算凭证（receipt） | Solana program state / state_root | Solana 低成本存回执 |
| 可追溯事件 | EVM events（Graph） | 7 年追溯靠事件与索引 |

> 这样做可以让你们的后端接口（records/receipts）天然把链上事件作为“不可篡改证据”，而不是把链当作高频业务数据库。

### 5.2 代币与资金层的落位（建议）

- **NEUT**：治理、节点激励与（可选）质押资产（经济系统层面）。  
- **USDC**：对用户/节点结算的稳定价值承载（商业规划层面）。  
- **NC**：产品侧稳定点数/额度（离链账本单位），最终通过 USDC 或其他稳定资产进行净额结算。

链上合约层面建议分离：
- `stake/bond` 使用 ETH 或 NEUT（取决于治理选择，但需保持“最强安全锚”与流动性）；
- `BridgeVault` 可扩展为 ERC20 Vault（USDC），满足稳定结算资产的 on-chain payout 需求；
- Solana 侧可存储 SPL-USDC 的结算回执，但 V1 先做“凭证层”即可。

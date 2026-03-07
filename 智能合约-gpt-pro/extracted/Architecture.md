# Architecture — 架构图（存储流程、调用流程）

## 1. 组件总览（逻辑视图）

```
                         ┌─────────────────────────────────────────────┐
                         │                 Off-chain                   │
                         │  Relayer(5) + Challenger + Prover + Monitor │
                         │                                             │
                         │  - 收集 Solana 状态/回执                     │
                         │  - BLS(3/5) 签名                             │
                         │  - 提交 EVM Proposal                         │
                         │  - 发生挑战时触发 Groth16 证明               │
                         └───────────────┬─────────────────────────────┘
                                         │
                                         │ propose/challenge/prove
                                         ▼
┌──────────────────────────────────────────────────────────────────────────────────────┐
│                                      EVM Chain                                       │
│                                                                                      │
│  ┌───────────────────────────────┐       ┌──────────────────────────────────────┐   │
│  │     Diamond (EIP-2535)         │       │              BridgeVault              │   │
│  │                               │       │  - 用户资金独立账户                    │   │
│  │  Facets:                      │       │  - onlyDiamond payout (gas<=100k)     │   │
│  │   - DiamondCutFacet           │       └──────────────────────────────────────┘   │
│  │   - BridgeCoreFacet           │                     ▲                             │
│  │   - GovernanceFacet           │                     │ payout                      │
│  │   - EmergencyFacet            │                     │                             │
│  │                               │                     │                             │
│  │  Verifiers:                   │                     │                             │
│  │   - BLSVerifier (pluggable)   │                     │                             │
│  │   - Groth16Verifier (pluggable)                     │                             │
│  └───────────────────────────────┘                     │                             │
└────────────────────────────────────────────────────────┼─────────────────────────────┘
                                                         │ claim
                                                         ▼
                         ┌─────────────────────────────────────────────────────────────┐
                         │                         Users/Apps                           │
                         │  - 查询 batch 状态                                             │
                         │  - 提交 Merkle claim                                           │
                         └─────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────────────────────────┐
│                                      Solana Chain                                    │
│                                                                                      │
│  ┌─────────────────────────────┐                                                     │
│  │   Anchor Program (1.16)     │                                                     │
│  │   - initialize_bridge       │                                                     │
│  │   - process_message         │  (验证 EVM 侧 BLS 签名与 bitmap)                     │
│  │   - execute_settlement      │  (ZK 或 乐观窗口)                                     │
│  │   - emergency_pause         │  (仅多签)                                             │
│  │                             │                                                     │
│  │  PDAs:                      │                                                     │
│  │   - BridgeConfig            │                                                     │
│  │   - MessageQueue            │                                                     │
│  │   - Stakes                  │                                                     │
│  └─────────────────────────────┘                                                     │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. 存储与账户结构（数据视图）

### 2.1 EVM：钻石存储（AppStorage）

> 规则：所有 Facet 不声明状态变量，只通过 `LibAppStorage` 访问同一个固定 storage slot。

**AppStorage（核心字段）**

- AccessControl（映射）：
  - `roles[role][account] -> bool`
  - `roleAdmin[role] -> role`
- Relayer set（固定 5）：
  - `relayerAddrs[5]`
  - `relayerBlsPubkeys[5]`
  - `threshold = 3`
  - `minimumStake = 50 ether`
  - `stakeOf[address]`
  - `relayerSetId`
- Proposal（Solana root 提案）：
  - `proposals[batchId] -> Proposal{stateRoot, blockHash, validatorSetHash, batchValue, ...}`
- Nonce 已执行：
  - `nonceUsed[sourceChain][nonce] -> bool`
- Pause / Reentrancy：
  - `paused`
  - `reentrancyStatus`
- 外部 verifier 地址：
  - `blsVerifier`
  - `groth16Verifier`
- peer 链映射（可选）：
  - `peerChainId -> peerId`

### 2.2 EVM：BridgeVault（用户资金隔离）

- 合约余额只用于用户 claim payout
- 仅允许 diamond 调用 `payout(recipient, amount, gasLimit)`
- **永不**接受 diamondCut 直接修改 vault owner（vault 中 diamond 地址不可变 / 或受 timelock）

---

### 2.3 Solana：PDA Accounts（严格空间）

- `BridgeConfig`：EVM 合约地址、relayer pubkeys、阈值、挑战窗口、暂停标志、guardian set 等
- `MessageQueue`：固定容量 ring buffer（例如 1024 个 nonce）
- `MessageAccount`：每个 nonce 一个 PDA（防重放），存 message header 与状态
- `Stakes`：可选（Solana 侧质押/配额记录；V1 可以只做占位）

---

## 3. 调用流程（Sequence）

### 3.1 EVM：Solana root 提案（Optimistic）

1. Relayer 聚合签名（BLS 3/5）
2. `BridgeCoreFacet.proposeSolanaRoot(...)`（锁 proposerBond）
3. 合约记录 `challengeEnd = now + 14400` 并 emit `SolanaRootProposed`

**可能分支：**

- 无 challenge：到期后任何人调用 `finalizeSolanaRoot(batchId)`
- 有 challenge：proposer 必须提交 `proveSolanaRootWithGroth16(batchId, proof)`，否则被 `resolveChallenge`

---

### 3.2 EVM：Merkle Claim

1. 用户拿到 leaf 与 Merkle proof（来自 Solana 侧回执/索引）
2. 调用 `claim(...)`
3. 合约验证 root 已 finalize、proof 正确、nonce 未用
4. 调用 `BridgeVault.payout{gas<=100k}(recipient, amount)`
5. emit `Claimed`

---

### 3.3 Solana：process_message → execute_settlement

1. Relayer 发送 `process_message(messageBytes)`  
   - Program 验证：
     - len == 253
     - dest_chain == SolanaChainId
     - BLS 3/5 验签
     - nonce 未处理（PDA 不存在/或 status 未终态）
2. 写入 `MessageAccount`，push nonce 到 `MessageQueue`
3. `execute_settlement(nonce, optional_proof)`  
   - 若提供 ZK proof → 立即执行
   - 否则需 `Clock.unix_timestamp >= message.timestamp + challengeWindow`

---

## 4. 事件与可观测性（Graph/审计）

- EVM 必须 emit：
  - propose/challenge/prove/finalize/reject/claim/pause/unpause/relayerSetUpdated
- Solana emit：
  - message processed
  - settlement executed
  - pause/unpause

> 这些事件是 “7 年可追溯” 的最小证据链；缺一会导致审计链断裂。

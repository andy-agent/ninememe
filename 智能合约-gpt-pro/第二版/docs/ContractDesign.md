# ContractDesign

> 本文档聚焦 EVM 侧合约设计原则、模块拆分与可升级方向。

## 1. 设计目标

1. **安全**：
   - 3/5 relayer 作恶无法盗取资金
   - 任何单笔 claim 只能成功一次
   - 任意外部回调（recipient 合约）无法重入重复提款

2. **可用性（Liveness）**：
   - 正常情况下：批次在 challenge window 后 finalize，用户可 claim
   - 异常情况下：Guardian 可 pause 防止进一步损失

3. **可升级性**：
   - 使用 EIP-2535 Diamond
   - 业务存储集中在 AppStorage（append-only）

4. **可追溯性（7 年）**：
   - 关键状态变更均 emit 事件，便于 The Graph 重建

## 2. 模块拆分（Facets）

### 2.1 DiamondCutFacet（升级管理）

- 提供 `diamondCut`，用于增删改 selectors。
- 权限：
  - bootstrap：diamond owner
  - 运行期：建议仅 ADMIN_ROLE（通过 timelock/multisig）

### 2.2 GovernanceFacet（治理与配置）

职责：
- AccessControl（ADMIN/RELAYER/GUARDIAN）
- relayer 集合与 BLS pubkeys 配置
- 安全参数：threshold、challengeWindow、minimumStake 等
- Vault、Verifier 地址配置

设计要点：
- `initCrossGov()` 只允许一次调用
- relayer stake 记账在 AppStorage，资金进入 TreasuryVault

### 2.3 EmergencyFacet（紧急响应）

- `emergencyPause / emergencyUnpause`
- 由 GUARDIAN_ROLE 执行

### 2.4 BridgeCoreFacet（跨链消息处理）

职责：
- 解析并验证 253 bytes 的 batch message
- BLS 阈值签名验证
- 乐观挑战窗口 + bond
- finalize（带流动性检查 + totalObligation）
- 用户 claim（Merkle proof）

关键策略：
- **资金隔离**：用户 payout 只能从 BridgeVault 发出
- **可支付性**：finalize 时检查 BridgeVault 余额并更新 totalObligation
- **防重放**：
  - batchId 防重复提交
  - nonceUsed 防跨批次重放
  - leafClaimed 防同 leaf 重放
- **重入防护**：facet 级 reentrancy lock

## 3. 核心数据结构

### 3.1 Batch Message（253 bytes）

- `nonce`：batchNonce（uint64, BE）
- `source_chain / dest_chain`：uint32
- `sender / recipient`：32 bytes（EVM 左补零）
- `amount`：uint256（批次 totalValue）
- `payload_hash`：bytes32（Merkle root）
- `timestamp`：uint64
- `signature`：96 bytes（BLS12-381 G2）
- `bitmap`：5 bytes（每 byte 只能 0/1）

### 3.2 Merkle Tree（高度 10）

- 叶子：`keccak256(abi.encodePacked(nonce, sender, recipient, amount))`
- 空叶子：`keccak256("0")`
- proof：长度固定 10

### 3.3 AppStorage（Diamond Storage）

- roles / roleAdmins
- relayers[5] / blsPubkeys[5]
- batches[batchId]
- leafClaimed / nonceUsed
- totalObligation
- paused / reentrancyStatus

## 4. 关键算法与流程

### 4.1 域分离 digest

为避免跨合约/跨链重放，digest 采用：

```
keccak256(
  "NN_CROSSGOV_BATCH_V1",
  batchNonce,
  sourceChain,
  destChain,
  sender,
  recipient,
  amount,
  payloadHash,
  timestamp,
  address(this)
)
```

### 4.2 Bond 计算

- `bond = max(10 ether, batchValue / 10)`

### 4.3 finalize 的流动性约束

- `BridgeVault.balance >= totalObligation + batch.totalValue`

这是为了确保系统任何时刻都不会进入“已 Finalized 但无法 claim”的坏账状态。

## 5. 升级方向

### 5.1 去信任挑战裁决

当前：Guardian 仲裁。

下一步：
- 引入 permissionless dispute game
- 将 `resolveChallenge` 替换为基于证明/证据的自动裁决

### 5.2 真实 BLS + 真实 ZK verifier

当前：提供 Mock verifiers 用于工程跑通与测试。

下一步：
- 替换为生产级 BLS12-381 verifier 合约
- 接入 Groth16 verifier（验证 Solana 区块头签名 + state_root inclusion）

### 5.3 Stake 模块增强

- 引入解押队列（unbonding period）
- 引入更细粒度 slashing（按错误类型、影响规模）
- 支持委托 stake、再质押

### 5.4 多资产/多路由

- BridgeVault 扩展为 ERC20 vault
- Leaf amount 支持多 tokenId
- Solana voucher 支持更多结算类型

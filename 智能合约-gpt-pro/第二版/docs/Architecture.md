# Architecture

## 1. 组件视图

```
                   ┌──────────────────────────────┐
                   │        Off-chain Actors       │
                   │  - Relayer(5) / Watchers      │
                   │  - Prover(ZK, optional)       │
                   └──────────────┬───────────────┘
                                  │
                                  │ batch message (253 bytes)
                                  ▼
┌─────────────────────────────────────────────────────────────────┐
│                           EVM Diamond                            │
│  EIP-2535 Diamond Standard                                       │
│                                                                 │
│  Facets:                                                        │
│   - DiamondCutFacet     : upgrade management                     │
│   - GovernanceFacet     : AccessControl + params + relayers      │
│   - BridgeCoreFacet     : submit/challenge/finalize/claim        │
│   - EmergencyFacet      : pause/unpause                          │
│   - DiamondLoupeFacet   : introspection                          │
│                                                                 │
│  Storage: LibAppStorage (diamond storage)                        │
└───────────────┬───────────────────────────────┬─────────────────┘
                │                               │
                │ payout (claim)                │ protocol funds
                ▼                               ▼
       ┌────────────────┐               ┌────────────────┐
       │   BridgeVault   │               │  TreasuryVault │
       │ (user funds)    │               │ (stake/bond)   │
       └────────────────┘               └────────────────┘

                                  ▲
                                  │
                                  │ voucher / settlement proof
                                  │
                   ┌──────────────┴───────────────┐
                   │            Solana              │
                   │  Anchor Program (voucher layer)│
                   │  - initialize_bridge           │
                   │  - process_message             │
                   │  - execute_settlement (ZK/opt) │
                   │  - emergency_pause (multisig)  │
                   └────────────────────────────────┘
```

## 2. EVM 侧跨链批次（Batch Voucher）工作流

### 2.1 数据与状态

- **Batch Message（253 bytes）**：由 Solana 结算层或 relayer 聚合生成并签名（BLS 3/5）。
- **Batch 状态机（AppStorage.BatchStatus）**：
  - `None`：未提交
  - `Pending`：已提交，等待挑战窗口结束
  - `Challenged`：已被挑战，等待裁决
  - `Finalized`：可 claim
  - `Canceled`：批次无效/取消

- **totalObligation**：系统层面已 Finalized 但尚未 claim 的总额（用于强制资金可支付性）。

### 2.2 正常流程（Optimistic）

1. Relayer 提交批次：
   - 调用 `BridgeCoreFacet.submitBatch(message)`
   - 合约验证：
     - message 长度 == 253
     - destChain == thisChainId
     - recipient == BridgeVault（防 replay 到其他 vault）
     - bitmap 3/5 阈值
     - signer stake >= minimumStake
     - BLS 聚合签名验证
   - 写入 batch：状态 `Pending`，记录 `submittedAt`

2. 挑战窗口结束：
   - 任意人调用 `finalizeBatch(sourceChain, batchNonce)`
   - 合约检查：`block.timestamp >= submittedAt + challengeWindow`
   - **流动性检查**：BridgeVault.balance >= totalObligation + batch.totalValue
   - 状态变为 `Finalized`，并增加 `totalObligation`

3. 用户 claim：
   - 调用 `claim(...)`，提供 leaf 数据与 Merkle proof（长度 10，高度固定 10）
   - 合约检查：
     - batch 已 Finalized
     - `nonceUsed[sourceChain, nonce] == false`
     - `leafClaimed[leaf] == false`
     - Merkle proof 验证通过
   - Effects：标记 claimed / nonceUsed，更新 claimedTotal
   - Interactions：从 BridgeVault 以 gasLimit=100k 执行 payout
   - 成功后 `totalObligation -= amount`

### 2.3 挑战流程（Optimistic + Bond）

1. 任何人可在窗口内 challenge：
   - `challengeBatch(sourceChain, batchNonce)` 并支付 Bond
   - Bond = max(10 ETH, batch_value * 0.1)
   - 批次状态改为 `Challenged`，Bond 存入 TreasuryVault

2. Guardian 裁决：
   - `resolveChallenge(sourceChain, batchNonce, valid)`
   - valid=true：挑战失败，Bond 留在 TreasuryVault，批次回到 `Pending`
   - valid=false：批次无效，批次状态 `Canceled`，并执行：
     - slashing：对 bitmap 中 signer 的 stake 进行扣减（示范实现）
     - payout：将 Bond + slashed 奖励从 TreasuryVault 返还给 challenger

> 说明：当前版本的 challenge 裁决采用 Guardian 仲裁，属于可升级点。

### 2.4 ZK 快速路径

- `submitBatchWithZK(message, proof, publicInputs)`：
  - 若 ZK 验证通过，则批次可立即 Finalized（跳过 challenge window）。
  - 本工程提供 `IZKVerifier` 接口与 `MockZKVerifier`（测试用）。

## 3. Solana 侧对齐说明（非本仓库代码交付）

Solana 程序建议职责：
- 存储 voucher（merkle_root/state_root）与其时间戳/nonce
- 执行结算（execute_settlement），并对 EVM 侧的消息进行签名验证/证明验证
- 输出给 relayer：满足 byte layout 的 Batch Message（253 bytes）

EVM 侧只依赖：
- 统一 Keccak256 哈希
- 精确字节布局
- relayer 阈值签名（BLS）或 ZK 证明

## 4. 关键工程约束映射

- Solidity 0.8.19 + via-ir + 20000 runs ✅
- Diamond Storage（禁止 facet 状态变量）✅
- AccessControl（分级角色 ADMIN / RELAYER / GUARDIAN）✅
- 重入防护 + nonce 唯一映射 ✅
- gas 限制（100k max）✅
- 用户资金与协议资金隔离 ✅

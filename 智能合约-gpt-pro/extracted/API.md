# API — 合约与 Program API 文档（NatSpec / IDL 口径）

> 本文仅列出 V1 最小可用 API。后续升级可追加，但不得破坏现有存储与事件。

---

## 1. EVM（Diamond Facets）

### 1.1 BridgeCoreFacet

#### `proposeSolanaRoot`

```solidity
/// @notice 提交 Solana 批次 root（optimistic 提案）
/// @dev 需要 BLS(3/5) 证明 relayer 集合同意该 root；锁定 proposerBond
/// @param batchId 批次号（uint64）
/// @param solanaBlockHash 观测到的 Solana blockhash（bytes32）
/// @param stateRoot Solana program/receipt 的 state_root（bytes32）
/// @param validatorSetHash 验证者集合哈希（bytes32）
/// @param batchValue 批次价值（用于 bond 计算）
/// @param blsSignature 96 bytes（BLS12-381 G2）
/// @param bitmap 5 bytes（relayer 位图）
/// @return proposalId 同 batchId
function proposeSolanaRoot(
  uint64 batchId,
  bytes32 solanaBlockHash,
  bytes32 stateRoot,
  bytes32 validatorSetHash,
  uint256 batchValue,
  bytes calldata blsSignature,
  bytes5 bitmap
) external payable;
```

#### `challengeProposal`

```solidity
/// @notice 在挑战窗口内挑战某个 proposal
/// @dev challenger 需支付同额 challengeBond
function challengeProposal(uint64 batchId) external payable;
```

#### `proveSolanaRootWithGroth16`

```solidity
/// @notice 被挑战后，proposer 用 Groth16 proof 证明 proposal 有效
/// @dev proof/publicInputs 的具体格式由 Groth16Verifier 决定
function proveSolanaRootWithGroth16(
  uint64 batchId,
  bytes calldata proof,
  bytes calldata publicInputs
) external;
```

#### `finalizeSolanaRoot`

```solidity
/// @notice 无 challenge 的 proposal 到期后 finalize
function finalizeSolanaRoot(uint64 batchId) external;
```

#### `resolveChallenge`

```solidity
/// @notice challenge 到期仍未提供有效证明 → reject 并罚没 proposer
function resolveChallenge(uint64 batchId) external;
```

#### `claim`

```solidity
/// @notice 从已 finalize 的 batch root 进行 Merkle claim
/// @dev 会调用 BridgeVault.payout（gas<=100k）；nonceUsed 防重放
function claim(
  uint64 batchId,
  uint64 nonce,
  bytes32 sender32,
  address recipient,
  uint256 amount,
  bytes32[10] calldata merkleProof,
  uint256 leafIndex
) external;
```

---

### 1.2 GovernanceFacet

- `setRelayerSet(address[5] relayers, bytes[] pubkeys48)`（only ADMIN）
- `setThreshold(uint8 t)`（only ADMIN）
- `setChallengeWindow(uint64 seconds)`（only ADMIN，带范围）
- `setForcedInclusionDelay(uint64 seconds)`（only ADMIN）
- `setMinimumStake(uint256 amount)`（only ADMIN）
- `depositStake()`（payable，only RELAYER）
- `requestUnstake(uint256 amount)` / `withdrawStake()`（with unbonding）
- `setBLSVerifier(address verifier)` / `setGroth16Verifier(address verifier)`（only ADMIN）

---

### 1.3 EmergencyFacet

- `pause(bytes32 reason)`（only GUARDIAN）
- `unpause(bytes32 reason)`（only GUARDIAN）

---

### 1.4 DiamondCutFacet

- `diamondCut(FacetCut[] cuts, address init, bytes calldata initCalldata)`（only ADMIN）

---

## 2. Solana Program（Anchor 0.29.0）

### 2.1 `initialize_bridge`

**Accounts**
- `payer`（signer）
- `bridge_config`（PDA, init）
- `message_queue`（PDA, init）
- `stakes`（PDA, init）
- `system_program`

**Args**
- evm_contract_address（20 bytes）
- evm_chain_id（u32）
- solana_chain_id（u32）
- relayer_pubkeys（5×48 bytes）
- threshold（u8=3）
- challenge_window（u64=14400）
- guardians（5×Pubkey）
- guardian_threshold（u8=3）

### 2.2 `process_message`

**Accounts**
- `bridge_config`（PDA, mut）
- `message_queue`（PDA, mut）
- `message_account`（PDA derived by nonce, init）
- `payer`（signer）
- `system_program`

**Args**
- `message: Vec<u8>`（必须 len=253）

**行为**
- 解析 message header（nonce/source/dest/addresses/amount/payload_hash/timestamp）
- BLS(3/5) 验签（域分离 + bitmap）
- 写入 MessageAccount，入队 nonce

### 2.3 `execute_settlement`

**Accounts**
- `bridge_config`（PDA, mut）
- `message_account`（PDA by nonce, mut）
- （可选）一些结算输出账户（V1 可省略或占位）

**Args**
- `nonce: u64`
- `proof: Vec<u8>`（可空；非空则走 ZK 验证）

**行为**
- 若 proof 非空：调用 groth16-solana 验证（公共输入包含 message digest 等）
- 否则：要求 `now >= message.timestamp + challenge_window`
- 标记 executed，emit event

### 2.4 `emergency_pause`

**Accounts**
- `bridge_config`（PDA, mut）
- `guardian1..guardian5`（AccountInfo；签名者必须满足阈值）

**行为**
- 校验 guardian set + signer 数量 >= threshold
- 设置 paused=true

## 3. 后端接口对齐（建议）

链上合约/Program 本身只负责“可信状态与事件”，NeutralNet 后端可以基于事件构建对外 API：

- `/v1/blockchain/records`
  - 来源：EVM events（propose/challenge/finalize/claim）+ Solana program events（process/execute）
  - 关键索引键：`batchId`、`nonce`、`tx_hash`、`slot`

- `/v1/blockchain/receipts`
  - 来源：离链审计回执（digest + signature）与链上 `payload_hash` 的映射
  - 关键索引键：`payload_hash`（链上 keccak digest）→ receipt

推荐把 `payload_hash` 作为全系统的 join key：  
离链账本/净额结算输出 digest → payload_hash → 链上 message/proposal → 事件索引 → 对外 records/receipts。

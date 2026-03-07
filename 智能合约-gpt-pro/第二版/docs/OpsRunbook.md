# OpsRunbook

> 运维手册：部署、升级、监控、故障排查、紧急处理。

## 1. 部署前准备

### 1.1 角色与密钥
- Admin（治理执行者）：建议 Timelock + MultiSig
- Guardian（紧急多签）：建议 3/5 多签
- Relayers（5 个）：
  - EVM 地址（用于 stake/权限）
  - BLS 公钥（编码方式由 BLS verifier 决定）

### 1.2 资金准备（按硬约束）
- 初始 stake：每 relayer 50 ETH（总计 250 ETH）
- 预备挑战/应急：建议至少 100 ETH
- BridgeVault 需要充足流动性用于用户 claim（建议按业务峰值 + buffer）

### 1.3 CREATE2 地址规划
- 推荐盐值：`"CROSSGOVER_v1_2024"`
- 注意：本仓库未内置 CREATE2 工厂，实际部署可用成熟 CREATE2 Deployer（如 0x... 工厂）

## 2. EVM 部署步骤（Diamond）

1. 部署 `DiamondCutFacet`
2. 部署 `Diamond(owner=Admin, diamondCutFacet=DiamondCutFacet)`
3. 部署 `BridgeVault(operator=Diamond)` 与 `TreasuryVault(operator=Diamond)`
4. 部署 `BLSVerifier`（生产环境）与 `ZKVerifier`（可选）
5. 部署 Facets：
   - DiamondLoupeFacet
   - OwnershipFacet
   - GovernanceFacet
   - EmergencyFacet
   - BridgeCoreFacet
6. 执行 `diamondCut`：
   - Add 各 facet selectors
   - `_init = GovernanceFacet`，`_calldata = initCrossGov(...)`
7. 让 relayers 调用 `stake()` 完成质押（会转入 TreasuryVault）
8. Admin 调用 `setPeerChain(SolanaChainId, SolanaProgramId)` 完成链对齐

## 3. Solana 部署与连接（概述）

1. `anchor build`
2. `solana program deploy` 使用预定 program id
3. `initialize_bridge(evm_contract_address)`
4. 配置初始验证者集合、message queue、stakes PDA
5. 与 EVM 对齐：
   - EVM: setPeerChain
   - Solana: store evm contract address

## 4. 监控与告警

### 4.1 链上事件监控（The Graph / Substreams）
- `BatchSubmitted`
- `BatchChallenged`
- `BatchChallengeResolved`
- `BatchFinalized`
- `LeafClaimed`

建议告警：
- 挑战率异常升高（可能出现作恶）
- Finalized 批次数量增长但 claim 下降（可能出现前端/证明生成故障）
- BridgeVault 余额低于 totalObligation + buffer（流动性风险）

### 4.2 关键指标
- `BridgeCoreFacet.getTotalObligation()`
- `BridgeVault.balance`
- relayer stakeOf（需额外读 storage 或通过事件累计；升级方向可加入 view）

## 5. 故障排查

### 5.1 claim 失败
- 检查 batch 是否 Finalized
- 检查 proof 长度是否 10，index 是否一致
- 检查 recipient bytes32 是否为 EVM address（高 12 bytes 必须为 0）
- 检查 BridgeVault 是否有足够余额（finalize 已检查，但可能被手动转出）

### 5.2 finalize 失败
- 是否仍在 challenge window 内
- BridgeVault 余额是否不足（InsufficientVaultLiquidity）

### 5.3 submitBatch 失败
- message 长度是否 253
- destChain 是否匹配
- recipient 是否为 BridgeVault
- BLS signature/bitmap 是否满足阈值
- relayer stake 是否 >= minimumStake

## 6. 升级流程（diamondCut）

1. 在本地/测试网复现：
   - `forge test` 全量通过
   - 重点回归：claim、challenge、pause、storage 不变
2. 生成 facet selectors 列表，避免误替换
3. 生产执行：
   - 通过 Timelock / MultiSig 执行 diamondCut
   - 若有 init 逻辑，使用 _init + _calldata
4. 升级后：
   - 对比 facets() 输出
   - 验证关键 view（params、vault 地址、totalObligation）

## 7. 紧急响应

### 7.1 暂停
- Guardian 调用 `EmergencyFacet.emergencyPause()`
- 影响：submitBatch/challenge/finalize/claim 均会被阻止（whenNotPaused）

### 7.2 恢复
- Guardian 调用 `EmergencyFacet.emergencyUnpause()`

### 7.3 资金侧操作（仅在极端情况下）
- BridgeVault / TreasuryVault 的 operator 为 Diamond；若需要“人工”迁移或冻结，建议通过治理升级实现，而不是直接修改 vault operator。

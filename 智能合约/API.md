# API

## EVM (Diamond)

### DiamondCutFacet
- `diamondCut((address,uint8,bytes4[])[] cut, address init, bytes calldata)`
  - 权限：`ADMIN_ROLE`
  - 用途：添加/替换/移除 facets

### GovernanceFacet
- `initializeGovernance(address[] relayers, uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 baseChallengeBond, uint256 minimumStake, uint32 localChainId)`
- `grantGuardian(address guardian)`
- `revokeGuardian(address guardian)`
- `setThreshold(uint8 threshold)`
- `setLocalChainId(uint32 chainId)`
- `setPeerChain(uint32 chainId, bytes32 peerId)`
- `setChallengeParams(uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 baseChallengeBond, uint256 minimumStake, uint256 maxChallengeBond)`
- `setClockSkew(uint64 maxPast, uint64 maxFuture)`
- `setMaxExecutionGasPrice(uint256 maxGasPrice)`
- `quoteChallengeBond(uint256 batchValue) view returns (uint256)`
- `hasRole(bytes32 role, address account) view returns (bool)`
- `getRelayers() view returns (address[5])`
- `getConfig() view returns (...)`

### BridgeCoreFacet
- `processMessage(bytes message, bytes payload) returns (bytes)`
  - 关键校验：
    - 消息长度=253
    - 目标链ID匹配
    - 时间窗检查
    - 签名位图阈值>=3
    - `payload_hash == keccak256(payload)`
    - nonce 未处理
  - 执行：`recipient.call{gas:100000}(payload)`
- `isNonceProcessed(uint64 nonce) view returns (bool)`
- `messageLength() pure returns (uint256)`

### EmergencyFacet
- `pauseBridge()`（`GUARDIAN_ROLE`）
- `resumeBridge()`（`ADMIN_ROLE`）
- `setSafeMode(bool enabled)`（`GUARDIAN_ROLE`）
- `isPaused() view returns (bool)`
- `isSafeMode() view returns (bool)`

## Solana (Anchor Program)

### initialize_bridge
- 入参：`InitializeBridgeArgs`
  - `evm_contract[20]`
  - `local_chain_id`
  - `validator_set_hash[32]`
  - `challenge_window`
  - `forced_inclusion_delay`
  - `min_finality_slots`
  - `guardians[5]`
  - `threshold`
- 作用：初始化 `BridgeConfig`、`MessageQueue`、`Stakes` PDA

### process_message
- 入参：`ProcessMessageArgs`
  - `message[253]`
  - `observed_finalized_slot`
  - `current_slot`
- 作用：校验最终性/门限/nonce，消息入队

### execute_settlement
- 入参：`ExecuteSettlementArgs`
  - `nonce`
  - `proof[32]`
  - `use_zk`
- 作用：ZK 或乐观窗口验证后将队列消息置为 settled

### emergency_pause
- 入参：`pause: bool`
- 权限：guardian 多签（>=3）
- 作用：紧急暂停或恢复

## 事件
- EVM：`MessageProcessed`、`BridgePaused`、`BridgeResumed`、`GovernanceInitialized`、`DiamondCut`
- Solana：`BridgeInitialized`、`MessageQueued`、`SettlementExecuted`、`EmergencyPauseUpdated`

# AuditChecklist

> 面向第三方审计员的检查清单（逐项勾选）。

## A. 工程与编译

- [ ] Solidity 版本固定为 0.8.19
- [ ] via-ir 开启，optimizer_runs=20000
- [ ] Facet 不包含任何状态变量
- [ ] AppStorage 存储槽位固定，升级仅追加（__gap）

## B. Diamond（EIP-2535）

- [ ] diamondCut 权限：仅 diamond owner（bootstrap）或 ADMIN_ROLE
- [ ] selector 添加/替换/移除逻辑正确，remove 不允许移除 immutable（diamond 自身）
- [ ] 初始化 delegatecall 安全：_init 合约必须有代码

## C. AccessControl / GovernanceFacet

- [ ] DEFAULT_ADMIN_ROLE、ADMIN_ROLE、RELAYER_ROLE、GUARDIAN_ROLE 的 admin 关系正确
- [ ] initCrossGov 只能调用一次（thisChainId 作为初始化锁）
- [ ] setRelayers 会 revoke 旧 relayer 角色，grant 新 relayer 角色
- [ ] 参数更新：threshold 范围 1..5；challengeWindow/forcedInclusionDelay 约束合理

## D. BridgeCoreFacet

### D1. Message parsing
- [ ] message 长度必须 == 253
- [ ] 解析偏移与 spec 一致（nonce/source/dest/sender/recipient/amount/payload_hash/timestamp/signature/bitmap）
- [ ] destChain == thisChainId
- [ ] recipient == BridgeVault（防止 batch replay 到其他 vault）

### D2. Signature / stake
- [ ] bitmap 严格校验每字节只能是 0/1
- [ ] 3/5 阈值校验
- [ ] signer stake >= minimumStake（至少 50 ETH）
- [ ] digest 域分离：包含 address(this) 以及 destChain

### D3. Challenge
- [ ] challengeWindow=14400 秒
- [ ] bond = max(10 ETH, totalValue * 0.1)
- [ ] challenge 只能在窗口内提交
- [ ] resolveChallenge 仅 GUARDIAN_ROLE
- [ ] invalid 批次：
  - [ ] 状态变更为 Canceled
  - [ ] slashing 更新 stakeOf（不下溢）
  - [ ] payout 从 TreasuryVault 发放，gas<=100k

### D4. Finalize + liquidity
- [ ] finalize 仅在窗口结束后
- [ ] finalize 前检查 BridgeVault.balance >= totalObligation + batch.totalValue
- [ ] totalObligation 更新逻辑正确

### D5. Claim
- [ ] claim 仅允许 Finalized 批次
- [ ] recipient bytes32 必须是 EVM address（高 12 bytes 为 0）
- [ ] recipient != address(0)
- [ ] leafClaimed 与 nonceUsed 双重防重放
- [ ] Merkle proof 长度=10，验证正确
- [ ] Checks-Effects-Interactions：先标记 claimed 再外部调用
- [ ] nonReentrant 生效
- [ ] payout gas <= 100k

## E. Vaults（BridgeVault / TreasuryVault）

- [ ] operator-only 访问控制
- [ ] withdraw 使用 call，并限制 gasLimit <= 100k
- [ ] 不使用 transfer/send
- [ ] BridgeVault 只承载用户资金；TreasuryVault 只承载协议资金（stake/bond/fees）

## F. 事件与可追溯性（The Graph）

- [ ] BatchSubmitted / BatchFinalized / BatchChallenged / BatchChallengeResolved / LeafClaimed 事件齐全
- [ ] 事件字段足以重建关键状态（batchId、nonce、root、amount、signature/bitmap）

## G. 测试

- [ ] attacks/ 下包含重入、replay、bitmap/threshold、window 等攻击模拟
- [ ] defenses/ 下包含挑战流程、pause 等防御验证
- [ ] happy/ 下包含端到端正常流程
- [ ] fuzz/invariant 基础覆盖（至少包含 bond 等关键公式 fuzz）

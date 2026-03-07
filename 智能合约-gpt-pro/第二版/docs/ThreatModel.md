# ThreatModel (STRIDE)

> 目标：满足验证标准：
> 1) 承受 1 个中继节点完全作恶（无法盗取资金，最多暂停服务）
> 2) EVM Gas 飙升不丢失消息（本工程侧重“消息可追溯 + 不会被盗”，消息处理延迟属于运营侧）
> 3) Solana 中断后自动恢复（由 Solana 程序/relayer 负责重放，EVM 侧具备 replay 防护）
> 4) 支持热升级
> 5) 事件可被 The Graph 索引（7 年可追溯）

## 1. Spoofing（身份冒充）

### T1：冒充 relayer 提交伪造批次
- 攻击：单个恶意 relayer 伪造 batch message 并提交
- 风险：若通过验证，将导致错误 root 被 Finalize，后续可骗取资金
- 缓解：
  - BLS 阈值验证：3/5 才能通过
  - bitmap 计数与严格校验（只允许 0/1）
  - signer stake >= minimumStake
  - digest 域分离包含 `address(this)` 与 destChain

### T2：冒充 Guardian / Admin
- 攻击：抢夺升级权限、裁决权限
- 缓解：
  - AccessControl（ADMIN_ROLE / GUARDIAN_ROLE）
  - diamondCut 允许 diamond owner bootstrap；运行期必须将 owner 设为 Timelock/MultiSig

## 2. Tampering（篡改）

### T3：篡改 message 字节布局
- 攻击：通过垃圾数据/长度错位绕过解析
- 缓解：
  - message 长度强校验 == 253
  - 固定偏移解析（LibBytes）

### T4：篡改 Merkle proof
- 攻击：伪造 proof 领取不属于自己的资金
- 缓解：
  - 固定高度 10 的 proof 长度校验
  - Keccak256 逐层计算

## 3. Repudiation（抵赖）

### T5：relayer 抵赖提交过某批次
- 缓解：
  - BatchSubmitted 事件包含 signature + bitmap，链上可追溯

### T6：用户抵赖 claim
- 缓解：
  - LeafClaimed 事件记录 batchId/leaf/nonce/recipient/amount

## 4. Information Disclosure（信息泄漏）

- 本协议主要处理公开链上数据与凭证，隐私不在本版本范围。
- 注意：不要在事件中泄漏敏感 off-chain 数据（本工程只记录必要字段）。

## 5. Denial of Service（拒绝服务）

### T7：挑战垃圾攻击（大量 challenge）
- 缓解：
  - challenge 需要支付 Bond（>= 10 ETH）
  - challenge window 限定 4 小时

### T8：claim 回调重入导致资金锁死
- 攻击：recipient 合约在 receive 中 reenter claim
- 缓解：
  - nonReentrant（facet 级锁）
  - Checks-Effects-Interactions（先标记 claimed/nonceUsed 再外部调用）
  - 外部调用 gas 限制（100k）

### T9：EVM gas 极端波动
- 风险：交易可能延迟，造成 finalize/claim 延后
- 缓解：
  - 协议层不丢消息：message / batch 都在链上可追溯
  - 运维侧可在 gas 低时批处理 finalize

## 6. Elevation of Privilege（权限提升）

### T10：升级劫持（恶意 facet）
- 缓解：
  - diamondCut 权限收敛（owner/bootstrap + ADMIN_ROLE）
  - 运维建议：Timelock + 多签 + 代码审计 + 升级前后对比 selectors

### T11：Vault operator 被替换
- 缓解：
  - Vault.setOperator 仅 operator 可调用
  - operator 建议永久设为 Diamond，并通过升级治理控制 Diamond

## 7. 关键安全不变量（建议审计重点）

1. `totalObligation <= BridgeVault.balance` 在 finalize 之后成立
2. 任意 leaf 只能 claim 一次（leafClaimed + nonceUsed）
3. 任何 payout 外部调用 gas <= 100k
4. 资金隔离：BridgeVault 不应接收 stake/bond；TreasuryVault 不应接收用户充值资金
5. diamondCut 只能被治理主体执行

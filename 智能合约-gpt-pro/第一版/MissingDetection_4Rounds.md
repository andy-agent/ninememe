# MissingDetection_4Rounds — 4 轮缺失检测 + 回归推演

> 规则：每一轮都先做“缺失检测”，再给出“补齐方案”，然后做“回归推演”（把补齐项放回系统，验证是否引入新缺口/是否能覆盖场景）。  
> 目标：把需求里没写但实际落地必踩的坑，在设计阶段就补齐，并固化为测试点/审计点。

---

## Round 1 — 协议层“硬缺口”检测（格式/域分离/重放/资金边界）

### 1. 缺失检测（Round 1）

#### 缺口 R1-1：bitmap 位序/阈值计数未定义
- 仅给了“bitmap 5 bytes、5 个节点”，但**没有定义 bit 顺序**。
- 后果：不同实现（EVM/Solana/Relayer）可能对同一 bitmap 解释不同 → **阈值绕过或永久无法验签**。

#### 缺口 R1-2：BLS 签名的“被签名内容”不明确
- 没写签名究竟签：
  - 全 message？
  - 不含 signature/bitmap 的 header？
  - 是否有 domain separation？
- 后果：**可被跨协议重放**（同一签名在另一合约/另一用途可复用）。

#### 缺口 R1-3：Merkle leaf 与 message 字段不一致（payload_hash 未被承诺）
- leaf 只承诺 `(nonce, sender, recipient, amount)`，但 message 有 `payload_hash`。
- 若 payload 在后续用来执行跨链调用，则攻击者可复用同 leaf 搭配不同 payload → **执行语义被篡改**。

#### 缺口 R1-4：nonce 的作用域不明确
- 是全局 nonce？按 source_chain？按 sender？
- 后果：多链/多 sender 并发时可能出现 nonce 冲突；或 nonce 可被重放。

#### 缺口 R1-5：用户资金与协议资金隔离没有给出工程落地方式
- 红线要求“禁止混用”，但没有定义 vault/账户分离策略。
- 后果：审计无法确认资金边界；升级/暂停时容易把 stake/bond/用户余额混在一起。

#### 缺口 R1-6：Solana 侧对 message bytes 的“长度与解析错误”处理未定义
- 只给了布局，但没要求“长度必须=253”以及解析失败的 error code。
- 后果：容易出现 out-of-bounds/panic 或被垃圾数据 DoS（尤其是 Solana program）。

---

### 2. 补齐方案（Round 1 Patch）

- **P1：bitmap 位序固定**：LSB-first，index=0..4：
  - `bit(i) = (bitmap[0] >> i) & 1`（i=0..4），并要求 bitmap[1..4] == 0
- **P2：签名内容固定 + 域分离**：
  - `msgHash = keccak256("NN_MSG_V1" || headerBytes)`
  - `headerBytes = bytes[0..152)`（不含 signature/bitmap）
- **P3：V1 限定 payload_hash 语义**（避免 leaf 不承诺 payload 的风险）：
  - V1 中 **payload_hash 必须等于 leaf**（或等于 “空 payload 的固定值”），并在合约/程序里强校验  
  - V2 再升级 leaf 公式把 payload_hash 加入承诺
- **P4：nonce 作用域固定为 (source_chain, nonce)**：
  - EVM/Solana 均以 `source_chain` 维度维护 `nonceUsed`（映射键 = `keccak(source_chain, nonce)`）
- **P5：资金隔离落地**：
  - 独立 `BridgeVault` 存放用户资金
  - Diamond 合约仅存协议资金（stake/bond/fee），并禁止从 vault 之外直接向用户 payout
- **P6：Solana message 长度强约束**：
  - `require(message.len() == 253)`，否则返回明确错误码（如 `NN-1001 InvalidMessageLength`）

---

### 3. 回归推演（Round 1 Regression）

- 场景 S1：bitmap 位序不一致  
  - 旧实现 A 按 MSB-first、实现 B 按 LSB-first → 同一 message 在一侧验签通过，另一侧失败  
  - **回归点**：测试里固定 5 个 bitmap case（单 bit、三 bit、全零、全一、越界 bit），EVM/Solana must match

- 场景 S2：跨协议重放  
  - 攻击者把 message 的签名拿去另一个合约（同样用 BLS 验证但语义不同）  
  - **回归点**：必须在 hash 前加 `"NN_MSG_V1"` 常量

- 场景 S3：payload 语义被篡改  
  - leaf 不承诺 payload_hash，攻击者替换 payload（但 leaf 不变）  
  - **回归点**：V1 强约束 payload_hash==leaf（或固定零），否则拒绝

- 场景 S4：资金混用导致审计失败  
  - stake/bond 与用户资金同地址混存，紧急暂停时无法保证用户可赎回  
  - **回归点**：单独 vault，vault 的 onlyDiamond 调用受 pause 控制

---

## Round 2 — 经济/治理/升级路径缺失检测（stake、slash、升级安全）

### 1. 缺失检测（Round 2）

#### 缺口 R2-1：stake 的生命周期不完整
- 仅给了 `Minimum Stake = 50 ETH`，没有：
  - 解押等待期（unbonding）
  - relayer 退出时对 in-flight proposal 的处理
- 后果：relayer 可“作恶后立刻退出”逃避 slash。

#### 缺口 R2-2：挑战保证金（Challenge Bond）谁出、怎么结算不明确
- “Challenge Bond”是 challenger 还是 proposer 的 bond？挑战成功/失败怎么分配？
- 后果：要么无法防 spam challenge，要么无法有效惩罚作恶 proposer。

#### 缺口 R2-3：diamondCut 的防误操作/防劫持机制缺失
- 只有一个管理员 key 时，泄露即全盘皆输。
- 后果：攻击者升级 facet，直接盗取 vault 或禁用 challenge。

#### 缺口 R2-4：参数治理的边界缺失
- 如 `challengeWindow` 可被设置成 0？
- `forcedInclusionDelay` 可被设置成极大导致 censorship？
- 后果：治理被攻破后可瞬间改参数造成资产损失。

---

### 2. 补齐方案（Round 2 Patch）

- **P7：stake 加入解押等待期**（例如 7 天，可治理但有上下限）：
  - `requestUnstake(amount)` 记录 `unlockTime`
  - `withdrawStake()` 仅在 `block.timestamp >= unlockTime` 且 `activeStake >= minimumStake` 后允许
- **P8：Challenge Bond 双边押注**：
  - proposer 提案时锁定 `proposalBond = max(10 ETH, batchValue*0.1)`
  - challenger 发起挑战时锁定同额 `challengeBond`
  - 结果：
    - proposer 提交有效 ZK → challengerBond 罚没（进 treasury 或归 proposer）
    - proposer 未提交有效 ZK → proposerBond 赔付 challenger，且可额外 slash proposer stake
- **P9：升级安全（建议但强烈）**：
  - diamondCut 由 **多签/Timelock** 控制；或在 DiamondCutFacet 内加入 schedule/execute 两阶段
  - 重大升级（涉及 vault/验证器）必须有 **freeze window**（比如 1 小时）供监控发现
- **P10：参数设置加入硬边界**：
  - `challengeWindow` ∈ [1h, 48h]（示例）
  - `minimumStake` ∈ [10 ETH, 1000 ETH]
  - `forcedInclusionDelay` ∈ [60s, 3600s]
  - 防止治理被劫持后“一键改成 0/极大”造成系统失效

---

### 3. 回归推演（Round 2 Regression）

- 场景 S5：relayer 作恶后立刻退出  
  - 没有 unbonding → slash 来不及  
  - **回归点**：在测试里模拟 proposer 提案 → 被 challenge → proposer 申请解押 → 必须仍可 slash/冻结

- 场景 S6：挑战 spam  
  - challenger 0 成本挑战 → proposer 被迫频繁跑 ZK  
  - **回归点**：challengeBond 同额押注；无效挑战会亏钱

- 场景 S7：upgrade 劫持  
  - admin key 泄露 → facet 被替换，vault 被盗  
  - **回归点**：diamondCut 仅限 timelock/multisig；紧急 pause 可以阻止 vault payout

- 场景 S8：参数被设置为危险值  
  - challengeWindow=0 → 提案立即 finalize  
  - **回归点**：参数 setter 必须 enforce 范围

---

## Round 3 — Finality/回滚/跨链一致性缺失检测（Solana rollback、EVM reorg、版本化）

### 1. 缺失检测（Round 3）

#### 缺口 R3-1：Solana rollback / long-range attack 的策略不明确
- 测试要求里提到“Solana 本地网络回滚 50 个区块”，但协议没写如何处理：
  - 以 slot 还是 blockhash 作为 finality？
  - root 绑定哪个确认深度？
- 后果：relayer 可能提交一个最终会被回滚的 state_root，引发 EVM 侧错误 claim。

#### 缺口 R3-2：EVM reorg/确认数策略缺失
- EVM 侧提交/执行时是否等待 N confirmations？
- 后果：在小概率 reorg 下，nonce/事件可能回滚导致双花或消息丢失。

#### 缺口 R3-3：relayer set 更新对签名验证的影响缺失
- 更新 relayer set 后，旧消息/旧提案的验签用旧集合还是新集合？
- 后果：可能出现“升级后历史消息全失效”或“旧集合被继续接受”两种极端。

#### 缺口 R3-4：消息/提案版本号缺失
- 一旦 leaf/hash 规则升级，没有 version 将导致兼容性灾难。

---

### 2. 补齐方案（Round 3 Patch）

- **P11：Solana finality 绑定“确认深度/slot”**
  - proposer 提案时必须包含：`observed_slot`（或 `block_time`）+ `solanaBlockHash`
  - EVM 侧（或 off-chain 监控）只接受 `slot <= current_slot - FINALITY_SLOTS` 的 root（建议 150~300 slots，视网络）
  - 被 challenge 时，ZK proof 必须证明该 blockhash/state_root 的确在该 slot 的 canonical chain 上成立

- **P12：EVM 侧事件确认策略**
  - relayer 对 EVM 事件采集采用 `N confirmations`（例如 12）
  - 合约侧避免依赖 `block.number` 精确时间（已在红线要求）
  - 对“用户入队消息”采取 on-chain 存储或强一致事件，避免 reorg 造成丢消息

- **P13：relayerSetId/versioned verifier**
  - GovernanceFacet 维护 `relayerSetId`（uint32），每次更新 +1
  - BLS 签名域分离里加入 `relayerSetId`
  - proposal/message 都绑定 `relayerSetId`，验签时用对应 set

- **P14：协议版本号**
  - 在 proposal struct 中追加 `protocolVersion`（uint8）
  - V1=当前 leaf/hash；V2=包含 payload_hash 的 leaf；未来可扩展

---

### 3. 回归推演（Round 3 Regression）

- 场景 S9：Solana rollback 50 slots  
  - relayer 提交了未最终确定的 root → 后续回滚  
  - **回归点**：EVM 侧只接受“finalized slot”的 root；挑战时 ZK 可证明 canonical

- 场景 S10：EVM reorg 导致重复 nonce  
  - 如果 nonce 只存在事件里，reorg 后可能重复提交  
  - **回归点**：nonceUsed 在执行时标记；入队/提案路径避免依赖易回滚来源

- 场景 S11：relayer set 更新造成历史验签失败  
  - **回归点**：使用 relayerSetId 绑定签名；历史提案按其 set 验证

- 场景 S12：升级 leaf 规则导致 claim 无法验证  
  - **回归点**：protocolVersion 版本化 leaf 规则与 proof 校验

---

## Round 4 — 运维/审计/可观测性缺失检测（The Graph、runbook、密钥轮换）

### 1. 缺失检测（Round 4）

#### 缺口 R4-1：事件设计未覆盖索引需求
- 要求“7 年可追溯”，但没有定义哪些事件必须包含哪些字段（batchId、root、challengeEnd、prover、slash 等）。
- 后果：The Graph 无法构建完整审计链路，或者需要依赖链下数据库补洞。

#### 缺口 R4-2：密钥轮换/泄露响应流程缺失
- relayer BLS key 泄露怎么办？guardian 泄露怎么办？
- 后果：应急处理不清晰，造成扩大损失。

#### 缺口 R4-3：监控指标与告警阈值缺失
- 没有定义：
  - pending proposal 数量阈值
  - challenge 发生频率阈值
  - vault 余额下限
  - relayer 心跳/签名参与率
- 后果：系统在失效前无法预警。

#### 缺口 R4-4：与现有离链账本/审计回执的对齐口径缺失
- NeutralNet 已有离链账本与审计回执（digest+signature），链上 `payload_hash` 应如何映射？
- 后果：链上/链下对账困难，审计口径不一致。

---

### 2. 补齐方案（Round 4 Patch）

- **P15：事件最小完备集合（Graph 友好）**
  - `SolanaRootProposed(batchId, root, proposer, bond, challengeEnd, relayerSetId, protocolVersion)`
  - `SolanaRootChallenged(batchId, challenger, bond)`
  - `SolanaRootProved(batchId, prover, proofDigest)`
  - `SolanaRootFinalized(batchId, root)`
  - `SolanaRootRejected(batchId, root, slashedAmount)`
  - `Claimed(batchId, nonce, recipient, amount)`
  - `Paused/Unpaused(reason)`
  - `RelayerSetUpdated(relayerSetId, relayers[], pubkeysHash)`
- **P16：密钥轮换机制**
  - GovernanceFacet 提供 `rotateRelayerKey(index, newAddr, newPubkey)`（需 timelock）
  - 轮换时创建新 `relayerSetId`，旧 set 在 `gracePeriod` 内仍可 finalize 已在飞提案
- **P17：Runbook 与监控**
  - OpsRunbook 中定义告警阈值与处理 SOP（见 `OpsRunbook.md`）
- **P18：链上/链下对齐**
  - 规定 `payload_hash = keccak256(audit_receipt_digest)`，并把 `signature`（审计签名）留在链下/或单独的 receipt account 中（避免与 BLS 门限签名语义混用）
  - EVM 事件与 Solana 回执需能驱动你们的后端查询：
    - `/v1/blockchain/records`：按 `batchId/tx/nonce` 追溯链上记录
    - `/v1/blockchain/receipts`：按 `payload_hash` 或 `receipt_id` 拉取可验证回执
  - 后端净额结算接口（例如 `/v1/settlements/netting`）输出的 `digest` 应与链上 `payload_hash` 一一对应，形成“离链账本 → 审计回执 → 链上锚点”的证据链
---

### 3. 回归推演（Round 4 Regression）

- 场景 S13：Graph 无法追溯某次 slash 的原因  
  - **回归点**：事件必须带上足够字段，且状态变更均 emit

- 场景 S14：relayer key 泄露  
  - **回归点**：紧急 pause → 更新 relayerSetId → 旧 set 进入只读/不可提案状态

- 场景 S15：链上/链下对账失败  
  - **回归点**：payload_hash 成为唯一对账锚点；后端与链上 API 统一字段命名与语义

---

## 结论：4 轮之后的“最小可上线 V1”边界

- 协议格式（bitmap/域分离/长度/nonce scope）全部固定
- Optimistic + Challenge + ZK fallback 的闭环成立（无需 fraud proof）
- 资金隔离（vault）落地，符合红线
- 可升级版本化（protocolVersion、relayerSetId）具备
- 运维与审计字段齐全，可被 Graph/第三方审计接入

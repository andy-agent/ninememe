# 4 轮缺失检测 + 回归推演（CrossGov 智能合约）

> 硬约束要求：
> - 必须深度思考“你给的需求里缺失/没考虑到的点”
> - 必须做 4 轮缺失检测，每轮补齐后再做回归推演
> - 必须以 TDD 方式：先攻击脚本→再防御代码→最后正常流程

本文件将用 **4 轮**迭代方式列出缺失点与补齐内容，并在每轮给出“回归推演”（用具体场景验证补齐是否带来新问题）。

---

## Round 1：从原始需求出发的缺失检测

### R1-缺失点清单（从需求文本中容易遗漏的关键点）

1. **域分离（Domain Separation）缺失**
   - 需求给了 message byte layout，但没有说明 relayer 签名到底签什么。
   - 如果签名只覆盖 message 字段，可能被跨合约/跨链重放。

2. **资金隔离的落地方式缺失**
   - 需求强调“禁止用户资金与协议资金混用”，但没有给出具体合约结构。

3. **可支付性/流动性约束缺失**
   - 需求要求“不丢消息”和“可追溯”，但没有要求“finalize 时必须保证 BridgeVault 够钱”。
   - 没有总负债（obligation）跟踪，会导致先 finalize 后无法 claim（形成坏账）。

4. **挑战裁决机制缺失**
   - 给了挑战窗口与 bond，但没有定义“挑战成功/失败后怎么处理”：
     - 谁裁决？
     - 成功后如何罚没？
     - bond 如何返还/惩罚？

5. **跨链 nonce 唯一性粒度缺失**
   - “nonce 唯一”写在安全清单里，但叶子 hash 里 nonce 只是 leaf 的一部分。
   - 若只用 leafClaimed[leaf] 防重，会允许同 nonce 不同 recipient 组合重放。

6. **Facet 重入保护缺失**
   - Diamond 模式下不能直接继承 OZ ReentrancyGuard（会引入状态变量）
   - 需要 facet 级 reentrancy guard（存在 AppStorage）。

### R1-补齐方案（落地到工程设计）

- 增加 **域分离 digest**：`keccak256("NN_CROSSGOV_BATCH_V1", ... fields ..., address(this))`
- 增加 **资金隔离 Vault**：`BridgeVault`（用户）与 `TreasuryVault`（协议）
- 增加 **totalObligation**：finalize 时检查 BridgeVault.balance 是否足以覆盖新负债
- 增加 **挑战裁决接口**：先用 Guardian 仲裁（升级方向：dispute game）
- 增加 **nonceUsed[sourceChain, nonce]** 映射（跨链重放防护）
- 增加 **facet reentrancy lock**：`reentrancyStatus` 放入 AppStorage

### R1-回归推演（场景验证）

- 场景 A：攻击者将同一 batch message 重放到另一个合约地址
  - 旧设计：可能通过
  - 新设计：digest 包含 address(this) → 签名验证失败

- 场景 B：BridgeVault 余额不足但仍 finalize
  - 旧设计：finalize 成功，claim 失败，形成“不可恢复坏账”
  - 新设计：finalize 强制检查余额 + totalObligation

---

## Round 2：补齐后再做缺失检测

### R2-新增缺失点

1. **bitmap 的严格约束缺失**
   - 需求写 bitmap=5 bytes，但没说每 byte 是否只能 0/1。
   - 若允许任意值，可能在解析/计数时出现歧义。

2. **stake 与 signer 绑定关系缺失**
   - 需求写 minimum stake=50 ETH，但没定义 stake 存在哪里、怎么和 bitmap signer 对应。

3. **挑战资金流与安全性缺失**
   - bond 从谁收、存到哪里、如何发回 challenger？
   - payout 给 challenger 属于外部调用，必须 gas 限制、避免重入。

4. **事件覆盖的“可重建性”缺失**
   - The Graph 要求 7 年追溯，必须保证事件字段足以重建关键状态。

### R2-补齐方案

- bitmap 严格校验：每 byte 只能 0/1，否则 revert（`LibBitmap.count`）
- relayer 5 地址固定索引：bitmap[i]==1 → signer = relayers[i]
- stakeOf 记账在 AppStorage，资金实际进入 TreasuryVault
- challenge bond 存入 TreasuryVault；resolveChallenge payout 从 TreasuryVault withdraw（gas<=100k）
- 增加/强化事件：
  - BatchSubmitted（含 signature、bitmap、root、total）
  - BatchFinalized
  - BatchChallenged
  - BatchChallengeResolved
  - LeafClaimed

### R2-回归推演

- 场景 C：bitmap = 0x02 这种值（非 0/1）
  - 新设计：在 count 时直接 revert

- 场景 D：challenges payout 给合约 challenger，触发回调重入
  - 新设计：TreasuryVault.withdraw 限制 gas<=100k + BridgeCoreFacet 的状态更新先于外部调用

---

## Round 3：再次缺失检测

### R3-新增缺失点

1. **ZK 快速路径与乐观路径的合流缺失**
   - 需求允许“ZK 或乐观窗口”，但没定义合约如何同时支持。

2. **升级安全策略缺失**
   - Diamond 的升级权限如果仅靠 owner，运行期可能与 AccessControl 的 ADMIN 冲突。

3. **recipient 字段的语义缺失**
   - message 中 recipient 是 32 bytes：在 EVM 侧 claim 时必须确保它是 EVM address（左补零），否则会截断错误。

### R3-补齐方案

- 增加 `submitBatchWithZK(message, proof, publicInputs)`：
  - proof 通过则直接 Finalized（跳过窗口）
  - 同样做 liquidity check + totalObligation

- 升级权限：
  - diamondCut 允许 owner（bootstrap）
  - owner 非调用者时必须 ADMIN_ROLE
  - 运维建议 owner=Timelock/MultiSig

- claim recipient 校验：
  - 要求 `uint256(recipient) >> 160 == 0`
  - 且 address(recipient) != 0

### R3-回归推演

- 场景 E：提交带 ZK proof 的 batch，应立即可 claim
  - 新设计：状态直接 Finalized；totalObligation 增加

- 场景 F：recipient 传入 Solana pubkey（非 EVM 地址）
  - 新设计：高位非 0 → revert

---

## Round 4：最终缺失检测（交付前回归）

### R4-新增缺失点

1. **运维与审计交付文件缺失**
   - 需求明确要求 Architecture/ThreatModel/AuditChecklist/OpsRunbook/API。

2. **TDD 交付结构缺失**
   - 需要明确攻击脚本（attacks）→防御验证（defenses）→正常流程（happy）组织。

3. **可观测性视图缺失**
   - 运营需要读 totalObligation、leafClaimed、nonceUsed。

### R4-补齐方案

- 补齐文档：
  - `docs/Architecture.md`
  - `docs/ThreatModel.md`
  - `docs/AuditChecklist.md`
  - `docs/OpsRunbook.md`
  - `docs/API.md`
  - `docs/Framework.md`

- 测试目录结构：
  - `test/attacks/*`：重入、replay、threshold、challenge window 等
  - `test/defenses/*`：pause、challenge flow
  - `test/happy/*`：端到端
  - `test/invariants/*`：关键公式 fuzz

- 补齐 view：
  - `getTotalObligation()`
  - `isLeafClaimed(leaf)`
  - `isNonceUsed(sourceChain, nonce)`

### R4-回归推演

- 场景 G：Graph 索引重建历史
  - 通过 BatchSubmitted/Finalized/Challenged/Resolved/LeafClaimed 可重建 batch 生命周期

- 场景 H：升级后不影响历史数据
  - storage 采用 AppStorage + __gap，仅追加字段
  - Facet 无状态变量

---

## 结论

- 经过 4 轮缺失检测与回归推演，本版本 Solidity 工程补齐了：
  - 域分离、防重放、重入防护、资金隔离、流动性可支付性、挑战资金流与 slashing、ZK 快速路径、运维与审计交付。
- 下一阶段建议：
  - 将 Guardian 仲裁升级为去许可 dispute game
  - 上线真实 BLS12-381 verifier 与 Groth16 verifier（替换 Mock）。

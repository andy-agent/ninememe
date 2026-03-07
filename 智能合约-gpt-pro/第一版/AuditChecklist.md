# AuditChecklist — 第三方审计检查清单

> 用途：给审计团队逐项打勾的 checklist。  
> 注意：除“必选项”外，本文也包含建议项（强烈建议同样审）。

---

## A. 协议与格式（必须）

- [ ] Message bytes 长度严格校验：`len == 253`
- [ ] big-endian 解析正确（nonce、chain、timestamp）
- [ ] bitmap 位序与阈值计数一致（LSB-first，index 0..4）
- [ ] 域分离：`keccak256("NN_MSG_V1" || headerBytes)`（不含 signature/bitmap）
- [ ] payload_hash 在 V1 的约束（例如必须等于 leaf 或固定值）落实，避免语义篡改
- [ ] nonce 作用域明确并实现为 `(source_chain, nonce)` 唯一性

---

## B. EVM 安全清单（与需求一致 + 扩展）

### B1. 重入与外部调用

- [ ] 所有 payout/外部调用遵循 Checks-Effects-Interactions
- [ ] `nonReentrant` 覆盖所有“改变余额/nonce/状态”的入口
- [ ] payout 使用 `call{value:}(gasLimit)`，并检查返回值
- [ ] gas 限制最大 100k（可配置但有上限）
- [ ] claim 失败是否可重试？nonceUsed 标记时机是否正确？

### B2. 溢出与边界

- [ ] Solidity 0.8.19 溢出检查开启（默认）
- [ ] batch_value * 0.1 的计算不会溢出/截断错误（使用 `batchValue / 10`）
- [ ] leafIndex ∈ [0,1023]，proof 长度==10
- [ ] recipient != address(0)（并处理 bytes32→address 的零地址）

### B3. 访问控制

- [ ] ADMIN/RELAYER/GUARDIAN 权限边界明确
- [ ] diamondCut 仅 ADMIN，可选 timelock/两阶段升级
- [ ] relayer set 更新会提升 relayerSetId，旧 set 是否正确处理（gracePeriod）

### B4. 事件完整性（Graph 索引）

- [ ] 所有状态变更均 emit 事件（propose/challenge/prove/finalize/reject/claim/pause/unpause）
- [ ] 事件字段足以重建状态（包含 batchId、root、bond、challengeEnd、relayerSetId）

### B5. 自毁/委托调用风险

- [ ] 不存在对不可信合约的 delegatecall
- [ ] Diamond fallback selector 路由正确，且 facet 地址白名单来自 diamond storage
- [ ] 可选：禁止添加包含 selfdestruct 的 facet（或通过审计流程控制）

### B6. 跨链重入与重放

- [ ] `nonceUsed` 在执行前标记
- [ ] 同一 nonce 的 claim 不可重复
- [ ] source_chain 维度隔离，避免多链 nonce 冲突

---

## C. Solana Program 安全清单（Anchor）

### C1. 账户与 PDA

- [ ] 所有关键账户均 PDA，并且 seeds/bump 校验
- [ ] 禁止动态账户分配（账户结构使用固定数组）
- [ ] MessageAccount PDA 以 nonce 派生，重复调用应失败

### C2. 算术与边界

- [ ] 禁止 unchecked arithmetic（使用 checked_add/checked_sub 等）
- [ ] 对 message bytes 的 slice 操作均边界检查，避免 panic
- [ ] queue 满溢时行为明确（返回 error，不写入半状态）

### C3. CPI 返回值

- [ ] 所有 CPI 调用检查返回值（若使用）
- [ ] groth16 verifier 调用错误处理明确

### C4. 权限与紧急暂停（多签）

- [ ] emergency_pause 必须 >=3/5 guardian 签名
- [ ] signer 去重（防止重复 account 计数）
- [ ] pause 状态下拒绝 process/execute（只允许查询）

---

## D. 密码学 verifier（必须单独审计）

- [ ] BLS verifier 的输入：
  - pubkeys 编码/压缩格式一致（48 bytes compressed G1）
  - signature 格式一致（96 bytes compressed G2）
  - hash-to-curve 方案一致（或 verifier 内部固定）
- [ ] Groth16 verifier：
  - verifying key 是否正确部署
  - public inputs 顺序一致（block_hash, state_root, validator_set_hash）
  - proof 格式一致
- [ ] 提供测试向量（至少 20 组）与跨语言一致性测试（Rust/Solidity）

---

## E. 经济安全（stake/bond/slash）

- [ ] minimumStake=50 ETH 强制
- [ ] proposerBond/challengeBond 计算：`max(10 ether, batchValue/10)`
- [ ] slash 路径完整：
  - proposer 未证明 → bond 扣罚 + stake 扣罚
  - 无效 challenge → challenger bond 扣罚
- [ ] 退出/解押等待期存在（避免作恶后立刻退出）

---

## F. 可用性与 DoS

- [ ] EVM 侧在 gas 高峰仍不丢消息：状态写入不依赖外部调用成功
- [ ] Solana 侧垃圾数据 DoS：长度与阈值严格检查
- [ ] 事件量评估：Graph 可同步，且不会因为单事件过大失败

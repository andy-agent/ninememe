# OpsRunbook — 运维手册（故障排查、升级、紧急预案）

> 目标：让运维/安全响应在“链上事故”发生时有可执行的 SOP，而不是临时决策。

---

## 1. 日常监控（必须）

### 1.1 关键指标

**EVM（Diamond）**
- Pending proposals 数量（>3 触发告警）
- 被 challenge 的 proposal 占比（>5% 触发告警）
- `BridgeVault` 余额与 24h payout（余额 < 1.2×预计 24h payout 触发告警）
- relayer 签名参与率（每 100 个 proposal 的 bitmap 分布；某节点长期缺席触发告警）
- pause 状态变化（任何 pause/unpause 都是 P0 告警）

**Solana（Program）**
- process_message 失败率（>1% 告警）
- execute_settlement 延迟（P95 > 10min 告警）
- MessageQueue 深度（接近满载告警）
- paused 标志（任何变化 P0 告警）

### 1.2 日志与证据保全

- EVM：保存 tx hash、事件日志、proposal 参数（batchId/root/bonds/challengeEnd）
- Solana：保存 slot、signature、program log、PDA 状态快照

---


## 1.3 对齐后端接口与审计证据链（建议）

运维侧除了看链上事件，还应确保“链上锚点”能被你们的后端对外提供（供审计/对账）：

- `/v1/blockchain/records`：查询链上记录（proposal/claim/settlement 事件与 tx hash）
- `/v1/blockchain/receipts`：查询可验证回执（digest + signature），并能用 `payload_hash` 作为 join key
- `/v1/settlements/netting`：净额结算输出的报告 digest 必须与链上 `payload_hash` 一致

落地建议：
- 监控机器人在每次 `SolanaRootFinalized` / `Claimed` 事件后，自动写入 records/receipts 的离链索引表
- 对所有回执做“hash 再验签”的离链校验，把校验结果也写入审计日志（可选）

## 2. 部署流程（与需求清单对齐）

### 2.1 准备

- 生成 5 个 relayer 密钥对（EVM 地址 + BLS key）
- 计算 CREATE2 地址（盐：`"CROSSGOVER_v1_2024"`）
- 准备初始资金：
  - 100 ETH：stake + bond + gas（示例）

### 2.2 部署 EVM

1. 部署 `DiamondCutFacet`
2. 部署 `Diamond`（记录地址）
3. 部署 `BridgeCoreFacet`, `GovernanceFacet`, `EmergencyFacet`
4. 执行 `diamondCut` 添加 facets
5. 初始化：
   - 设置 relayers（5 地址 + pubkeys）
   - threshold=3
   - challengeWindow=14400
   - forcedInclusionDelay=600
   - minimumStake=50 ether
   - 设置 verifier 地址（BLSVerifier, Groth16Verifier）
6. 部署 `BridgeVault` 并绑定 Diamond 地址
7. 将用户资金注入 `BridgeVault`（按业务模型）

### 2.3 部署 Solana

1. `anchor build`
2. `solana program deploy`（使用预定 program id）
3. `initialize_bridge`：
   - 写入 evm_contract_address
   - 写入 relayer pubkeys & threshold
   - 写入 challengeWindow 等参数
   - 写入 guardian set（多签）

### 2.4 连通性验证（上线前必须）

- 从 EVM 发起测试 message → Solana `process_message` 成功
- Solana 执行 `execute_settlement`（用 timestamp in past 方式测试乐观路径）
- Solana 产出一个 batch root（或用 mock root）
- relayer 在 EVM `proposeSolanaRoot` 成功
- challenge → prove → finalize → claim 的全链路回归

---

## 3. 故障排查（Runbook）

### 3.1 症状：EVM proposal 堆积

可能原因：
- relayer 不出块/不签名（节点宕机）
- gas 过高导致 relayer 停止提交
- BLS verifier 回退失败（接口不兼容）

处理：
1. 查看 relayer bitmap 分布，定位缺席节点
2. 若属于 gas 高峰：切换“只在低峰提交”并确保消息不丢（pending 可积压）
3. 若 verifier 问题：临时切换到备用 verifier（需要 ADMIN 升级/参数更新）

### 3.2 症状：大量 challenge

可能原因：
- 某 relayer 作恶
- challenger spam（经济攻击）
- ZK prover 离线导致 proposer 无法及时证明

处理：
1. 立即开启 `pause()`（仅阻断 payout，不阻断证据提交）
2. 检查挑战是否合理：
   - 若 spam：提高 challengerBond（若参数允许）或用治理升级限制频率
3. 若 relayer 作恶：
   - 轮换 relayer key/setId
   - 对作恶 relayer 执行 slash
4. prover 离线：
   - 切换备用 prover
   - 如果长期不可用，考虑临时提高 challengeWindow 降低争议频率

### 3.3 症状：claim 失败（recipient 合约拒收/耗 gas）

处理：
- 默认 payout gas 限制 100k，因此复杂合约可能失败
- 建议提供升级：允许 claim 到 EOA 或提供 `claimTo`（把 payout address 与 leaf 解耦）
- 临时方案：用户用可接收 ETH 的中间地址领取，再转给合约

---

## 4. 紧急预案（P0）

### 4.1 触发条件（任一满足即 P0）

- 怀疑 ADMIN/GUARDIAN 密钥泄露
- 怀疑 vault 资金存在非预期流出
- relayer 提交明显伪造 root（被外部监控发现）

### 4.2 处理步骤

1. 立即 `pause()`（EVM EmergencyFacet）
2. Solana `emergency_pause`（3/5 多签）
3. 冻结升级权限（如 ADMIN 多签暂时停止签署）
4. 启动取证：
   - 导出过去 24h 所有 proposal/claim 事件
   - 导出 Solana program logs
5. 轮换密钥：
   - relayerSetId +1（替换泄露 key）
   - guardian set 轮换
6. 通过小额回归测试后 `unpause()`

---

## 5. 升级流程（钻石切割）

建议采用两阶段：

1. `scheduleDiamondCut(cutHash, eta)`（timelock）
2. 监控期（>= 1h）内：
   - 安全团队审阅
   - 社区/监控机器人验证 bytecode
3. `executeDiamondCut(cut, init, calldata)`（到达 eta 后执行）
4. 立即跑回归：
   - propose/challenge/prove/finalize/claim
   - pause/unpause
5. 记录升级指纹（版本号、commit hash、部署 tx）

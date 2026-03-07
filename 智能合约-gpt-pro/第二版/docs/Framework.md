# NeutralNet CrossGov（EVM 主治理 + Solana 结算凭证层）框架思想

> 本仓库交付的是 **EVM 侧完整 Solidity 工程（EIP-2535 Diamond）**，并在文档中对 Solana 侧（Anchor）与 ZK 证明接口做对齐说明。

## 1. 为什么采用「EVM 主治理 + Solana 结算凭证层」

- **EVM 主治理**：治理规则、升级权限、紧急暂停、挑战裁决等“权力与规则”放在 EVM，更容易接入 DAO / 多签 / Timelock，且生态工具完善（The Graph、审计工具、链上治理组件）。
- **Solana 结算凭证层**：Solana 擅长高吞吐、低成本批处理。将大量交易/结算记录以 **Merkle Root 凭证**（batch voucher）的形式输出给 EVM，可以让 EVM 只验证「少量证明」，避免每笔交易都上 EVM。

最终形成：
- Solana：负责生成与承载「结算凭证」（state_root / merkle_root / voucher）
- EVM：负责「验证凭证 → 挑战/裁决 → 释放资金/执行治理」

## 2. 为什么 EVM 侧采用 Diamond（EIP-2535）

CrossGov 需要同时满足：跨链验证逻辑迭代（BLS、ZK、挑战机制）、治理升级、紧急响应、长期可维护（7 年可追溯）。

Diamond 的优势：
- **模块化**：将升级、核心桥、治理、紧急模块拆分成 Facets，可独立演化。
- **热升级**：Facet 可替换、追加函数；存储采用 Diamond Storage（AppStorage），升级不丢数据。
- **审计友好**：每个 Facet 功能边界清晰，审计可以分模块推进。

代价（缺点）：
- **复杂度更高**：路由/选择器/Facet 管理需要额外审计。
- **升级治理本身是高风险点**：diamondCut 一旦被劫持，所有安全性失效，因此必须配套 Timelock/MultiSig/权限分级。

## 3. 为什么采用「3/5 Relayer + BLS 聚合签名 + 乐观挑战」

你的硬约束明确：
- 5 个中继节点
- 阈值 3/5（60%）
- Challenge Window 4h
- Bond = max(10 ETH, batch_value * 0.1)

设计取舍：
- **BLS 聚合签名**：将多个 relayer 的签名压缩为一个 96 bytes 的 G2 signature（按需求），降低 EVM 上验证成本。
- **乐观挑战**：大多数批次是正确的 → 先乐观接受，留 4 小时窗口供挑战。挑战成本由 Bond 约束，避免垃圾挑战。

优点：
- 可承受 1 个 relayer 作恶（无法单独伪造 3/5 签名）。
- 结算延迟可控（窗口结束即可 finalize）。
- 可以升级为 ZK 快速路径（提交 ZK 证明即可无窗口 finalize）。

缺点：
- 需要可靠的 **挑战者生态**（watcher）才能最大化安全。
- 当前版本的挑战裁决采用 Guardian（多签）仲裁，属于信任假设；后续应升级为去许可 dispute game。

## 4. 核心安全原则（本工程贯彻）

1. **资金隔离**：
   - `BridgeVault`：只存放用户资金（用于 payout/claim）
   - `TreasuryVault`：只存放协议资金（stake、bond、fees）

2. **不可重入**：claim 采用 facet 级重入锁（Diamond Storage 中的 reentrancyStatus）+ Checks-Effects-Interactions。

3. **跨链重放防护**：
   - batch 级：`batchId = keccak256(sourceChain, batchNonce)` 防止重复提交
   - leaf 级：`nonceUsed[sourceChain, nonce]` 防止跨批次/跨叶子重放

4. **流动性安全（可支付性）**：
   - `finalizeBatch()` 会检查 `BridgeVault.balance >= totalObligation + batch.totalValue`
   - `totalObligation` 记录所有已 finalize 但未 claim 的总额，避免“先 finalize 后没钱”的系统性风险

5. **升级安全**：
   - `diamondCut` 权限：bootstrap 阶段允许 diamond owner；运行阶段应将 owner 设为 Timelock/MultiSig，并仅给 ADMIN_ROLE 可升级。

## 5. 后续可升级方向（Roadmap）

- **挑战裁决去信任化**：
  - 从 Guardian 仲裁升级为 permissionless dispute game（类似 optimistic rollup fault proof）。

- **ZK 快速路径完整落地**：
  - 将你提出的 Groth16 电路（验证 Solana 区块头 + state_root inclusion）接入 `submitBatchWithZK()`，实现“无需等待 challenge window”结算。

- **Stake / Slashing 独立模块化**：
  - 将 stake 记账与资金托管独立为 Staking 合约（支持解押队列、惩罚延迟、委托等）。

- **多资产支持**：
  - BridgeVault 支持 ERC20 / SPL voucher 的跨链结算；同时保持用户资金与协议资金分离。

- **更强的事件/索引层**：
  - 为 The Graph 提供更细粒度事件：Batch 状态变化、slashing 明细、claim 失败原因统计等。

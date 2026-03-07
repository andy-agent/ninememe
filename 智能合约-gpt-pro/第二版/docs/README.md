# NeutralNet CrossGov 文档集

> 本交付包包含：
> - EVM 侧完整 Solidity 工程（EIP-2535 Diamond）
> - 必需文档（Architecture / ThreatModel / AuditChecklist / OpsRunbook / API）
> - 4 轮缺失检测 + 回归推演
> - TDD 测试目录：attacks → defenses → happy → invariants

## 文档目录

- `Framework.md`：框架思想（为何这样设计、优缺点、升级方向）
- `ContractDesign.md`：合约设计原理、模块边界、升级路线图
- `MissingDetection_4Rounds.md`：4 轮缺失检测 + 回归推演
- `Architecture.md`：架构与流程（含字节布局对齐说明）
- `ThreatModel.md`：STRIDE 威胁模型与缓解措施
- `AuditChecklist.md`：审计检查清单
- `OpsRunbook.md`：运维手册（部署、升级、紧急暂停）
- `API.md`：EVM 合约 API（按 facet 分组）
- `Code_EVM.md`：Solidity 工程结构与测试组织
- `Code_Solana.md`：Solana 侧对齐说明（非本仓库代码交付）

## 快速落地建议（工程化顺序）

1. 在本地/测试网部署 Diamond + 两个 Vault（BridgeVault / TreasuryVault）
2. 先接入 `MockBLSVerifier` 与 `MockZKVerifier`，跑通 `forge test`
3. 替换为生产级 BLS12-381 验证器（EVM 合约）
4. Solana 侧程序落地后，按字节布局输出 253 bytes message
5. 最后接入 Groth16 verifier（ZK 快速路径）

# NeutralNet CrossGov — EVM Diamond Solidity Project

本仓库为 **NeutralNet CrossGov** 的 EVM 侧 Solidity 交付工程，采用 **EIP-2535 Diamond Standard**，用于实现：

- EVM 主治理（AccessControl / 参数配置 / 升级 / 紧急暂停）
- 跨链结算凭证（Batch Voucher）验证：BLS 3/5 + 乐观挑战窗口
- 用户资金与协议资金隔离（BridgeVault / TreasuryVault）
- 可选 ZK 快速路径接口（IZKVerifier）

> Solana 侧（Anchor 程序）不在本仓库代码交付范围内，但在 docs 中已给出对齐说明。

## 快速开始（本地）

使用 Foundry：

```bash
cd solidity
forge test
```

> 说明：测试文件按 TDD 结构组织：
> - `test/attacks/`：攻击脚本（重入、replay、阈值绕过…）
> - `test/defenses/`：防御验证（挑战流程、暂停…）
> - `test/happy/`：端到端正常流程

## 文档

- `docs/Framework.md`：框架思想、优缺点、升级方向
- `docs/Architecture.md`：架构与流程
- `docs/ThreatModel.md`：STRIDE 威胁模型
- `docs/AuditChecklist.md`：审计清单
- `docs/OpsRunbook.md`：运维手册
- `docs/API.md`：合约 API
- `docs/MissingDetection_4Rounds.md`：4 轮缺失检测 + 回归推演

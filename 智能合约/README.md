# Coin-VPN Cross-Chain Smart Contracts

## 目录结构
- `evm/`：EVM 主治理层（Solidity 0.8.19, Diamond Standard, Hardhat tests）
- `solana/`：Solana 结算凭证层（Anchor 0.29.0 程序骨架）
- `GapAnalysis-4Rounds.md`：4轮缺失检测与回归推演
- `思考记录.md`：架构决策与未决问题
- `开发记录.md`：开发与验证记录
- `Architecture.md`：体系架构与设计权衡
- `ThreatModel.md`：STRIDE 威胁模型
- `AuditChecklist.md`：审计检查清单
- `OpsRunbook.md`：部署与运维手册
- `API.md`：合约 API 说明

## TDD 执行顺序（本次交付）
1. 先写攻击测试：重入、签名阈值、nonce 重放、越权升级、越权暂停、Gas griefing。
2. 再写防御代码：Diamond + AppStorage + BridgeCore/Governance/Emergency + 安全检查。
3. 最后补正常流程测试：有效消息、暂停恢复、挑战保证金、升级后存储保持。

## 本地验证
```bash
cd /Users/cnyirui/git/projects/coin-vpn/智能合约/evm
npm install
npm test
```

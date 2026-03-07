# NeutralNet CrossGov — EVM 主治理 + Solana 结算凭证层（交付包）

> 交付形态：全部为 Markdown（.md），代码以“文件路径 + 代码块”形式内嵌，方便审计与复制落地。  
> 约束：Solidity 0.8.19 / via-ir / 20000 runs；EIP-2535 Diamond；Anchor 0.29.0 / Solana Program 1.16。

## 目录

- `Framework.md`：框架思想（为何这样设计、优缺点）
- `ContractDesign.md`：合约设计原理、模块方向、可升级方向
- `MissingDetection_4Rounds.md`：4 轮缺失检测 + 回归推演（每轮补齐后再检测）
- `Architecture.md`：详细架构图（存储流程、调用流程）
- `ThreatModel.md`：威胁模型（STRIDE）与缓解措施
- `AuditChecklist.md`：审计检查清单
- `OpsRunbook.md`：运维手册（故障排查、升级、紧急预案）
- `API.md`：EVM 合约 + Solana Program 的 API 文档（NatSpec/IDL 思路）
- `Code_EVM.md`：EVM（Solidity）代码结构与具体代码（TDD：先攻击脚本→防御→正常流程）
- `Code_Solana.md`：Solana（Rust/Anchor）代码结构与具体代码（同样按 TDD 排序）

## 快速落地建议（工程化落地顺序）

1. **先跑通 EVM 的 Diamond 空壳 + AccessControl（基于 AppStorage）**
2. 接入 **MockBLSVerifier**（仅用于本地与 CI）把逻辑先跑通
3. 落地 **Solana Program 的 PDA + 解析 message bytes**（严格 253 bytes）
4. 接入真实的 **BLS12-381** 验证实现（EVM / Solana 各自替换 verifier）
5. 最后接入 **Groth16**（Solana<->EVM 的 ZK 验证器）：先以 mock verifier TDD，再替换为真实验证器

## 重要说明（关于外部密码学实现）

本交付包把 **BLS12-381** 与 **Groth16 verifier** 作为“可替换的 verifier 组件”，并提供：
- on-chain / on-program 的接口
- mock verifier（用于 TDD 与 CI）
- 明确的输入输出与域分离（domain separation）

原因：BLS/Groth16 的实现与预编译/链配置强相关（不同 EVM 链是否支持预编译、Solana 的 compute budget 与 crate 兼容性等）。  
因此**本交付包保证业务安全边界与调用协议可审计**，密码学实现可在后续“替换 verifier”时无缝接入，不改变核心业务存储与流程。

## 与 NeutralNet 后端对齐点（来自开发说明书）

- 离链账本（NC）采用 snapshot + WAL，链上只做“可验证锚点”
- 审计回执（digest + signature）建议映射到 `payload_hash`
- 对外查询建议由后端提供：
  - `/v1/blockchain/records`
  - `/v1/blockchain/receipts`

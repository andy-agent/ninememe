# True-Chain ABI Commercial Closure Report (Online v6)

- GeneratedAt: 2026-03-03T13:31:09.998Z
- Target: https://v6.residential-agent.com
- Chain: Ethereum Sepolia (11155111)
- Contract: 0xa9e445287dce9543221bd9c70a4b008502ed4364

## Hard Constraints
### Max Conditions
- 链上合约地址必须为有字节码的合约（非EOA）
- 后端必须使用ABI函数调用（selector可验证）
- 链路环境需具备可用RPC、可签名钱包、测试链余额
- 合约运行态参数需满足提交约束（vaults、minimumStake、proof）
- 前后端/API/链上证据三方一致（records/anchors/receipts + RPC）
- 四轮用户回归与角色商业闭环全通过
- 失败注入路径可降级并留下失败证据

### Before Gap Fill
- old contract address: 0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F
- old address code: 0x
- gap: EOA地址+裸data发送，非ABI合约调用

### Gap Fill Actions
- 后端新增 BLOCKCHAIN_CONTRACT_MODE=diamond_submitBatchWithZK 模式
- 改造为 ABI: getVaults + submitBatchWithZK(message,proof,publicInputs)
- 线上切换 BLOCKCHAIN_CONTRACT_ADDRESS 到 Diamond 合约地址
- 回归脚本新增强校验：to/selector/bytecode/logs

### After Gap Fill
- deployment.contractAddress: 0xa9e445287dce9543221bd9c70a4b008502ed4364
- deployment.chainEnabled: true
- deployment.rpcReachable: true
- selector submitBatchWithZK: 0x197d71e6
- facet submitBatchWithZK: 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7

## T0~T9
- T0: PASS
- T1: PASS
- T2: PASS
- T3: PASS (/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T132607-abi-truechain-online-v6.json)
- T4: PASS
- T5: PASS
- T6: PASS usageNc=1160 settledNc=1160 riskPoolNc=51
- T7: PASS (/Users/cnyirui/git/projects/coin-vpn/doc/reports/t7-failure-injection-20260303T133007Z.json)
- T8: PASS
- T9: PASS (/Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-commercial-closure-20260303T132747-abi-online-commercial-fullscope.json)

## ABI On-Chain Evidence (T3)
| Round | Tx | To | Selector | Receipt | Logs |
|---|---|---|---|---|---|
| free-user-baseline | 0x956d6b1957d79a6c0a3c19b565353063214393981a97b0d0f999e0b4c4013b1c | 0xa9e445287dce9543221bd9c70a4b008502ed4364 | 0x197d71e6 | 0x1 | 2 |
| residential-user | 0xee74fd5ac7957778a811b156aa66ac380f00fa7c2be90015d1f3d4aaf7573e68 | 0xa9e445287dce9543221bd9c70a4b008502ed4364 | 0x197d71e6 | 0x1 | 2 |
| sha-user-fallback-region | 0xd593b33d67f8c2cf8f15bf4cb9718a7f9176de8b55cfb765e92b824fc2a2a7f5 | 0xa9e445287dce9543221bd9c70a4b008502ed4364 | 0x197d71e6 | 0x1 | 2 |
| compat-alias-user | 0x02febf448f266b41ff3a7e0b649c15f975309157ee4376ffac674329f49d6006 | 0xa9e445287dce9543221bd9c70a4b008502ed4364 | 0x197d71e6 | 0x1 | 2 |

## Role Commercial Evidence (T9)
| Persona | Session | Tx | Anchor | Selector | Receipt |
|---|---|---|---|---|---|
| free-user | 72c89b89-c3a2-465f-8872-b036ade38d1c | 0x6ba303e659fd9608ad9072263db8b07b97be9fc1855e5150e1e512c5cf901c4a | confirmed | 0x197d71e6 | 0x1 |
| residential-user | 51172f2f-49d9-4de0-a22b-49eafdd60fbb | 0xe55f496b035391ddbe1e7535059c838cd89d4ea15be43a7fc4a813448e8cff9d | confirmed | 0x197d71e6 | 0x1 |
| sha-user | c71aca41-7d4c-40bb-a4ac-2ba5f5b49d63 | 0x42f568c6e5555a4411ffae708eebd0e5269a45be2eaec9dd9d196e75e84627ee | confirmed | 0x197d71e6 | 0x1 |

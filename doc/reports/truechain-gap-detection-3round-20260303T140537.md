# 真实全链路缺失检测（三轮）

- 生成时间: 2026-03-03T14:05:37.870Z
- 结论: ALL_CONDITIONS_MET

## Round 1（初检）
- 输入报告: /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260303T132607-abi-truechain-online-v6.json , /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-commercial-closure-20260303T132747-abi-online-commercial-fullscope.json
- 发现缺口: C06
- Round1已完成目标闭环，但缺少“digest链上绑定”与“首事件topic强校验”的结构化断言字段。

## Round 2（补齐+复跑）
- 在T3/T9脚本新增 CHAIN_EXPECT_FIRST_TOPIC 校验
- 在T3/T9脚本新增 digestLinked 校验（tx.input包含receipt.digest）
- 复跑T3四轮与T9商业闭环
- digestLinkedAll: true
- firstTopicAll: true

## Round 3（终检）
- 在线contractAddress: 0xa9e445287dce9543221bd9c70a4b008502ed4364
- 在线chainId: 11155111
- 合约字节码长度: 526
- facet(submitBatchWithZK): 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7
- T7状态: close=failed, anchor=failed

## 最大化条件矩阵
| ID | Condition | Status |
|---|---|---|
| C01 | 线上链路可用(chainEnabled/rpcReachable/chainId=11155111) | PASS |
| C02 | 线上地址是合约地址(eth_getCode!=0x) | PASS |
| C03 | 后端使用ABI函数调用(selector=0x197d71e6) | PASS |
| C04 | 交易to固定为真实测试网Diamond地址 | PASS |
| C05 | receipt status=0x1且存在合约事件日志 | PASS |
| C06 | 链上input包含audit receipt digest(强绑定) | PASS |
| C07 | 事件首topic固定为BatchSubmitted topic | PASS |
| C08 | T3四轮用户回归全通过 | PASS |
| C09 | T9商业角色闭环(9角色)全通过 | PASS |
| C10 | 财务对账usageNc=settledNc | PASS |
| C11 | 证据三方一致(records/anchors/receipts) | PASS |
| C12 | 异常路径T7失败注入可降级并留痕 | PASS |

- Round3后剩余缺口: 无

# EVM + Solana 双层治理结算体系：4轮缺失检测与回归推演

## Round 1 — 协议面缺失检测（初始基线）

### 检测到的缺失
1. 缺少跨链消息域隔离（Domain Separation），存在跨环境重放风险（主网/测试网、不同合约地址）。
2. 缺少 Solana 最终性策略（finalized/confirmed 的可接受边界）定义。
3. Challenge Bond 未定义极端情况下的上限，可能因 batch_value 异常导致挑战门槛失衡。
4. 3/5 签名门限未绑定 stake 权重变化，验证者替换后可能出现“历史签名集合与当前集合不一致”。
5. 跨链消息仅定义 payload_hash，未定义 payload schema 版本号，后续升级兼容性不足。

### 补齐方案
1. 增加 `domainSeparator = keccak256(chainId, contractAddress, peerChainId, version)`。
2. Solana 结算执行前新增 `min_finality_slot_delta` 配置，默认 >= 32 slot。
3. Challenge Bond 使用 `clamp(max(10 ETH, batchValue*10%), floor=10 ETH, ceil=500 ETH)`。
4. 消息头补充 `validator_set_epoch`，验证签名时必须与该 epoch 匹配。
5. payload 加入 `version` 与 `payload_type` 字段，按版本路由解码。

### 回归推演
- 场景 A：攻击者拿测试网消息在主网重放 -> 因 domainSeparator 不一致被拒绝。
- 场景 B：Solana 短分叉恢复后旧证明提交 -> 因 finality slot delta 不满足被拒绝。
- 场景 C：异常大额批次导致挑战成本过高 -> 因 bond ceiling 限制可维持可挑战性。

### 新风险
- 引入 epoch/version 字段后，消息字节布局升级成本变高，需要明确兼容分支。

---

## Round 2 — 经济与激励缺失检测（基于 Round 1 补齐后）

### 检测到的缺失
1. 仅约束 relayer Minimum Stake=50 ETH，但没有 slash 梯度（轻微违规 vs 恶意违规）。
2. Forced Inclusion Delay = 600 秒未定义“触发主体”和“优先级抢占规则”。
3. 没有定义挑战成功后 bounty 分配比例，挑战激励可能不足。
4. 没有消息过期策略（TTL），故障恢复后可能堆积旧消息。

### 补齐方案
1. 定义分层罚没：
   - 轻微违规（超时/离线）：0.5% stake；
   - 提交错误 state root：5% stake；
   - 伪造签名或双花证据：20% + 冻结资格。
2. Forced Inclusion 由 `anyone` 触发，按 `messageNonce` FIFO 强制入队。
3. 挑战成功分配：`70%` 给 challenger，`20%` 入 risk pool，`10%` 归协议金库。
4. 消息 TTL 设为 `24h`，超时消息可退款并写入补偿队列。

### 回归推演
- 场景 D：节点离线但非恶意 -> 低比例罚没，避免过度惩罚。
- 场景 E：错误批次被挑战成功 -> bounty 足够覆盖监控成本，提升博弈健康度。
- 场景 F：链路中断后消息堆积 -> TTL+补偿队列防止死锁和无限重试。

### 新风险
- 罚没规则复杂化会增加治理参数误配概率，需要参数治理白名单和 timelock。

---

## Round 3 — 安全工程缺失检测（基于 Round 2 补齐后）

### 检测到的缺失
1. 未明确升级安全窗口，diamondCut 可被“瞬时升级-作恶-回滚”利用。
2. 未要求每次升级附带 storage-layout diff，存在存储槽污染风险。
3. 紧急暂停仅有 pause/resume，缺少“只读模式（read-only safe mode）”。
4. Solana CPI 调用失败重试策略缺失，可能出现部分结算状态漂移。
5. 对 The Graph 7 年追溯目标未定义事件 schema 版本策略。

### 补齐方案
1. 增加升级 timelock（建议 1 小时），紧急升级仅允许 Guardian 多签并要求事后审计记录。
2. 每次 diamondCut 前必须提交 `storageLayoutHashBefore/After` 事件与离线报告。
3. 增加 safe mode：禁止状态写入，只允许查询和证据导出。
4. CPI 失败进入 retry queue（最多 N 次），超过阈值进入人工处理。
5. 事件中加入 `schemaVersion`，索引器按版本解析。

### 回归推演
- 场景 G：管理员私钥泄露后尝试快速恶意升级 -> timelock + guardian veto 降低损失窗口。
- 场景 H：升级后存储错位 -> layout hash 对比提前阻断。
- 场景 I：Solana CPI 间歇失败 -> retry queue 防止 silent failure。

### 新风险
- timelock 会降低热修复速度，需要 EmergencyFacet 预定义最小安全可用补丁集。

---

## Round 4 — 运维与可恢复性缺失检测（最终闭环）

### 检测到的缺失
1. 缺少跨链时钟漂移容忍区间定义，可能导致 timestamp 判定误伤。
2. 缺少 Gas 飙升场景下的费用保护策略（1000 gwei）。
3. 缺少 Solana 中断 30 分钟恢复后的自动重放队列节流策略。
4. 缺少审计证据归档策略（证明、日志、挑战材料）。

### 补齐方案
1. timestamp 校验窗口定义为 `[-120s, +900s]`。
2. EVM 侧引入 `maxExecutionGasPrice` 与可治理上限，超过阈值仅入队不执行。
3. Solana 恢复后按批次指数退避重放：1s/2s/4s/...，并限制单轮最大 50 条。
4. 审计证据存档：`proof blob + tx hash + signer bitmap + event index`，最少保存 7 年。

### 回归推演
- 场景 J：EVM Gas 瞬时 1000 gwei -> 消息进入待处理队列，价格回落后补执行，不丢消息。
- 场景 K：Solana 停摆 30 分钟恢复 -> 队列节流重放，状态最终一致。
- 场景 L：争议审计追责 -> 完整证据链可回放。

### 最终残余风险与接受策略
1. BLS 验证器实现复杂度高，短期采用“可替换验证器接口 + 审计前冻结版本”。
2. ZK proving latency 与硬件依赖强，需预留 proving service 冗余节点。
3. 跨链桥系统不可避免地存在可用性与安全性的张力，默认优先安全（可暂停）而非持续可写。

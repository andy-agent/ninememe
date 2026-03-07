# Ops Runbook

## 1. 部署前准备
1. 生成 5 组 relayer 密钥（EVM/Solana 各 5 组）。
2. 预置 CREATE2 salt：`CROSSGOVER_v1_2024`。
3. 预备初始质押与 Gas 预算（>=100 ETH）。

## 2. EVM 部署步骤
1. 部署 `DiamondCutFacet`。
2. 部署 `Diamond(owner, diamondCutFacet)`。
3. 部署 `BridgeCoreFacet`、`GovernanceFacet`、`EmergencyFacet`。
4. 执行 `diamondCut` 添加 facet。
5. 调用 `initializeGovernance`：
   - relayers[5]
   - threshold=3
   - challengeWindow=14400
   - forcedInclusionDelay=600
   - baseBond=10 ETH
   - minStake=50 ETH

## 3. Solana 部署步骤
1. `anchor build`
2. `solana program deploy`（固定 program id）
3. 执行 `initialize_bridge` 初始化 PDA：
   - `BridgeConfig`
   - `MessageQueue`
   - `Stakes`

## 4. 链路连接
1. EVM 调用 `setPeerChain(solana_chain_id, solana_program_id)`。
2. Solana `initialize_bridge` 写入 EVM 合约地址。
3. 发送烟雾消息（0.001 ETH）验证双向路径。

## 5. 故障处置
### 5.1 紧急暂停
- 条件：发现签名异常、状态不一致、连续回滚。
- 动作：`emergency_pause(true)`（3/5 guardian）。
- 恢复：确认根因修复后 `emergency_pause(false)`。

### 5.2 Gas 突增到 1000 gwei
- 设置执行价格上限，消息只入队不执行。
- 监控回落后批处理重放。

### 5.3 Solana 中断 30 分钟
- 恢复后按批次节流重放（每轮 <=50 条）。
- 对比 last_settled_nonce 与 EVM processedNonces 断点续跑。

## 6. 升级流程
1. 生成升级包 + storage layout diff。
2. 测试网演练（含回滚）。
3. 多签审批后执行 `diamondCut`。
4. 执行回归：攻击脚本 + 正常流程 + 升级持久性。

## 7. 监控指标
- Message queue length
- Nonce gap rate
- Challenge success ratio
- Pause frequency
- Settlement latency p95

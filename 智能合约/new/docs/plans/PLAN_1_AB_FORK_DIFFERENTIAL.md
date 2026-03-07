# Plan 1 — A/B 测试（Fork Differential）

## 角色状态
- Active Role: Architect
- Transition: BL-ARCH-APPROVED
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 摘要
1. 目标：对 A/B 部署执行可复现 fork 差分测试，输出最小攻击路径与风险差异结论。
2. 范围：selector 路由、owner/controller、pause、vault、verifier 绑定、diamondCut auth、关键攻击与不变量。
3. 约束：全部结果必须有证据（命令、chainId/block、trace、event、slot、tx/完整 trace）。
4. 深度扩展：纳入 `DEEP_DIVER_340_TO_500_FACETS` 的可执行代理项（时序压力、行为对抗、治理失败模式）。

## 公共接口/类型变更
1. `scripts/regression.sh`：
- 增强 A/B target 分支输出：`PASS/FAIL/SKIP` + finding id。
- 强制产出 `selector-routing-diff.json` 与 `diamond-cut-auth.txt`。
2. `script/recon/*.s.sol`：
- 强制输出 `recon-a.json`、`recon-b.json`、`storage-slots.trace.txt`。
3. `REPORT.md`：
- 新增 A vs B 差分矩阵（权限、验证器、经济参数、暂停机制、升级机制）。

## 执行步骤

### Phase 0 Baseline Freeze
- 记录 `baseline_commit_hash`、`fork_block_a`、`fork_block_b`、工具版本。
- 产物：`baseline.json`。

### Phase 1 On-chain Recon（A/B）
- 固定采集：
  - owner / paused / params / vault / verifier / controller。
  - 关键 selector 路由（5 个强制 selector）。
  - facetAddresses + facetFunctionSelectors 全量。
  - storage slots（verifier/controller/pause/obligation）。
- 固定 auth 仿真：
  - A current owner / A legacy owner / random。
  - B owner / random。
- 产物：
  - `recon-a.json`
  - `recon-b.json`
  - `selector-routing-diff.json`
  - `diamond-cut-auth.txt`
  - `storage-slots.trace.txt`

### Phase 2 Fork A 攻击与不变量
- `--fork-url "$TESTNET_RPC_URL" --fork-block-number "$FORK_BLOCK_A"`
- 必跑：
  - upgrade / selector hijack / init delegatecall / replay / pause coverage / vault accounting。
- 产物：`fork-a/*.json` + `fork-a/*.trace.txt`。

### Phase 3 Fork B 攻击与不变量
- `--fork-url "$TESTNET_RPC_URL" --fork-block-number "$FORK_BLOCK_B"`
- 必跑：
  - `NotUpgradeController` gate。
  - verifier + codehash + attester pinning path。
- 产物：`fork-b/*.json` + `fork-b/*.trace.txt`。

### Phase 4 Differential Matrix
- 输出三层对比：
  - A vs B（链上部署差异）
  - Local vs A
  - Local vs B
- 产物：`differential-matrix.json`。

### Phase 5 Regression Gate
- 一键命令：
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh \
  --rpc-url "$TESTNET_RPC_URL" \
  --fork-block-a 10381323 \
  --fork-block-b 10381325 \
  --target all
```
- Gate 标准：关键项全部 PASS；工具缺失仅允许 SKIP。

## 测试场景与验收标准
1. A fork：复现 legacy 风险与当前加固状态。
2. B fork：验证 timelock/controller/verifier pinning。
3. 每条 finding 必须包含：
- 1 行复现命令
- chainId + block
- trace 摘要
- event topic/data
- storage slot（如涉及）
- tx hash（或完整 trace）

## DEEP_DIVER(340-500) 注入点（可执行代理）
1. 时序与行为压力（442.*）：
- 在 finalize/challenge 临界窗口注入高频调用序列，验证状态稳定性。
2. 升级治理风险情景（481.*）：
- 构建最佳/最坏路径差分，量化 B 对 A 的门禁改进幅度。
3. 法规与运维代理约束（421/422/504）：
- 在差分报告中强制输出“链外依赖风险留存项”。

## 固定假设
- `chainId=11155111`
- `FORK_BLOCK_A=10381323`
- `FORK_BLOCK_B=10381325`
- 默认不广播

# Plan 2 — 测试网链上测试（Sepolia On-chain Validation）

## 角色状态
- Active Role: Architect
- Transition: BL-ARCH-APPROVED
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 摘要
1. 目标：在 Sepolia 上完成 A/B 分离的真实链上验证闭环。
2. 策略：A 仅做退役与阻断验证；B 做线上闭环与 pinning 强校验。
3. 输出：链上证据包 + 风险结论 + F-07（审计漂移）状态。

## 公共接口/类型变更
1. `scripts/verify.sh`：
- A 默认阻断（仅 `--allow-legacy-a true` 执行取证）。
- B 强制 pinning：BLS/ZK 地址、codehash、attester。
2. `scripts/regression.sh`：
- 增加 `--target e2e` 时 A/B 分离证据目录输出。
3. `REPORT.md`：
- 写入本次链上 E2E 的 `deploy-or-connect.json`、`progress-audit.json`、`checkpoint-final.md`。

## 执行步骤

### Phase 0 Baseline + Session
- 创建 session 目录：`doc/reports/exploit-lab/<session>/`。
- 记录 `baseline.json`（commit、tool versions、blocks）。

### Phase 1 A 链上阻断验证
- 命令（取证模式）：
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh \
  --mode e2e \
  --expected-contract A \
  --allow-legacy-a true \
  --rpc-url "$TESTNET_RPC_URL" \
  --out "/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/<session>/e2e-a"
```
- 验收：必须产生“阻断/退役”证据，不得作为可用业务路径。

### Phase 2 B 链上闭环验证
- 命令：
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh \
  --mode e2e \
  --expected-contract B \
  --rpc-url "$TESTNET_RPC_URL" \
  --out "/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/<session>/e2e-b"
```
- 验收：
  - selector/mode/address 一致。
  - verifier pinning 全通过（address+codehash+attester）。
  - 输出 checkpoint 与 progress audit。

### Phase 3 链上证据归档
- 产物：
  - `e2e-a/deploy-or-connect.json`
  - `e2e-a/progress-audit.json`
  - `e2e-a/checkpoint-final.md`
  - `e2e-b/deploy-or-connect.json`
  - `e2e-b/progress-audit.json`
  - `e2e-b/checkpoint-final.md`
  - `index.json`

### Phase 4 风险结论
- 输出 A/B/Local 风险级别。
- 明确 F-07 状态：
  - 若 pinning 与运行实现一致且证据完整，可降级为“受控漂移”；
  - 若不一致，保持 OPEN。

## 测试场景与验收标准
1. A：只能通过退役/阻断路径，不得通过业务闭环。
2. B：闭环通过且 pinning 全通过。
3. 每条链上结论必须包含：
- chainId + block
- tx hash（如有）
- call trace 摘要
- event
- slot（如涉及）

## DEEP_DIVER(340-500) 注入点（可执行代理）
1. 合规与法域代理（421-422）：
- 在链上验证报告中强制标注 KYC/AML/OFAC 未实现项为“链外控制风险”。
2. 黑天鹅与灰犀牛情景（481.*）：
- 增加“最坏路径检查单”：RPC 抖动、explorer 不可用、服务回滚。
3. 人因与决策压力（442.*）：
- 保留可复现命令脚本，降低人工临场决策失误。

## 固定假设
- 默认链：Sepolia（11155111）
- 默认不广播
- RPC：`.env.sepolia.verifiers`

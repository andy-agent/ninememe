# Plan 3 — 服务器端-测试网联调测试（Server x Testnet Integration）

## 角色状态
- Active Role: Architect
- Transition: BL-ARCH-APPROVED
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 摘要
1. 目标：把服务器 runtime（systemd/env/signer/api）与测试网 B 闭环打通并可重复验证。
2. 前提：B 为唯一线上闭环目标，A 仅保留退役/阻断验证。
3. 输出：服务器配置快照、联调证据、回滚脚本与风险结论。

## 公共接口/类型变更
1. `scripts/verify.sh`：
- 支持远端服务配置读取与一致性核验（contract/mode/rpc/signer source）。
2. `scripts/regression.sh`：
- 新增 `server-e2e` 目标（调用 `verify.sh --mode full` 产出服务端证据）。
3. 文档：
- 更新 `/Users/cnyirui/git/项目服务器汇总.md` 的 coin-vpn 专章。

## 执行步骤

### Phase 0 Server Baseline Snapshot
- 采集：
  - `systemctl cat token-neutralnet-core.service`
  - `systemctl show token-neutralnet-core.service -p Environment`
  - 当前 active 状态/启动时间/最近重启原因
- 产物：
  - `server-e2e/systemd.cat.txt`
  - `server-e2e/systemd.env.txt`
  - `server-e2e/service.status.txt`

### Phase 1 Runtime Drift Check
- 校验项：
  - `BLOCKCHAIN_MODE`
  - `BLOCKCHAIN_CONTRACT_ADDRESS`
  - `RPC_URL`
  - signer source / key path
  - 目标 API base URL
- 产物：`server-e2e/runtime-drift.json`。

### Phase 2 Server-to-Testnet E2E
- 命令：
```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh \
  --mode full \
  --expected-contract B \
  --rpc-url "$TESTNET_RPC_URL" \
  --out "/Users/cnyirui/git/projects/coin-vpn/doc/reports/exploit-lab/<session>/server-e2e"
```
- 验收：
  - connect/deploy-or-connect/e2e/progress-audit/checkpoint 全链路输出。
  - B pinning 通过。

### Phase 3 A Guard Assertion（Server）
- 验证服务器配置不再指向 A。
- 如检测到 A，自动 FAIL 并产出阻断证据。
- 产物：`server-e2e/a-guard-assertion.json`。

### Phase 4 Rollback Pack
- 形成最小回滚包：
  - 回滚到上一个已知可用 B 配置
  - `systemctl daemon-reload && systemctl restart`
  - 健康检查 API
- 产物：`server-e2e/rollback-pack.md`。

### Phase 5 汇总与归档
- 更新：
  - `/Users/cnyirui/git/项目服务器汇总.md`
  - `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/REPORT.md`
- 产物：`index.json`。

## 测试场景与验收标准
1. 服务状态 `active`，并绑定 B 地址。
2. API 端到端路径通过，A 路径被阻断。
3. 证据齐全：
- remote config snapshot
- verify 结构化 JSON
- progress audit
- checkpoint
- rollback pack

## DEEP_DIVER(340-500) 注入点（可执行代理）
1. 心理与压力决策面（442.*）：
- 强制“脚本化联调步骤 + 自动审计输出”，降低人工误操作。
2. 法律与合规面（421-422）：
- `项目服务器汇总.md` 中单列合规空白项和责任边界。
3. 未来情景面（481.*）：
- 增加“黑天鹅演练条目”：RPC 不可用、签名服务异常、服务降级策略。

## 固定假设
- Server service: `token-neutralnet-core.service`
- 目标部署：B (`0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`)
- 默认不广播链上交易
- 证据统一落地：`doc/reports/exploit-lab/<session>/server-e2e/`

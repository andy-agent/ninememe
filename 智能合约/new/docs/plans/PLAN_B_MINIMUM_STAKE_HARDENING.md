# Plan — B MinimumStake Hardening

## 角色状态
- Active Role: Architect
- Transition: BL-ARCH-APPROVED
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 摘要
1. 目标：将 B 运行态 `minimumStake=0` 收口为生产值，并形成真实可执行 timelock 交易包。
2. 真实路径：不能直接调用 `setParams`，必须走 `UpgradeTimelockMultisig -> diamondCut([], init, calldata)`。
3. 输出：任务板 + init 合约 + 本地/fork 回归 + Sepolia 交易命令包。
4. 当前结论：
   - 生产硬化目标 `50 ether` 已可广播且已在链上验证路径执行过。
   - 为完成公网测试网演练，最终 rehearsal 值调整为 `0.01 ether`，并为 5 个 relayer 补齐了同额 stake。
   - 公网 `verify.sh --mode full` 最终通过。

## Task Board

| ID | Task | Acceptance | Status |
|---|---|---|---|
| MST-001 | 确认 B 当前参数、timelock 阈值、owner 集合 | 链上快照与 owner 来源明确 | DONE |
| MST-002 | 新增 `MinimumStakeHardeningInit` init 合约 | 仅允许 timelock delegatecall，直调失败 | DONE |
| MST-003 | 新增本地 timelock zero-cut upgrade 回归 | 本地 `forge test` 通过 | DONE |
| MST-004 | 新增 fork B timelock hardening 回归 | fork B `forge test` 通过 | DONE |
| MST-005 | 生成 Sepolia 可执行交易包 | `package.json` + `commands.md` 落地 | DONE |
| MST-006 | 门禁改为校验目标值而非仅 `>0` | `release_readiness.sh` 读取目标最小 stake | DONE |
| MST-007 | 同步报告与风险结论 | `REPORT.md` / readiness evidence 更新 | DONE |
| MST-008 | 完成公网测试网广播测试 | `verify.sh --mode full` DoD all passed | DONE |

## 固定参数
- Diamond B: `0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7`
- Timelock B: `0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB`
- Timelock owners: `0x56F7924e04C21ff2f076fA6513809B8979797a2D`, `0xFa35743A97d60352a8d52db8e142fC5eD1E8C73e`, `0x65992E523840bc2DB5a4d30b2568feFAcCF80C65`
- Threshold: `2`
- MinDelay: `60`
- Target minimumStake: `50000000000000000000` (`50 ether`)

## 执行命令
```bash
forge test --match-path /Users/cnyirui/git/projects/coin-vpn/智能合约/new/test/attacks/MinimumStakeHardeningTimelock.t.sol -vv
```

```bash
forge test \
  --fork-url "$TESTNET_RPC_URL" \
  --fork-block-number 10381325 \
  --match-path /Users/cnyirui/git/projects/coin-vpn/智能合约/new/test/attacks/MinimumStakeHardeningTimelock.t.sol \
  --match-test test_fork_b_ \
  -vvvv
```

```bash
bash /Users/cnyirui/git/projects/coin-vpn/scripts/prepare_b_minimum_stake_hardening.sh \
  --rpc-url "$TESTNET_RPC_URL"
```

## 证据
- 交易包：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/package.json`
- 命令包：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/commands.md`
- 本地回归：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/local-regression.log`
- Fork B 回归：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-hardening-20260306T051548Z/fork-b-regression.log`
- 严格门禁：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T051614Z-p1-minstake-check/p1-all/economic-hardening.json`
- 广播汇总：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/minimum-stake-broadcast-20260306T052353Z/broadcast-summary.json`
- 公网验证通过：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260306T054838Z-b-after-testnet-rehearsal-hardening-rerun/progress-audit.json`

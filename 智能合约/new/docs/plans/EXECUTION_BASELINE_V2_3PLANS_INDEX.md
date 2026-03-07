# Coin-VPN Execution Baseline V2 — 3 Plans Index

依据：
- `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/doc/reports/exploit-lab/DEEP_DIVER_340_TO_500_FACETS.md`
- `/Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh`
- `/Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh`
- `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/REPORT.md`

## 角色状态
- Active Role: Architect
- Transition: BL-ARCH-APPROVED
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 三份执行计划

1. A/B 测试计划（Fork + Differential）
- 文件：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_1_AB_FORK_DIFFERENTIAL.md`
- 目标：完成 A/B 差分证据闭环（selector、owner、controller、verifier、pause、vault、关键攻击路径）

2. 测试网链上测试计划（Sepolia On-chain）
- 文件：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_2_TESTNET_ONCHAIN_VALIDATION.md`
- 目标：完成测试网真实链上验证（A 阻断、B 闭环通过、链上证据包完整）

3. 服务器端-测试网联调计划（Server x Testnet E2E）
- 文件：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_3_SERVER_TESTNET_INTEGRATION.md`
- 目标：完成 systemd/runtime/env/signer/API/verify 联调闭环，形成可回滚的运维门禁

## 执行顺序（强制）
1. 先执行 Plan 1（A/B fork 差分基线）
2. 再执行 Plan 2（测试网链上验证）
3. 最后执行 Plan 3（服务器联调）

## 统一证据目录规范
- `doc/reports/exploit-lab/<session>/baseline.json`
- `doc/reports/exploit-lab/<session>/recon-*.json`
- `doc/reports/exploit-lab/<session>/fork-a/*`
- `doc/reports/exploit-lab/<session>/fork-b/*`
- `doc/reports/exploit-lab/<session>/e2e-a/*`
- `doc/reports/exploit-lab/<session>/e2e-b/*`
- `doc/reports/exploit-lab/<session>/server-e2e/*`
- `doc/reports/exploit-lab/<session>/index.json`

## 统一固定假设（不再询问）
1. Chain: Sepolia (`chainId=11155111`)
2. `FORK_BLOCK_A=10381323`
3. `FORK_BLOCK_B=10381325`
4. 默认不广播（除非进入显式广播阶段）
5. RPC 默认读取：`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/.env.sepolia.verifiers`
6. A 策略固定：去业务化 + 链上加固持续验证；B 为唯一线上闭环目标
7. 缺失工具记录 SKIP（不阻断主线结论）

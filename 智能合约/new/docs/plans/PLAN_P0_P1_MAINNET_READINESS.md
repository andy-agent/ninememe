# Coin-VPN Mainnet Readiness Plan（P0/P1）

## 角色状态
- Active Role: Architect
- Transition: HOLD
- Next Role: Developer
- Handoff Signal: `[BL-ARCH-APPROVED] Architecture baseline established`

## 目标
在保持当前 Sepolia + 服务器联调通过的基础上，完成主网上线前的 P0/P1 闭环，输出可复现证据和发布门禁结果。

## 基线与约束
- 当前基线会话：`exploit-lab-v8-20260306T030414Z-3plans-auto`
- 当前结论：
  - A：去业务化 + 加固态
  - B：线上闭环可用
  - F-07：`Closed`（latest readiness run）
- 上线门禁规则：
  - 任一 P0 未完成，禁止进入主网发布窗口
  - P1 可分批上线，但必须有风险接受单与补齐计划

## 工作流总览
1. P0-1 密钥与签名链路安全化  
2. P0-2 治理参数全量上锁  
3. P0-3 F-07 从 Controlled 到 Closed  
4. P0-4 主网级发布演练（同配置/同回滚）  
5. P1-1 经济参数硬化  
6. P1-2 生产可观测性与告警闭环  
7. P1-3 灾备与回滚演练  
8. P1-4 合规与运营控制

## 执行状态更新（2026-03-06）

- 执行会话（最新）：`release-readiness-20260306T032807Z-all-final`
- 证据索引（最新）：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/index.json`

| Gate | Status | 说明 | 证据 |
|---|---|---|---|
| P0-1 | PASS | 服务器运行态已切换到 `ready + remote signer sidecars`；主服务环境已移除 `BLOCKCHAIN_PRIVATE_KEY` 与 `BLOCKCHAIN_DIAMOND_SIGNER_CMD`，并包含 `DIAMOND_SIGNER_URL/TOKEN` 与 `BLOCKCHAIN_TX_SIGNER_URL/TOKEN/ADDRESS`。 | `p0-1/key-signer-hardening.json` + `p0-1/server-policy-check.json` |
| P0-2 | PASS | 治理控制面回归通过；新增 `GovernanceRoleTimelock.t.sol`，将 `grantRole/revokeRole` 对关键角色纳入 `upgradeController` 门禁。 | `p0-2/control-plane-lock-matrix.json` |
| P0-3 | PASS / Closed | B verifier pinning + 独立复审均通过，`F-07` 已关闭。 | `p0-3/f07-signoff.json` + `p0-3/independent-review/independent-review-signoff.json` |
| P0-4 | PASS | 主网级发布演练已完成：mainnet RPC 探针通过、服务器发布回滚演练通过、回滚后 connect 校验通过。 | `p0-4/mainnet-dry-run.md` + `p0-4/rollback-timing.json` |
| P1-1 | FAIL | 经济参数硬化未闭环（链上 `minimumStake=0`），存在 DoS 经济面风险。 | `p1-all/economic-hardening.json` |
| P1-2 | PASS | 生产健康检查与状态接口可用，基础 SLO 检查通过。 | `p1-all/observability-baseline.json` |
| P1-3 | PASS | 灾备回滚演练通过，回滚时间满足 300s SLO。 | `p1-all/dr-rollback-drill.json` |
| P1-4 | FAIL | 合规与运营控制项仍 OPEN，尚未形成正式闭环。 | `p1-all/compliance-controls.json` |

- 运行态补充：
  - 服务器新增并启用 `token-neutralnet-diamond-signer.service` 与 `token-neutralnet-tx-signer.service`。
  - 切换后 B 模式 `verify.sh --mode full` 通过：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/verify/20260306T022438Z-b-after-sidecar-fix-rerun2/deploy-or-connect.json`。
  - 最新自动闭环会话：`/Users/cnyirui/git/projects/coin-vpn/doc/reports/release-readiness/release-readiness-20260306T032807Z-all-final/index.json`。

## P0 详细计划

### P0-1 密钥与签名链路安全化（阻断项）
#### 目标
移除服务器明文私钥与本地 signer 命令，切换到 KMS/HSM/MPC 签名服务。

#### 实施项
1. 设计签名抽象层（Signer Provider Interface）：local signer / remote signer / KMS signer 统一接口。  
2. 服务端配置改造：废弃 `BLOCKCHAIN_PRIVATE_KEY` 与本地 signer 命令路径，改为 signer endpoint + mTLS/token。  
3. KMS/HSM/MPC 接入：实现签名请求、限流、重试、熔断、降级策略。  
4. 最小权限策略：签名服务仅允许指定 domain/chainId/selector 组合。  
5. 密钥轮换演练：生成轮换记录，验证旧 key 禁用后业务仍可闭环。

#### 验收门禁
- 服务器环境中无明文私钥。  
- 签名服务策略限制生效（非法 digest/domain 必拒绝）。  
- 轮换演练通过且证据完整。

#### 产物
- `doc/reports/release-readiness/<session>/p0-1/key-signer-hardening.json`  
- `doc/reports/release-readiness/<session>/p0-1/key-rotation-drill.md`  
- `doc/reports/release-readiness/<session>/p0-1/server-env-sanitized.txt`

---

### P0-2 治理参数全量上锁（阻断项）
#### 目标
将 `setParams`、`setRelayers` 及同类关键控制面纳入 timelock/multisig，避免非升级路径绕过。

#### 实施项
1. 控制面枚举：导出所有“改变安全边界”的函数清单。  
2. 合约改造：关键治理函数仅允许 `upgradeController/timelock` 调用。  
3. 迁移脚本：部署升级包并执行 timelock 提案链路（propose/approve/execute）。  
4. 回归测试：新增 bypass 攻击测试 + fork A/B 差分回归。

#### 验收门禁
- 所有关键控制面都受 timelock/multisig 约束。  
- 非 timelock 调用全部失败。  
- 提案流程最小延迟与阈值在链上生效。

#### 产物
- `doc/reports/release-readiness/<session>/p0-2/control-plane-lock-matrix.json`  
- `doc/reports/release-readiness/<session>/p0-2/timelock-execution-trace.txt`

---

### P0-3 F-07 关闭（阻断项）
#### 目标
对新 BLS verifier + signer 输入链路做独立复审，完成签字封版，将 F-07 从 Controlled 变为 Closed。

#### 实施项
1. 形成独立复审包：代码/字节码/codehash/attester/domain 绑定说明。  
2. 复验测试集：正向 + 反向 + 边界（签名长度、bitmap、domain separation、replay）。  
3. 第三方或独立 reviewer 审签：输出审签意见和残余风险。  
4. 固化 pinning 清单：地址、codehash、attester、版本号。

#### 验收门禁
- `verifier-pinning.json` 全项稳定通过。  
- 独立复审结论为可接受且有签字记录。  
- F-07 状态更新为 `Closed`。

#### 产物
- `doc/reports/release-readiness/<session>/p0-3/f07-closure-report.md`  
- `doc/reports/release-readiness/<session>/p0-3/f07-signoff.json`

---

### P0-4 主网级发布演练（阻断项）
#### 目标
完成“同配置、同回滚、同流程”的 dry-run 与发布窗口演练。

#### 实施项
1. 生成发布 Runbook（切换、验证、回滚、告警升级）。  
2. 演练执行：预检查、发布、健康检查、异常注入、回滚恢复。  
3. 回滚时间目标：5 分钟内恢复到已知可用配置。  
4. 形成发布窗口 checklist（T-24h/T-1h/T+1h）。

#### 验收门禁
- dry-run 全流程 PASS。  
- 回滚 <5 分钟。  
- 演练证据齐全且可复跑。

#### 产物
- `doc/reports/release-readiness/<session>/p0-4/mainnet-dry-run.md`  
- `doc/reports/release-readiness/<session>/p0-4/rollback-timing.json`

## P1 详细计划

### P1-1 经济参数硬化
1. 固化 `minimumStake/challengeWindow/threshold` 生产参数。  
2. 形成参数变更治理模板与风险评估。  
3. 通过经济仿真输出 DoS 成本曲线。

### P1-2 生产可观测性与告警闭环
1. 定义 SLO：链上成功率、签名成功率、确认延迟、失败率。  
2. 接入告警：RPC 抖动、签名失败、链上 anchor 失败、重试风暴。  
3. 建立值班与升级路径（on-call runbook）。

### P1-3 灾备与回滚演练
1. 制定单机故障、RPC 故障、签名服务故障演练脚本。  
2. 每次演练输出恢复时间与损失面。  
3. 达成 5 分钟恢复目标。

### P1-4 合规与运营控制
1. 输出 KYC/AML/制裁名单控制点与责任边界。  
2. 规范日志留存、证据留存、事故通报。  
3. 形成法务条款与上线合规检查单。

## 执行顺序与里程碑
1. M1（P0-1 完成）：密钥与签名链路去明文。  
2. M2（P0-2 完成）：治理控制面全量上锁。  
3. M3（P0-3 完成）：F-07 关闭。  
4. M4（P0-4 完成）：主网级 dry-run + 回滚演练通过。  
5. M5（P1 完成）：经济、可观测性、灾备、合规闭环。

## 门禁定义（Release Gate）
- Gate-P0-1：key/signer hardening = PASS  
- Gate-P0-2：control-plane lock = PASS  
- Gate-P0-3：F-07 closure = PASS  
- Gate-P0-4：mainnet dry-run = PASS  
- Gate-P1：四个 P1 子项至少达到“已部署 + 已演练 + 有证据”

## 一键执行入口（将新增/增强）
1. `bash /Users/cnyirui/git/projects/coin-vpn/scripts/run_3plans.sh --rpc-url "$TESTNET_RPC_URL"`  
2. `bash /Users/cnyirui/git/projects/coin-vpn/scripts/release_readiness.sh --stage p0-1|p0-2|p0-3|p0-4|p1-all`

## 当前下一步（立即执行）
1. 进入 P1-1：固化生产经济参数并输出 DoS 成本曲线证据。  
2. 进入 P1-2：上线链上/服务端/签名链路 SLO 与告警阈值。  
3. 进入 P1-3：制度化回滚演练并保留周期性证据包。  
4. 进入 P1-4：补齐合规与运营控制清单并落地流程。  

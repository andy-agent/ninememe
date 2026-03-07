# ThreatModel — STRIDE 威胁模型与缓解措施

> 范围：EVM Diamond + BridgeVault + Solana Program + Relayer/Challenger/Prover + 索引/监控  
> 目标：覆盖“资产安全、状态一致性、可用性、可审计性”。

---

## 1. STRIDE 总表（按组件）

### 1.1 EVM Diamond（Facets + AppStorage）

**S — Spoofing（身份冒充）**
- 伪造 relayer 签名/bitmap → 提交假 root  
  - 缓解：BLS 3/5 阈值验签；bitmap 与 relayerSetId 绑定；域分离
- 冒充 ADMIN/GUARDIAN 调用升级/暂停  
  - 缓解：AccessControl（AppStorage）；建议多签/Timelock 持有 ADMIN

**T — Tampering（篡改）**
- 升级 facet 替换逻辑盗取 vault  
  - 缓解：diamondCut 仅 ADMIN；建议两阶段升级；pause 可阻断 payout
- 篡改参数（challengeWindow=0 等）  
  - 缓解：参数 setter 强制范围；变更 emit 事件；重大参数变更走 timelock

**R — Repudiation（抵赖）**
- relayer 抵赖其签名参与  
  - 缓解：事件记录 bitmap + signature digest；链上可追溯

**I — Information Disclosure（信息泄露）**
- proposal/claim 暴露隐私 payload  
  - 缓解：链上只存 `payload_hash`；敏感明文留链下

**D — Denial of Service（拒绝服务）**
- 恶意 challenger spam challenge  
  - 缓解：challengeBond 押注；无效挑战有成本
- 恶意 recipient 消耗 gas 使 claim 卡死  
  - 缓解：vault payout gas 限制 100k；失败回滚可重试

**E — Elevation of Privilege（权限提升）**
- facet storage collision 导致权限变量被覆盖  
  - 缓解：禁止 facets 状态变量；统一 AppStorage；审计 storage slot 常量

---

### 1.2 BridgeVault（用户资金隔离）

**S**
- 非 diamond 调用 payout  
  - 缓解：onlyDiamond 修饰

**T**
- 通过升级改变 vault 控制权  
  - 缓解：vault 内 diamond 地址不可变；vault 不提供 owner setter

**D**
- vault 余额被恶意 drain  
  - 缓解：payout 仅按已 finalize root 的 merkle claim；nonceUsed 防重放；暂停可阻断

---

### 1.3 Solana Program（Anchor）

**S**
- 伪造 EVM 签名 → 伪造 message  
  - 缓解：BLS 3/5；固定 message 长度；域分离；校验 source/dest chain

**T**
- 传入错误账户替换 PDA（account substitution）  
  - 缓解：所有关键账户均 PDA + seeds 校验；Anchor `#[account(seeds=..., bump)]`

**R**
- 结算执行/暂停的责任抵赖  
  - 缓解：Program event 记录 nonce、digest、执行 slot；多签账户记录签名人

**D**
- 垃圾 message 使 program 计算爆炸  
  - 缓解：长度检查；拒绝过大 proof；必要时 request compute budget（客户端）；对 queue 满溢返回错误

**E**
- emergency_pause 被绕过（单签执行）  
  - 缓解：guardian set 固定 5；阈值>=3；必须校验 signer & 去重

---

## 2. 关键攻击路径（Kill Chain）与防守点

### 2.1 重入盗取（EVM claim → recipient 回调重入）

- 攻击：recipient 合约在 receive/fallback 中重入 claim，尝试重复提款
- 防守：
  - Checks-Effects-Interactions
  - `nonceUsed` 在外部调用前标记
  - `nonReentrant` guard
  - vault payout gas 限制

### 2.2 假 root 提案（relayer 作恶）

- 攻击：恶意 relayer 提交假 root 以盗取 vault
- 防守：
  - 阈值 3/5（1 个作恶不够）
  - 被 challenge 必须提交 Groth16 proof，否则 slash + bond 赔付
  - proposalBond 足够大（与 batch_value 挂钩）

### 2.3 升级劫持（diamondCut）

- 攻击：管理员密钥泄露后替换 facet
- 防守：
  - ADMIN 由多签/Timelock 持有
  - 两阶段升级 + 监控（OpsRunbook）
  - emergency pause 一键熔断 payout

### 2.4 Solana 账户替换

- 攻击：传入非 PDA 的 config/message 账户骗过校验
- 防守：
  - seeds + bump 强制
  - message PDA 以 nonce 派生，天然防重放

---

## 3. 残余风险与接受条件

- 密码学 verifier 实现风险（BLS/Groth16）：必须进行单独审计与 test vectors 校验  
- 跨链 finality 风险：必须有“slot/confirmations”策略与监控告警  
- 运维风险：必须有密钥轮换与应急流程（见 `OpsRunbook.md`）

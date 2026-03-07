# NeutralNet 跨主权智能体网络深度研究与工程交付版

## 执行摘要

本报告基于你提供的 `gpt-v17.md / gpt-v18.md / gpt-v19.md`（以及补充材料 `gpt-V16.md / gpt-pro-V16.md / kimi-v18.md / kimi-v19.md / gemini-v16~v19.md / NeutralNet_商业规划书_V5.docx`）进行“批判性（红队）”深度研究，输出两类可直接交付工程与融资的结果：一份“定盘版商业计划书”和一份“系统设计与开发规格说明（可交付给研发团队）”。（本地文件已提供；目标市场、预算上限、团队能力画像等若未在文档中明确，会在本文标为“未指定”，并给出可替代情景。）

结论高度凝练如下：

第一，`gpt-v17~v19` 的核心升级路线是正确的：把“AI 主权碎片化（注册/支付/网络/风控）”从抽象叙事落到可产品化的“主权托管代理（SHA）+ 分级路由 + 经济握手 + 风险池”闭环，并主动放弃“靠 SNI 嗅探分流”的思路，转为“客户端/SDK 显式分级路由”，这一点与 TLS SNI 原本是明文扩展、而 ECH 正在把包括 SNI 在内的 ClientHello 元数据加密的趋势一致（因此“猜域名分流”会越来越不稳）。citeturn1search0turn2search1turn2search4turn0search1

第二，最大的不确定性并不在“能不能搭起来”，而在“能否长期合规与可持续运营”。特别是“用人类 Host 托管并对外提供消费级 AI 账号能力”的叙事，在许多 AI 厂商的条款/安全政策语境下，很容易落入“账号共享/转租”的高风险区。例如 OpenAI 明确说明账户仅供创建者本人使用、他人应自行注册，这对“以个人订阅账号对外提供能力”的供给模式构成实质性合规与封号风险。citeturn0search6turn0search2  
因此，本报告在不提供任何规避/绕过条款与法律的操作性指导的前提下，将商业与系统设计“重构为合规优先版本”：强调“授权供给”“企业/机构账户”“BYO（Bring-Your-Own）凭证/额度”“区域数据驻留与企业合规（OpenAI API 数据驻留、Azure OpenAI Data Zones 等）”这类可持续路径。citeturn5search4turn5search0

第三，安全与风控方面，文档中“最小必要遥测 + 经济惩罚 + 风险池保险化”的方向是现实主义；原因是住宅网络空间本来就经常被攻击者用于伪装流量，且 IP 声誉体系（如邮件反垃圾 DNSBL）会对恶意/异常行为形成长期影响，所谓“冷却池洗白复活”往往不可靠。citeturn1search2turn1search1  
但这也意味着：**你必须更强地产品化“可验证执行、准入、审计与争议处理”**，否则网络会被黑产“用脚投票”，变成“更难监管的住宅代理市场”。

第四，从投资视角（Seed+/Pre-A）看，你的“价值捕获”需要从“像 SWIFT 的宏大类比”收敛为可尽调的经营指标：供给侧（有效 SHA 数、账号存活分布、申诉恢复时长、退出/淘汰率）× 需求侧（付费席位/调用量/留存）× 风控侧（误杀/漏报、坏账、索赔率）× 是否具备渠道型增长（B2B/B2D 平台集成）。由于全球 AI 支出本身在 2026 年仍处在高增长阶段（Gartner 预测 2026 年 AI 支出达 2.52 万亿美元量级），你叙事中的“基础设施层机会”存在宏观顺风。citeturn4search3turn4search2

---

## 材料范围与关键假设

本次纳入分析的材料分两层：

其一是 `gpt-v17/v18/v19` 方案文本（核心主张：**AI 主权碎片化** → **Sovereign Host Agent（SHA）** → **Relay–Exit 分层与 L0-L2 显式分级路由** → **经济握手抗 Economic DoS** → **Iron Dome 2.0 + 风险池** → **NEUT+NC 双轨经济** → **先 SHA 冷启动再 A2A 市场**）。

其二是补充材料：`NeutralNet_商业规划书_V5.docx`（偏“地下铁路/端口隔离/铁穹五维感知/法律免责”叙事）、`gpt-pro-V16.md`（对 V3/V4/V5 版本的差异地图与批判）、`gemini/kimi` 系列（对“统一口径、端口隔离不足为证、冷却池不可信、使用即挖矿反作弊、POC 指标”等的收敛）。

关键未指定信息（需要在投放/开发前明确）如下，并给出替代情景：

“目标客户与优先市场”在文件中虽有方向（CN/US 双向、Agent/企业），但缺少明确 ICP（Ideal Customer Profile）。本报告给出两种可并行验证的 ICP：  
情景 A（B2B Dev/Agent 平台）：面向“需要多模型编排与跨区资源访问”的 Agent 开发者与工具平台（SDK/网关/计费）。  
情景 B（B2B Enterprise）：面向“跨境运营、需要区域合规数据驻留与供应链式模型采购”的企业（专线、SLA、审计）。这一路径更可控，也更能与“数据驻留/企业合规”对齐。citeturn5search4turn5search0

“预算与融资”在多份文本中出现 Seed+ 约 $3M，但缺少 burn 与 runway 约束（例如 18 个月还是 24 个月）。本文将以“18 个月 runway、核心团队 8–12 人、先自营供给再开放市场”为默认估算，并在财务预测里标注假设。

“团队能力画像”未指定。由于系统同时包含网络数据面、结算计费、风控与（可能的）链上/质押模块，建议至少具备：网络/边缘工程、支付计费、反滥用与安全、SRE/平台工程、产品增长与 BD。该缺口会显著影响路线图可信度（投资人会把它当作 execution risk）。

---

## 批判性评估与改进建议

下面以 `gpt-v17~v19` 的“模块化叙事”作为分析单位，每个模块都给出：**点（正确/不对/可提升）→ 原因 → 改进建议（含为什么这么改）**；同时严格按你要求的“四维视角”：**专业名词 / VC解释 / 普通人理解 / Agent理解（协议级 JSON）** 来叙述。为便于工程落地，本节以表格承载“红队清单”，以段落承载“四维解释”。

### 红队清单总览

| 分类 | 点 | 原因（加载项） | 建议改进（含 rationale） |
|---|---|---|---|
| 正确 | 显式分级路由替代 SNI 嗅探 | SNI 属于 TLS 扩展；ECH 正在加密 ClientHello（含 SNI 等元数据），使“靠域名猜测分流”不稳定且引发隐私争议。citeturn1search0turn2search1turn2search4 | 把 `needs_residential` / `needs_managed_credential` / `needs_data_residency_region` 变成 SDK 强制字段，并纳入审计日志与计费凭据；把“分流依据”从推断变成可验证输入。 |
| 正确 | 经济握手（预付/签名预算/PoW）对抗 Economic DoS | PoW/算力邮票作为 DoS/垃圾请求抬高成本的思路有经典先例（Hashcash）。citeturn2search2 | 将“握手成本”产品化为风险分层：新主体高保证金/低配额；高信誉低保证金/高配额；同时提供企业白名单与可审计的例外策略。 |
| 正确 | 风险池替代“冷却池洗白复活” | IP 声誉在多个生态（如反垃圾 DNSBL）会产生长期影响；住宅代理也常被攻击者用于伪装，污染具有不可逆成分。citeturn1search1turn1search2 | 把“保险化”做成精算问题：明确定义承保范围、免赔额、赔付上限、索赔率与费率联动；把污染资产降级到低风险层而不是“复活承诺”。 |
| 不对 | “消费级订阅账号 → Host 对外提供能力”的合规可持续性被低估 | 多家 AI 服务强调账户仅供创建者使用；账号共享会带来安全与滥用风险、触发风控与封禁。citeturn0search6turn0search2 | 叙事“去账号共享化”：改为“授权供给/企业账户/官方 API / BYO 凭证/额度托管（仅做路由与治理，不转租账户）”；把合规作为产品能力（合同、审计、数据驻留）。citeturn5search4turn5search0 |
| 不对 | “端口隔离 = 强隔离证据/连带责任切割”在尽调口径下不成立 | 端口是逻辑标记，不提供硬件级隔离与责任切割的充分证据；投资人与安全审计会要求更强“可验证执行/审计链”。 | 延续 gpt-v19 的正确口径：端口隔离仅做“风险降低”，真正的证明来自配置签名、规则哈希承诺、抽样探测、审计报表与可追溯会话账本。 |
| 可提升 | SHA 的核心差异化（申诉/恢复）仍不够“产品化/可运营” | “Host 能申诉”若没有 KPI、SLA、冗余策略、失败处理，会变成不可控运营成本。 | 将申诉链路做成“工单系统 + 证据包 + 失败自动切换（多账号/多出口）”；核心 KPI 固化：恢复时长分位数、成功率、失败后的赔付规则。 |
| 可提升 | 市场规模与单位经济仍偏类比叙事 | “像 SWIFT”易被认为夸大；需要可量化 TAM/SAM/SOM 与毛利结构。 | 以 AI 支出与企业合规需求为上位市场，再用“跨区调用/代理执行/多模型编排”定义 SAM；用 seat+usage 的单位经济拆解毛利与获客回收期。citeturn4search3turn4search2 |
| 可提升 | “不看 payload”的前提下，反滥用还需更强“信任最小化” | 住宅代理被攻击者偏好；仅靠连接级信号可能不足。citeturn1search2 | 引入机密计算/可信执行环境：在 Host 侧把敏感凭证与请求处理放入隔离执行环境，并用远程证明降低对 Host 的信任要求。citeturn6search2turn6search9turn6search10 |

### 四维叙事的关键重构建议

**专业名词**：建议把总体系统重新定义为“跨区域代理执行与结算网络（Cross-Region Agent Execution & Settlement Network）”，将 SHA 从“账号托管”升级为“**区域执行者（Regional Executor）+ 授权凭证托管（Authorized Credential Vault）+ 可审计的服务等级协议（Auditable SLA）**”。其中“显式分级路由”是对 ECH 趋势的结构性适配：SNI（server_name）来自 TLS 扩展；而 ECH 正在把 ClientHello（含 SNI/ALPN 等）加密，从而削弱基于明文握手元信息的判别。citeturn1search0turn2search1turn2search4

**VC解释**：投资人在意的不是“你能不能让流量出去”，而是“你能不能把不可控风险变成可定价、可审计、可扩张的供给”。住宅代理与账号能力天然吸引滥用者（Cloudflare 明确讨论过攻击者利用住宅代理规避基于 IP 声誉的检测），因此若你不把“准入、审计、争议、保险化”做成产品能力，你的网络很快会被视为“高合规风险渠道”。citeturn1search2turn1search1  
同时，宏观顺风来自企业 AI 支出扩张（Gartner 预测 2026 年 AI 支出 2.52 万亿美元），但你要把 SOM 收敛到“跨区业务流程里的 AI 调用与代理执行预算”。citeturn4search3  
退出路径更可行的组合是：被云安全/边缘网络/企业 AI 平台收购（因为你解决的是“跨区可用性 + 结算 + 风控 + 审计”）、或成长为垂直基础设施公司；“代币叙事”应当作为可选融资与供给治理工具，而非唯一退出。DePIN 赛道研究也在强调“供给、需求与可持续激励”的闭环重要性。citeturn0search3

**普通人理解**：你原本讲的是“跨国用 AI 很难，所以找当地人当管家”。这很直观，但现实问题是：**管家不能把别人的会员账号随便租给你用**（否则管家自己会被封号、也有隐私风险）。更可持续的做法是：你不让管家“转租账号”，而是让管家变成“**当地合规的代办点/服务商**”：你带着“合法的券/额度/公司合同”来，管家只负责在当地把活儿干完并出具可审计回执，平台负责计费与保险。

**Agent理解（协议级 JSON 概览）**：下节会给出完整 schema 与状态机；这里先给出“合规重构后”的最小关键字段（显式分级 + 授权凭证方式）：

```json
{
  "intent": {
    "needs_regional_execution": true,
    "region": "US|CN|EU",
    "needs_managed_credentials": false,
    "bring_your_own_credential_ref": "cred://org/xxx/provider/openai-api-key",
    "needs_audit_receipt": true,
    "tier": "L0|L1|L2"
  },
  "risk_controls": {
    "prepay_credit": "NC",
    "budget_signature": "ed25519",
    "kyc_level": "none|lite|org",
    "abuse_policy": "deny_scams|deny_spam|deny_intrusion"
  }
}
```

---

## 商业计划书定盘版

本节给出一份“形式完整、可以直接投递 VC/并可交付工程落地”的商业计划书（吸收 gpt-v19 的收敛结构，同时对“合规可持续性”做关键重构）。其中的“法律/伦理”部分不会按你要求忽略；相反，它会被明确标为**第一性商业风险**（因为它会直接影响供给寿命、渠道合作与退出可行性）。citeturn0search6turn0search2

**项目名称**：NeutralNet  
**一句话**：NeutralNet 是“跨区域代理执行与结算网络”，通过“显式分级路由 + 授权供给的区域执行者（SHA）+ 经济握手 + 风险池/审计”让企业与 Agent 在多主权区可用、可计费、可审计地调用 AI 与数据能力。

**执行摘要**：  
全球 AI 服务与数据能力被“注册/KYC、支付、网络与风控策略”切割为多个区域孤岛，导致“能用的模型/工具”与“你的业务所在区域”经常不一致。NeutralNet 的切入点是把“跨区域可用性”与“结算/配额治理”做成基础设施层，并以企业合规可接受的方式提供：显式分级路由（适配 ECH 趋势）、经济握手抗滥用（参考 Hashcash 的成本前置思想）、保险化风险池与可验证审计链。citeturn2search1turn2search4turn2search2turn4search3

**产品与服务描述**：  
产品分为三层服务线（与 gpt-v19 的 L0/L1/L2 对齐，但语义从“翻越/绕过”重构为“区域执行等级”）：

L0（Relay-only Secure Tunnel）：提供加密传输、连接复用、限流与预算签名验证；不承诺“区域身份”。（最通用、最低成本）  
L1（Shared Regional Egress）：提供共享的区域出口与合规策略执行（适用公开网页、开放 API 的区域化访问）。  
L2（Dedicated Regional Executor + SLA）：提供“专属执行席位（Seat）+ 可审计回执 + 企业级 SLA + 风险池保险”；可选“凭证托管（Credential Vault）”但必须是授权凭证（例如企业自有 API Key、或经合作伙伴授权的二级分发凭证），不以转租消费级账号为商业前提。  
对需要“最小信任”的客户，提供“机密计算执行选项”：将凭证与敏感请求处理放入可信执行环境（TEE），并通过远程证明输出审计材料，降低 Host/运维人员接触明文的风险。citeturn6search2turn6search9turn6search10

**市场分析**：  
宏观层：AI 正处在高投入与高渗透周期，Gartner 预测 2026 年全球 AI 支出 2.52 万亿美元。citeturn4search3 中国市场侧，产业与治理类报告也强调 AI 对产业升级与安全治理的重要性，企业对“可用性 + 合规”会越来越敏感。citeturn4search2  
中观层（SAM）：跨区域业务（跨境电商、海外营销、跨国研发协作、游戏/内容出海、SaaS 全球化）的 AI 调用与数据抓取预算；以及“多模型编排”导致的多供应商采购与运营成本。  
微观层（SOM）：从“能够量化”的会话席位与调用预算入手：按席位（Seat）与用量（Usage）计费的企业客户，以及 Agent 开发平台（SDK/网关集成）带来的长尾需求。

**竞争格局**：  
你在文档里常对标“住宅代理/DePIN 代理”。建议将竞争拆为三类：

中心化住宅代理（如 Bright Data）：强在规模、合规与企业化控制台，但缺少“可组合的结算/声誉/保险化”与 Agent-native 协议层；其文档也明确住宅网络主要用于“更像真实人类的访问”，这类定位决定其天然被用于“高保护网站访问”，同时也需要强合规策略与 KYC。citeturn3search3turn3search7  
去中心化带宽市场（如 Mysterium、Orchid）：强调“出租闲置资源/去中心化 VPN/纳米支付”。这类网络证明了供给侧存在，但也暴露了滥用治理与合规风险的长期挑战。citeturn3search0turn3search1  
隐私网络（如 Nym mixnet）：强在匿名与抗流量分析，弱在你需要的“企业审计、区域执行、SLA、结算与风控”。citeturn3search2turn3search6  

NeutralNet 的差异化（在合规重构后）应定位为：**“区域执行 + 结算治理 + 审计/保险化”的企业可接受版本**，而不是“更隐蔽的代理”。

**Go-to-Market**：  
先 B2B 后平台化。Phase 1 做“自营 L2 执行席位 + SDK + 计费审计闭环”，用少量区域与少量供应商把 SLO 跑出来；Phase 2 才开放“第三方执行者市场”，但必须带准入（组织认证/KYC/押金/可验证配置）与 SLA 罚则。这样把双边冷启动风险收敛为“先把供给与风控跑通”。住宅代理被攻击者偏好这一事实决定了你必须把“准入与审计”放到冷启动第一天。citeturn1search2

**收入模型**：  
Seat（席位费）+ Usage（用量）+ Take-rate（市场抽成）+ Enterprise Premium（专线/SLA/审计/驻留）。  
结算层：NEUT+NC 的“双轨”可以保留为“高级版治理工具”，但建议让 NC 更像“平台内不可转让预付费信用点（prepaid credits）”，把链上结算作为可选后端（否则会增加合规与财务复杂度）。稳定币的“稳定性与透明度”需要引用权威披露并承认极端情况下存在脱锚风险（例如 USDC 在历史事件中出现过短期脱锚），因此企业会更偏好“法币发票 + 合同 + 预付费余额”。citeturn1search3turn1news53

**财务预测（基于假设的情景模型）**：  
未指定：你的文件里给出 Seed+ $3M，但未给出明确 ARR 目标。以下为“Seat+Usage”三年情景模型（仅示例，用于投后 KPI 与 burn 对齐；单位美元）：

| 年份（示例） | 平均付费席位数 | 席位收入 | 用量收入 | 总收入 |
|---|---:|---:|---:|---:|
| 第一年 | 300 | 432,000 | 216,000 | 648,000 |
| 第二年 | 2,000 | 2,880,000 | 2,160,000 | 5,040,000 |
| 第三年 | 8,000 | 11,520,000 | 11,520,000 | 23,040,000 |

假设说明：席位价 $120/月；用量收入随成熟度上升（$60→$120/月/席位）。Marketplace 模式平台毛利取决于 host 分成与自营比例；自营供给能显著抬高毛利但增加运营与合规责任。建议在 BP 中明确“自营 vs 市场化”收入结构比例，并把风险池当作经营成本而不是利润。

**团队与组织**（未指定 → 建议编制）：  
产品负责人（B2B/SLA/定价）  
网络与边缘工程（Relay/Exit/连接协议）  
计费与结算（NC 账本、发票、对账）  
安全与反滥用（准入、策略、审计、红队）  
SRE/平台（K8s、可观测性、故障演练）  
BD/合作（区域供应商/云/模型服务合作）

**路线图**：用“可尽调 KPI”取代宏大里程碑：

Phase 1（0–6 个月）：自营 L2 可用性闭环（SLO、计费、审计、赔付规则）；  
Phase 2（6–12 个月）：开放执行者市场（准入与可验证执行）；  
Phase 3（12–24 个月）：A2A 能力市场分阶段开放（先可客观验证能力）。

**法律/伦理说明（不可忽略）**：  
把“条款与账户政策风险”写进 BP 的风险章节，并给出产品级对策：不以共享消费级账号为商业前提；对第三方供给做组织认证与合同；对敏感数据提供驻留/加密/TEE；对滥用提供可审计证据链。OpenAI 的账户共享政策等公开文件可作为“为什么必须这么做”的权威引用。citeturn0search6turn0search2turn5search4

---

## 系统设计与开发规格

本节给出“工程可交付”的系统设计：架构、模块、API、数据模型、安全、部署、CI/CD、测试与监控。整体遵循你在 gpt-v18/v19 里强调的“显式分级路由、经济握手、最小必要遥测、可验证执行、风险池保险化”，并补齐企业化必需的“审计、准入、凭证托管与最小信任”。

### 架构总览图（Mermaid）

```mermaid
flowchart LR
  subgraph ClientSide[Client / Agent Side]
    SDK[NeutralNet SDK\n(Explicit Tier + Budget Signature)]
    App[Agent App]
    App --> SDK
  end

  subgraph ControlPlane[Control Plane]
    Dir[Directory & Discovery]
    Policy[Policy Engine\n(KYC/Reputation/Quota Rules)]
    Billing[Billing Ledger\n(NC Offchain Netting)]
    Risk[Risk Pool & Claims]
    Audit[Audit & Receipts]
  end

  subgraph DataPlane[Data Plane]
    Relay[Relay Gateway Cluster\n(mTLS, Rate Limit, Session Multiplex)]
    Exit[Regional Egress Pool\n(L1 Shared / L2 Dedicated)]
    SHA[Regional Executor (SHA)\nProvider Adapters + SLA Agent]
  end

  subgraph Providers[Upstream Providers]
    LLM[LLM / Tool Providers\n(API, regional services)]
    Web[Public Web / SaaS APIs]
  end

  SDK -->|1 Discover/Quote| Dir
  Dir -->|2 Quote + Endpoint Set| SDK
  SDK -->|3 Handshake\nBudget-Signed| Relay
  Relay -->|4 Route per Tier| Exit
  Exit --> SHA
  SHA -->|5 Authorized Calls| LLM
  SHA --> Web

  Relay -->|Telemetry| Policy
  Policy -->|Quota/Enforcement| Relay
  Relay --> Billing
  Billing --> Risk
  SHA --> Audit
  Audit --> Billing
```

### 核心模块划分

数据面（Data Plane）模块：Relay Gateway、Regional Egress（L1/L2）、SHA 执行器。  
控制面（Control Plane）模块：目录发现、策略/配额、计费结算、声誉、风险池理赔、审计回执、运营控制台。  
安全基座：mTLS、节点身份、配置签名、远程证明（可选 TEE）、密钥管理。

在“最小信任”方向上，建议优先支持云上可信执行环境：例如 AWS Nitro Enclaves 可提供隔离执行环境与远程证明文档，使你能向企业客户证明“只有授权代码在 enclave 内处理凭证与敏感请求”，并降低 Host/运维人员接触明文的可能性。citeturn6search2turn6search9  
“可信执行环境（TEE）用于保护使用中的数据”也是 Google Cloud 机密计算给出的定义方式，可作为企业沟通口径。citeturn6search3turn6search10

### 对外 API 设计

对外暴露两类 API：  
一类是 NeutralNet 原生控制 API（发现、报价、会话、计费、审计）。  
一类是 OpenAI-Compatible 或 Provider-Compatible 的能力 API（让开发者迁移成本最低）。

建议最小集合（REST + JSON；必要处可 gRPC）：

`POST /v1/discover`：按 region、tier、能力类型、合规需求返回可用 endpoint 集合与价格曲线。  
`POST /v1/quote`：生成一次性报价与预算签名挑战（风险分层）。  
`POST /v1/sessions`：创建会话（含 tier、region、SLO、预算）。  
`POST /v1/sessions/{id}/handshake`：提交预算签名（与可选 prepay/PoW）、换取短期会话凭证。  
`POST /v1/llm/chat/completions`：能力调用（可兼容 OpenAI 风格）。  
`GET /v1/audit/receipts/{session_id}`：拉取审计回执（包含计费摘要、路由等级、关键 SLO 指标、签名）。  
`POST /v1/claims`：风险池理赔申请与证据上传。  
`POST /v1/disputes`：争议仲裁入口（限定可客观验证项优先）。

### 数据模型（关键表）

不展开 DB 全字段，只给工程骨架（PostgreSQL 为默认；高并发可拆分读写与分区）：

`organizations`：企业主体与 KYC 等级  
`credentials`：授权凭证引用（密文存 KMS/Secrets Manager；引用存 DB）  
`sessions`：tier、region、state、budget、SLO  
`routes`：实际路由选择（relay_id、egress_id、sha_id）  
`usage_events`：用量事件（按分钟/按请求聚合；避免逐笔链上）  
`invoices` / `ledger_entries`：NC 账本与对账  
`reputation_scores`：主体/节点声誉与权重  
`claims`：理赔申请、状态机、证据链  
`audit_receipts`：回执 JSON、签名、哈希承诺（可外部验证）

### 安全、隐私与合规控制（工程化角度）

传输：客户端到 Relay 全链路 mTLS；会话令牌短期有效并绑定 DPoP/设备指纹。  
身份与准入：分级 KYC（none/lite/org），把“能用多少”“需要多少担保”变成策略参数。  
最小必要遥测：只采集连接级与计费级信号（速率、突发、失败率、会话时长、目的 ASN 类别等），避免对 payload 做内容识别，从而减少隐私与合规风险面；同时承认住宅代理易被滥用，需要用准入、保险化与审计来对冲。citeturn1search2turn1search1  
可验证执行：规则集哈希承诺 + 配置签名 + 抽样探测，生成“可审计证据链”，替代“端口隔离即免责”的弱论证。  
凭证安全：优先 TEE 执行选项（Nitro Enclaves / 机密虚机等），用远程证明向控制面/客户证明“凭证只在受信代码内使用”。citeturn6search2turn6search9turn6search10

### 部署、CI/CD、测试与监控

部署建议：  
控制面：Kubernetes（多 AZ）+ PostgreSQL（托管）+ Redis（限流与会话缓存）+ Kafka/NATS（事件流）。  
数据面：Relay Gateway（K8s 或裸金属）+ egress 节点池（按 region）+ SHA 执行器（容器化、带 sidecar 采集与策略执行）。  
可观测性：OpenTelemetry + Prometheus + Grafana + Loki/ELK；SLO（成功率、p95 延迟、计费对账一致性、申诉恢复时长）为一等公民。  
CI/CD：GitHub Actions/GitLab CI；SAST/SCA/容器扫描；IaC（Terraform）；金丝雀发布；回滚自动化。  
测试：协议一致性测试、压测（并发会话、握手退化）、故障演练（节点下线、结算延迟、风控误杀回滚）、安全红队（滥用模拟）。

---

## 附录与可直接粘贴的 gpt-v*.md 增补内容

本节同时满足你对“表格对比”“Mermaid 时间线”“Agent 协议 JSON（schema + endpoints + state transitions）”以及“在 gpt-v*.md 中显式列出 我赞同点/反对点/提升点”等要求。

### 方案选型对比表（技术栈、托管与成本敏感项）

| 维度 | 选项 | 优点 | 风险/代价 | 适用阶段 |
|---|---|---|---|---|
| Control Plane DB | PostgreSQL | 工程成熟、生态强 | 横向扩展需分区/读写分离 | Seed–A 主流 |
| Control Plane DB | CockroachDB | 原生分布式强一致 | 成本与运维复杂度更高 | 多 region 强一致后期 |
| Relay 实现语言 | Go | 网络与并发生态成熟、团队易招 | 极致性能略逊 Rust | MVP 首选 |
| Relay 实现语言 | Rust | 性能与内存安全强 | 招人成本高、迭代慢 | 核心数据面后期 |
| 消息队列 | NATS | 轻量、低延迟 | 持久化语义需设计 | 实时策略事件 |
| 消息队列 | Kafka | 生态完善、可回放 | 运维重 | 计费/审计事件流 |
| 凭证托管 | 云 KMS + TEE | 最小信任、企业友好 | 成本更高、实现复杂 | 企业客户与高端 L2 |
| 凭证托管 | 纯软件密文 | MVP 快 | 信任与内部风险大 | 仅非敏感场景 |

### 路线图（Mermaid Gantt）

```mermaid
gantt
  title NeutralNet Engineering Roadmap (Deliverable-oriented)
  dateFormat  YYYY-MM-DD
  axisFormat  %m/%d

  section Phase 1: Self-operated L2 Closure
  SDK + Explicit Tier Routing           :a1, 2026-02-17, 45d
  Relay Gateway MVP + Budget Signature  :a2, 2026-02-17, 60d
  NC Offchain Ledger + Reconciliation   :a3, 2026-03-01, 75d
  Audit Receipt + Signed Config Proof   :a4, 2026-03-15, 60d
  Risk Pool Rules + Claims Workflow     :a5, 2026-04-01, 75d

  section Phase 2: Open Executor Market (Gated)
  Executor Onboarding + KYC + Stake     :b1, 2026-06-01, 90d
  Verifiable Execution Probes           :b2, 2026-06-15, 90d
  SLA Dashboard + Penalty Automation    :b3, 2026-06-15, 90d

  section Phase 3: A2A Market (Objective-first)
  Objective Capability Marketplace      :c1, 2026-09-15, 120d
  Dispute Arbitration (Objective cases) :c2, 2026-10-15, 120d
```

### Agent 协议级 JSON（schema + endpoints + state machine）

下面给出一份**可直接给 SDK/后端实现**的协议骨架（中立、合规优先，不包含任何规避政策/法律的实现细节）。

```json
{
  "protocol": "neutralnet/1.0",
  "endpoints": {
    "discover": "POST /v1/discover",
    "quote": "POST /v1/quote",
    "create_session": "POST /v1/sessions",
    "handshake": "POST /v1/sessions/{session_id}/handshake",
    "call_llm": "POST /v1/llm/chat/completions",
    "get_receipt": "GET /v1/audit/receipts/{session_id}",
    "settle": "POST /v1/settlements/batches",
    "claim": "POST /v1/claims",
    "dispute": "POST /v1/disputes"
  },
  "schemas": {
    "DiscoverRequest": {
      "org_id": "string",
      "region": "string",
      "tier": "L0|L1|L2",
      "capabilities": ["llm.chat", "web.fetch", "tool.invoke"],
      "compliance": {
        "needs_audit_receipt": "boolean",
        "data_residency": "US|EU|CN|ANY",
        "needs_confidential_execution": "boolean"
      }
    },
    "QuoteResponse": {
      "quote_id": "string",
      "expires_at": "rfc3339",
      "price": { "currency": "NC", "seat_fee_month": "number", "usage_unit_price": "number" },
      "handshake_challenge": {
        "requires_budget_signature": "boolean",
        "min_prepay_nc": "number",
        "pow_difficulty": "integer"
      },
      "candidate_endpoints": [
        { "relay_id": "string", "egress_pool": "string", "executor_id": "string", "slo": { "availability": "number" } }
      ]
    },
    "SessionStateMachine": {
      "states": [
        "NEW",
        "QUOTED",
        "HANDSHAKE_PENDING",
        "ESTABLISHED",
        "RUNNING",
        "SETTLEMENT_PENDING",
        "CLOSED",
        "FAILED"
      ],
      "transitions": [
        { "from": "NEW", "to": "QUOTED", "on": "QUOTE_ACCEPTED" },
        { "from": "QUOTED", "to": "HANDSHAKE_PENDING", "on": "SESSION_CREATED" },
        { "from": "HANDSHAKE_PENDING", "to": "ESTABLISHED", "on": "HANDSHAKE_OK" },
        { "from": "ESTABLISHED", "to": "RUNNING", "on": "FIRST_CALL" },
        { "from": "RUNNING", "to": "SETTLEMENT_PENDING", "on": "BUDGET_EXHAUSTED_OR_END" },
        { "from": "SETTLEMENT_PENDING", "to": "CLOSED", "on": "SETTLED" },
        { "from": "*", "to": "FAILED", "on": "POLICY_VIOLATION_OR_TECH_FAILURE" }
      ]
    }
  }
}
```

### 可直接粘贴进 gpt-v*.md 的显式分析段落

> 说明：`gpt-v17/v18/v19` 已包含类似“赞同/反对/提升”章节。为完全满足你对“显式字段名”的要求，下面给出一段可直接追加到任一 `gpt-v*.md` 末尾的标准化版本（字段名固定为：我赞同点、赞同理由、反对点、反对理由、提升点、提升理由）。

```markdown
## 我赞同点
1. 显式分级路由（L0-L2）替代 SNI 推断分流  
2. 经济握手（预付/预算签名/挑战）把成本前置以抗滥用  
3. 风险池保险化替代“冷却池洗白复活”承诺  
4. 最小必要遥测 + 可验证执行（配置签名/规则哈希/抽样探测）

## 赞同理由
- ECH 等技术趋势会削弱基于明文握手元信息（如 SNI）的推断分流稳定性，因此显式路由更可验证、更可审计。  
- 成本前置对抗 Economic DoS 是经典安全经济学思路，可把攻击曲线变成可调参数。  
- IP/账号污染存在不可逆成分，保险化是更诚实的商业可持续方式。  
- “端口隔离”只能降低风险，无法构成强证据；可验证执行链路更符合尽调口径。

## 反对点
1. 以“消费级订阅账号托管并对外提供能力”为规模化供给前提  
2. 将端口隔离包装为责任切割的核心证据  
3. 过度依赖“看不到 payload 仍可全面识别滥用”的叙事

## 反对理由
- 多数 AI 服务对账户使用主体、共享与转授予都有严格政策与风控；该前提会导致供给寿命与渠道合作不可控。  
- 端口是逻辑标记，不是硬隔离，难以通过专业审计与法律风险评估。  
- 住宅网络与代理天然会吸引滥用者，必须以准入、审计与保险化对冲。

## 提升点
1. 将“申诉/恢复”产品化为 SLA + 工单系统 + 失败自动切换  
2. 将“合规可持续”写入商业前提：授权供给 / 企业账户 / BYO 凭证 / 审计回执  
3. 引入可信执行环境（TEE）以降低对 Host 的信任需求  
4. 补齐 POC 指标页：成功率、延迟分位数、对账一致性、索赔率、误杀/漏报区间

## 提升理由
- 申诉是差异化但也是运营黑洞；不产品化就不可扩张。  
- 合规不清会直接击穿供给寿命与融资可行性，应成为护城河而非回避项。  
- TEE 可把“信任人”转为“信任可证明的代码与硬件隔离环境”。  
- 没有可复现 POC 指标，工程与商业都不可尽调。
```


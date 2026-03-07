# NeutralNet Visual Demo (Static)
打开 `index.html` 开始浏览（融资级视觉叙事 Landing）。

## 目标
- 用“叙事型 Landing + 可操作 Console”呈现复杂基础设施
- 提供可复用 Design System（色彩/排版/组件）
- 所有页面为静态 HTML/CSS/JS（可直接部署到 CDN）

## 页面
- index.html：首页（叙事 + 动效）
- architecture.html：架构可视化说明
- tokenomics.html：NEUT/NC 与风险池/结算
- security.html：安全与合规
- console.html：控制台 Demo（信息结构示范）
- components.html：组件库（Design System）
- docs.html：开发者文档信息架构
- status.html：系统状态
- kyc.html：KYC 流程示例
- legal.html：条款与隐私集合
- data_request.html：数据导出/删除
- reports.html：报表导出
- offchain.html：链下账本
- about.html / contact.html：品牌与联系
- bug_bounty.html：漏洞赏金

## 文件
- style.css：Design System & 组件样式
- app.js：动效（reveal + hero canvas）
- assets/placeholder.svg：占位图

## 登录与控制台
- 访问 `login.html` 登录（静态 Demo，会写入 localStorage）。
- 登录后可访问 `console.html` 与 `api_keys.html`（页面带 data-auth=1，会自动跳转到登录）。


## 新增：Narrative‑Driven 结构
- 叙事首页：`index.html`（Apple 式一屏一章节 + Sticky Diagram + 滚动触发结构动画）
- Host 经济：`host.html`
- 控制台（多页面）：
  - `console.html` 概览
  - `endpoints.html` / `endpoint_detail.html`
  - `sessions.html` / `session_trace.html`
  - `billing.html` / `invoice_detail.html`
  - `events.html` / `event_rca.html`
  - `rbac.html` / `audit_logs.html`
- 多语言：
  - 中文：根目录页面
  - English：`/en/*`（包含叙事首页、Host、登录、控制台核心多页面）


## V4（强化叙事动效 + 控制台 IA 深度）
- 叙事动效：首页 Sticky Canvas（8 章场景）+ 章节进度 Rail + 章节聚焦高亮
- 控制台 IA：新增 Protocol Ops 12 个页面（Host Portal / Risk Pool / Netting / Treasury / Policy Studio / Evidence Vault / Disputes / Agents / Integrations / Webhooks / Notifications / Projects）
- 多语言：EN 同步新增以上控制台页面与导航


## V5（叙事动效极致版）
- Apple 式章节过场：章节切换触发 Cinematic Curtain
- 伪 3D 架构分层切面：Depth / Slice / Perspective 可调
- 可交互参数：Relay‑Exit Latency Profile；Handshake Budget/Stake → risk/price；Risk Pool Curve → health/cap

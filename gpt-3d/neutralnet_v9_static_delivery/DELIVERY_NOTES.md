# NeutralNet V9 静态交付包说明（基于你提供的 kimi-web-3d 版本重构）

本交付包面向“直接上线”的静态部署需求：开箱即用，无需构建/打包工具即可部署到任意静态托管（Nginx、Netlify、Cloudflare Pages、Vercel Static、对象存储 + CDN 等）。

同时保留了你提供的 Vite/React 源码版本（`/source_app`）和完整策略文档（`/strategy_docs`），便于后续二次开发与产品迭代。

---

## 交付物目录结构

- `index.html`：Landing（中文，含电影级 3D + 参数系统 + 8 章叙事）
- `en/index.html`：Landing（英文，含电影级 3D + 参数系统 + 8 章叙事）
- `architecture/`、`host/`、`tokenomics/`、`security/`、`docs/`：主站核心路由（目录式 index.html）
- `dashboard/`：System Console（目录式 IA）
  - `dashboard/index.html`：Console Overview
  - `dashboard/projects/`：Projects & Environments
  - `dashboard/endpoints/`、`dashboard/sessions/`、`dashboard/policy-studio/`、`dashboard/evidence-vault/`
  - `dashboard/incidents/`、`dashboard/risk-pool/`、`dashboard/settlements/`、`dashboard/ledger/`
  - `dashboard/billing/`、`dashboard/rbac/`、`dashboard/integrations/`、`dashboard/agents/`
  - `dashboard/host-portal/` 等
- `assets/`：图片等静态资源
- `style.css` / `mobile.css`：全站样式（原版基础上扩展）
- `v9.css`：V9 cinematic 层（Stage + 参数面板 + chapter 参数控件）
- `app.js`：全站交互脚本（原版）
- `v9_cinematic.js`：V9 电影级 3D 舞台 + 参数系统（新增）
- `strategy_docs/`：01–09 全套说明文档（你要求的交付文档）
- `source_app/`：你提供的 Vite/React 源码版本（原样保留，便于后续重构/再构建）

---

## 核心“要求”对齐点

### 1) 路由结构（目录式静态路由）
已按要求提供以下主路由目录页（无需 SPA rewrite）：

- `/` → `index.html`
- `/architecture/` → `architecture/index.html`
- `/host/` → `host/index.html`
- `/tokenomics/` → `tokenomics/index.html`
- `/security/` → `security/index.html`
- `/docs/` → `docs/index.html`
- `/dashboard/` → `dashboard/index.html`

> 说明：为兼容旧链接，根目录仍保留 `.html` 平铺页；但主导航与 Landing 的 Console 跳转均指向目录式路由。

### 2) 电影级 3D Landing（V9）
Landing 顶部 Hero 区域新增 “Cinematic Stage（3D + Post FX）”：

- ACES Filmic tone mapping（Filmic HDR 风格）
- Bloom（克制的冷色辉光）
- Depth of Field（非移动端启用）
- SSAO（非移动端启用）
- 轻微 RGB Shift（Chromatic aberration，非移动端启用）
- 软阴影 + 接触阴影（ShadowMaterial）

并支持 8 章叙事滚动触发的形态变换（碎片球 → 聚合簇 → 分层 → 雷达环 → 握手梁 → 双轨道 → 风险壳 → A2A 云图），相机语言与节奏会随章节变化。

### 3) 参数系统（不是玩具）
Hero 右侧为“系统参数（可解释）”面板，包含核心变量：

- Stake（NEUT）
- Budget（NC）
- Latency profile（0–1）
- Pool health（0.3–1）
- Deductible（免赔线）
- Risk score（推导值）

参数会实时影响：
- 3D Stage（连线强度、湍流/风险噪声、握手梁强度、雷达扫掠、风险壳“裂纹”）
- 2D 图表（结算脉冲、赔付曲线、P95 分布）

同时，每一章叙事区块都注入了“章节参数控件 + 解释 + 直达 Console 模块”按钮，实现 **叙事 → 机制 → 操作台** 的闭环。

### 4) Console（生产级 IA）
按要求给出 Console 模块目录路由（`/dashboard/.../`），并与 Landing 章节映射：
- Sovereignty → Projects
- SHA → Host Portal
- Relay‑Exit → Sessions
- Iron Dome → Incidents
- Economic Handshake → Settlements / Netting
- Tokenomics → Billing
- Risk Pool → Risk Pool
- A2A → Agents

---

## 本地预览（强烈建议）

由于使用了 ES 资源与目录路由，请不要用 `file://` 直接打开。

在交付包根目录运行：

```bash
python3 -m http.server 8080
```

浏览器打开：

- http://localhost:8080/ （中文 Landing）
- http://localhost:8080/en/ （英文 Landing）
- http://localhost:8080/dashboard/ （Console）

---

## 静态部署方式

### A) 直接上传到静态托管（推荐）
把整个目录上传即可（保持目录结构不变）。

适用：Netlify / Cloudflare Pages / Vercel Static / OSS+CDN 等。

### B) Nginx（示例）
将本目录作为站点根目录：

```nginx
server {
  listen 80;
  server_name example.com;
  root /var/www/neutralnet_v9;
  index index.html;

  location / {
    try_files $uri $uri/ =404;
  }
}
```

---

## 关于 Three.js 依赖（重要）

V9 电影级 Stage 依赖 Three.js 与 examples 的 postprocessing 脚本，当前以 CDN 形式加载（jsDelivr）。

如果你的部署环境禁止外网 CDN：
1) 将对应 js 文件下载到本地（例如放到 `vendor/three/`）
2) 修改 `index.html` 与 `en/index.html` 中的 script src 路径指向本地

---

## 可修改入口

- Landing 视觉与交互主逻辑：`v9_cinematic.js`
- Landing cinematic 样式层：`v9.css`
- 全站基础设计系统：`style.css` / `mobile.css`
- 文档（交付说明/策略/规范）：`strategy_docs/*.md`

---

## 验收建议清单

- 主路由：`/architecture/ /host/ /tokenomics/ /security/ /docs/ /dashboard/` 全部可打开
- Landing：Stage 渲染正常；滚动到章节触发形态变换；参数滑块可实时影响画面与图表
- Console：所有模块路由可打开；导航跳转不 404
- 多语言：`/` 与 `/en/` 均正常展示与可用

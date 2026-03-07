# NeutralNet V9 Wireframe Blueprint

## 页面结构树

### 首页 `/`

```
Home
├── Hero Section
│   ├── 3D Earth Visualization
│   ├── Main Headline
│   ├── Subheadline
│   └── CTAs (Explore / Console)
├── Problem Statement
│   ├── Section Title
│   ├── 4 Barriers Grid
│   └── Fragmentation Metrics
├── Solution Overview
│   ├── 8 Chapter Cards (horizontal scroll)
│   └── Chapter Previews
├── Key Metrics
│   ├── Live Network Stats
│   └── Real-time Counters
├── Trust Signals
│   ├── Partner Logos
│   ├── Security Badges
│   └── Compliance Notes
└── CTA Section
    ├── Host CTA
    ├── Dev CTA
    └── Enterprise CTA
```

### 架构页 `/architecture`

```
Architecture
├── Hero Section
│   ├── 3D Layered Architecture
│   └── Architecture Title
├── Layer Details
│   ├── L0 Relay Section
│   ├── L1 Exit Section
│   └── L2 SHA Section
├── Component Diagram
│   ├── System Components
│   └── Connection Lines
├── Data Flow
│   ├── Request Lifecycle
│   └── Animated Flow
└── Tech Stack
    ├── Stack Grid
    └── Open Source Notes
```

### Host页 `/host`

```
Host
├── Hero Section
│   ├── Host Title
│   ├── Earnings Calculator
│   └── Apply CTA
├── How It Works
│   ├── Step 1: Install
│   ├── Step 2: Run
│   └── Step 3: Earn
├── Earnings Model
│   ├── Revenue Breakdown
│   └── Earnings Simulator
├── Risk Protection
│   ├── Iron Dome
│   ├── Legal Protection
│   └── Insurance Pool
├── SLA & Requirements
│   ├── Hardware Specs
│   ├── Network Requirements
│   └── SLA Commitments
├── Testimonials
│   └── Host Reviews
└── Application Form
    ├── Personal Info
    ├── Hardware Info
    └── Submit Button
```

### Tokenomics页 `/tokenomics`

```
Tokenomics
├── Hero Section
│   ├── Dual Token Visualization
│   └── Tokenomics Title
├── NEUT Token
│   ├── Token Details
│   ├── Staking Mechanism
│   └── Governance Rights
├── NC Credits
│   ├── Credit System
│   ├── Use Cases
│   └── Fiat Peg
├── Token Flow
│   ├── Flow Diagram
│   └── Economic Loop
├── Economic Model
│   ├── Deflation Mechanism
│   ├── Buyback & Burn
│   └── Treasury
└── Distribution
    ├── Allocation Chart
    └── Vesting Schedule
```

### 安全页 `/security`

```
Security
├── Hero Section
│   ├── Iron Dome Visualization
│   └── Security Title
├── Threat Landscape
│   ├── Threat Types
│   └── Attack Vectors
├── Defense Layers
│   ├── 5D Perception
│   ├── 3-Level Circuit Breaker
│   └── Interactive Demo
├── Evidence Chain
│   ├── Audit Trail
│   └── Signature Verification
├── Risk Pool
│   ├── Insurance Mechanism
│   └── Payout Rules
└── Compliance
    ├── Legal Structure
    └── Certifications
```

### 控制台 `/dashboard`

```
Dashboard
├── Layout
│   ├── Sidebar Navigation
│   ├── Top Bar
│   │   ├── Search
│   │   ├── Notifications
│   │   ├── Language Switch
│   │   └── User Menu
│   └── Main Content Area
│
├── Overview (/dashboard/overview)
│   ├── KPI Grid
│   │   ├── Active Sessions
│   │   ├── Network Health
│   │   ├── Token Volume
│   │   └── Risk Score
│   ├── Network Status Map
│   ├── Recent Activity Feed
│   └── Alert Banner
│
├── Projects (/dashboard/projects)
│   ├── Project List
│   ├── Environment Tabs
│   └── Create Project Button
│
├── Endpoints (/dashboard/endpoints)
│   ├── Endpoint Table
│   ├── Filter Bar
│   ├── Performance Charts
│   └── Health Indicators
│
├── Sessions (/dashboard/sessions)
│   ├── Session List
│   ├── Search & Filter
│   ├── Session Detail Panel
│   └── Trace Visualization
│
├── Policy Studio (/dashboard/policy-studio)
│   ├── Policy List
│   ├── Policy Editor
│   ├── Version History
│   └── Hash Signature
│
├── Evidence Vault (/dashboard/evidence-vault)
│   ├── Evidence List
│   ├── Verification Tool
│   └── Export Options
│
├── Incidents (/dashboard/incidents)
│   ├── Incident List
│   ├── Severity Filters
│   ├── RCA Panel
│   └── Payout Management
│
├── Risk Pool (/dashboard/risk-pool)
│   ├── Pool Status Card
│   ├── Balance Chart
│   ├── Claims History
│   └── Rule Configuration
│
├── Settlements (/dashboard/settlements)
│   ├── Batch List
│   ├── Netting Status
│   ├── Reconciliation Tool
│   └── Export Reports
│
├── Billing (/dashboard/billing)
│   ├── Invoice List
│   ├── Usage Reports
│   ├── Payment Methods
│   └── Billing Settings
│
├── Agents (/dashboard/agents)
│   ├── Agent Registry
│   ├── Reputation Scores
│   ├── Capability Market
│   └── A2A Analytics
│
├── Hosts (/dashboard/hosts)
│   ├── Host List
│   ├── SLA Dashboard
│   ├── Earnings Overview
│   └── Performance Metrics
│
├── RBAC (/dashboard/rbac)
│   ├── User List
│   ├── Role Matrix
│   ├── Permission Editor
│   └── Invite User
│
└── Audit Logs (/dashboard/audit-logs)
    ├── Log Stream
    ├── Filter Panel
    ├── Search
    └── Export
```

---

## 模块逻辑

### 核心模块关系

```
┌─────────────────────────────────────────────────────────────┐
│                        User Layer                            │
│  Investor    Host    Developer    Enterprise    Operator    │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      Presentation Layer                      │
│  Landing    Architecture    Host    Tokenomics    Security  │
│  Docs       Dashboard (Console)                             │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                       Data Layer                             │
│  API Client    State Management    Real-time (WebSocket)    │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      Backend API                             │
│  REST API    gRPC    GraphQL    WebSocket                   │
└─────────────────────────────────────────────────────────────┘
```

### 状态管理

```typescript
// Global State
interface AppState {
  // User
  user: User | null;
  isAuthenticated: boolean;
  
  // Network
  networkStats: NetworkStats;
  
  // Console
  selectedProject: string | null;
  sidebarCollapsed: boolean;
  
  // UI
  theme: 'dark' | 'light';
  language: 'zh' | 'en';
  notifications: Notification[];
}

// Dashboard State
interface DashboardState {
  // Overview
  kpis: KPI[];
  alerts: Alert[];
  
  // Entities
  projects: Project[];
  endpoints: Endpoint[];
  sessions: Session[];
  agents: Agent[];
  hosts: Host[];
  
  // Financial
  ledger: LedgerEntry[];
  invoices: Invoice[];
  
  // Security
  incidents: Incident[];
  evidence: Evidence[];
  
  // Settings
  policies: Policy[];
  users: User[];
  auditLogs: AuditLog[];
}
```

---

## 用户路径

### 投资人路径

```
Entry: Home
  ↓
Hero Section (震撼)
  ↓
Problem Statement (理解问题)
  ↓
Solution Overview (了解方案)
  ↓
Key Metrics (看数据)
  ↓
Tokenomics (经济模型)
  ↓
Security (安全保障)
  ↓
CTA: Contact for Investment
```

### Host路径

```
Entry: Home / Host
  ↓
Host Hero (收益吸引)
  ↓
Earnings Calculator (算收益)
  ↓
How It Works (了解流程)
  ↓
Risk Protection (放心)
  ↓
SLA & Requirements (确认条件)
  ↓
Testimonials (看评价)
  ↓
Apply Form (提交申请)
  ↓
Dashboard/Hosts (管理节点)
```

### Dev路径

```
Entry: Home / Docs
  ↓
Quick Start (快速上手)
  ↓
SDK Installation (安装SDK)
  ↓
API Reference (查API)
  ↓
Tutorials (学教程)
  ↓
Architecture (了解架构)
  ↓
Dashboard (进入控制台)
  ↓
Create Project (创建项目)
```

### 企业路径

```
Entry: Home / Security
  ↓
Security Hero (安全印象)
  ↓
Compliance (合规说明)
  ↓
Risk Pool (风险保障)
  ↓
Evidence Chain (可审计)
  ↓
Architecture (技术架构)
  ↓
Enterprise CTA (企业咨询)
  ↓
Dashboard (部署使用)
```

---

## 转化路径

### 投资转化

```
Awareness: Home Hero
  ↓
Interest: Problem + Solution
  ↓
Consideration: Tokenomics + Security
  ↓
Intent: Contact Form
  ↓
Action: Meeting Scheduled
```

### Host转化

```
Awareness: Host Hero
  ↓
Interest: Earnings Calculator
  ↓
Consideration: Risk Protection + SLA
  ↓
Intent: Apply Form
  ↓
Action: Application Submitted
```

### Dev转化

```
Awareness: Docs Hero
  ↓
Interest: Quick Start
  ↓
Consideration: API Reference
  ↓
Intent: SDK Download
  ↓
Action: First API Call
```

### 企业转化

```
Awareness: Security Hero
  ↓
Interest: Compliance + Risk Pool
  ↓
Consideration: Architecture + SLA
  ↓
Intent: Enterprise CTA
  ↓
Action: Demo Scheduled
```

---

## 响应式断点

| 断点 | 宽度 | 布局调整 |
|------|------|----------|
| Mobile | < 640px | 单列，侧边栏变抽屉 |
| Tablet | 640-1024px | 双列，简化3D |
| Desktop | 1024-1440px | 三列，完整功能 |
| Wide | > 1440px | 最大宽度限制 |

### 3D降级策略

```
Desktop: 完整3D (WebGL + Three.js)
Tablet: 简化3D (减少粒子数)
Mobile: 2D替代 (SVG动画)
Low-end: 静态图片
```

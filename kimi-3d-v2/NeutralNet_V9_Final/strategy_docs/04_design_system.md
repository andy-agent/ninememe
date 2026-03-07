# NeutralNet V9 设计系统文档

## 5.1 色彩系统

### 主色调

```css
/* 深色基底 */
--bg-primary: #0A0A0F;      /* 主背景 */
--bg-secondary: #111118;    /* 次级背景 */
--bg-tertiary: #1A1A24;     /* 第三层背景 */
--bg-card: #151520;         /* 卡片背景 */
--bg-panel: #1E1E2E;        /* 面板背景 */

/* 基础设施蓝 */
--infra-blue: #3B82F6;
--infra-blue-dark: #1D4ED8;
--infra-blue-light: #60A5FA;
--infra-blue-muted: rgba(59, 130, 246, 0.1);

/* 结算绿 */
--settle-green: #10B981;
--settle-green-dark: #059669;
--settle-green-light: #34D399;
--settle-green-muted: rgba(16, 185, 129, 0.1);

/* 金融紫 */
--finance-purple: #8B5CF6;
--finance-purple-dark: #6D28D9;
--finance-purple-light: #A78BFA;
--finance-purple-muted: rgba(139, 92, 246, 0.1);

/* 警示色 */
--status-ok: #10B981;
--status-warn: #F59E0B;
--status-critical: #EF4444;
--status-unknown: #6B7280;
```

### 状态色（带审计语义）

| 状态 | 颜色 | 语义 | 使用场景 |
|------|------|------|----------|
| OK | #10B981 | 正常/通过/已验证 | 健康检查、验证通过 |
| Warning | #F59E0B | 警告/注意/待审核 | 阈值接近、需要关注 |
| Critical | #EF4444 | 严重/失败/已拒绝 | 故障、违规、高风险 |
| Unknown | #6B7280 | 未知/待处理/未验证 | 等待中、未初始化 |
| Info | #3B82F6 | 信息/提示/处理中 | 一般信息、进行中 |

### 背景层级

```
Level 0: --bg-primary    → 页面主背景
Level 1: --bg-secondary  → 大区块背景
Level 2: --bg-card       → 卡片背景
Level 3: --bg-panel      → 浮层/面板背景
```

### 文字颜色

```css
--text-primary: #FFFFFF;       /* 主文字 */
--text-secondary: #A1A1AA;     /* 次级文字 */
--text-tertiary: #71717A;      /* 辅助文字 */
--text-muted: #52525B;         /* 禁用/占位 */
--text-inverse: #0A0A0F;       /* 反色文字 */
```

---

## 5.2 字体与排版

### 字体家族

```css
/* 标题字体 */
--font-heading: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;

/* 正文字体 */
--font-body: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;

/* 数字字体（等宽） */
--font-mono: 'JetBrains Mono', 'Fira Code', monospace;

/* 代码字体 */
--font-code: 'JetBrains Mono', 'Fira Code', monospace;
```

### 字体规格

| 样式 | 大小 | 字重 | 行高 | 用途 |
|------|------|------|------|------|
| Display | 48px | 700 | 1.1 | Hero标题 |
| H1 | 36px | 700 | 1.2 | 页面标题 |
| H2 | 28px | 600 | 1.3 | 章节标题 |
| H3 | 22px | 600 | 1.4 | 小节标题 |
| H4 | 18px | 600 | 1.4 | 卡片标题 |
| Body Large | 16px | 400 | 1.6 | 正文 |
| Body | 14px | 400 | 1.6 | 默认正文 |
| Body Small | 12px | 400 | 1.5 | 辅助文字 |
| Caption | 11px | 500 | 1.4 | 标签/徽章 |

### 数字排版（Finance-grade）

```css
/* 大数字 */
.number-large {
  font-family: var(--font-mono);
  font-size: 32px;
  font-weight: 600;
  letter-spacing: -0.02em;
  font-feature-settings: 'tnum' 1;  /* 等宽数字 */
}

/* KPI数字 */
.number-kpi {
  font-family: var(--font-mono);
  font-size: 24px;
  font-weight: 600;
  letter-spacing: -0.01em;
  font-feature-settings: 'tnum' 1;
}

/* 表格数字 */
.number-table {
  font-family: var(--font-mono);
  font-size: 14px;
  font-weight: 400;
  font-feature-settings: 'tnum' 1;
  tabular-nums: 1;
}
```

### 密度等级

| 密度 | 内边距 | 间距 | 适用场景 |
|------|--------|------|----------|
| Low | 48px | 32px | Landing页面 |
| Medium | 24px | 16px | 内容页面 |
| High | 12px | 8px | Console控制台 |

---

## 5.3 动效风格

### 核心原则

> 不是炫酷：而是"可信的系统运动"

### 缓动曲线

```css
/* 标准缓动 */
--ease-default: cubic-bezier(0.4, 0, 0.2, 1);

/* 进入 */
--ease-in: cubic-bezier(0.4, 0, 1, 1);

/* 退出 */
--ease-out: cubic-bezier(0, 0, 0.2, 1);

/* 弹性（微交互） */
--ease-spring: cubic-bezier(0.34, 1.56, 0.64, 1);

/* 系统感（数据更新） */
--ease-system: cubic-bezier(0.25, 0.1, 0.25, 1);
```

### 时长规范

| 类型 | 时长 | 用途 |
|------|------|------|
| Micro | 100ms | 按钮hover、状态切换 |
| Fast | 200ms | 菜单展开、tooltip |
| Normal | 300ms | 模态框、面板切换 |
| Slow | 500ms | 页面过渡、章节切换 |
| Cinematic | 800ms | 3D场景切换、Hero动画 |

### 镜头运动

```
推拉 (Dolly): 相机前后移动
平移 (Pan): 相机左右/上下旋转
俯视 (Tilt): 相机俯仰
环绕 (Orbit): 围绕中心点旋转
```

### 信息出现方式（Reveal）

```css
/* 淡入 + 上滑 */
.reveal-up {
  animation: revealUp 500ms var(--ease-out) forwards;
}

@keyframes revealUp {
  from {
    opacity: 0;
    transform: translateY(20px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

/* 数字滚动 */
.number-roll {
  animation: numberRoll 800ms var(--ease-system) forwards;
}

/* 脉冲（新数据） */
.pulse-new {
  animation: pulseNew 2s var(--ease-default) infinite;
}
```

### 呼吸感

```css
/* 轻微浮动（高级感） */
.breathe {
  animation: breathe 4s ease-in-out infinite;
}

@keyframes breathe {
  0%, 100% { transform: translateY(0); }
  50% { transform: translateY(-5px); }
}
```

---

## 5.4 组件库

### Button

```typescript
interface ButtonProps {
  variant: 'primary' | 'secondary' | 'ghost' | 'danger';
  size: 'sm' | 'md' | 'lg';
  loading?: boolean;
  disabled?: boolean;
  icon?: React.ReactNode;
  children: React.ReactNode;
  onClick?: () => void;
}
```

| 变体 | 背景 | 文字 | 边框 | Hover |
|------|------|------|------|-------|
| Primary | --infra-blue | white | none | darken 10% |
| Secondary | transparent | --text-primary | --border-color | bg-muted |
| Ghost | transparent | --text-secondary | none | text-primary |
| Danger | --status-critical | white | none | darken 10% |

### Card

```typescript
interface CardProps {
  variant: 'default' | 'bordered' | 'elevated';
  padding: 'none' | 'sm' | 'md' | 'lg';
  children: React.ReactNode;
}
```

### KPI Tile

```typescript
interface KPITileProps {
  label: string;
  value: number | string;
  unit?: string;
  trend?: 'up' | 'down' | 'neutral';
  trendValue?: string;
  status?: 'ok' | 'warn' | 'critical';
  icon?: React.ReactNode;
}
```

### Status Badge

```typescript
interface StatusBadgeProps {
  status: 'ok' | 'warn' | 'critical' | 'unknown' | 'processing';
  label: string;
  pulse?: boolean;
}
```

### Timeline

```typescript
interface TimelineProps {
  items: {
    timestamp: string;
    title: string;
    description: string;
    status: 'completed' | 'current' | 'pending';
  }[];
}
```

### SLA Gauge

```typescript
interface SLAGaugeProps {
  value: number;  // 0-100
  threshold: {
    good: number;    // 绿色阈值
    warning: number; // 黄色阈值
  };
  label: string;
}
```

### Risk Score Bar

```typescript
interface RiskScoreBarProps {
  score: number;  // 0-100
  label: string;
  details?: {
    factor: string;
    contribution: number;
  }[];
}
```

### Token Flow Diagram

```typescript
interface TokenFlowProps {
  flows: {
    from: string;
    to: string;
    amount: number;
    token: 'NEUT' | 'NC';
    status: 'pending' | 'confirmed';
  }[];
}
```

### Evidence Chain Widget

```typescript
interface EvidenceChainProps {
  chain: {
    hash: string;
    timestamp: string;
    type: 'event' | 'signature' | 'proof';
    verified: boolean;
  }[];
}
```

### Incident RCA Panel

```typescript
interface IncidentRCAPanelProps {
  incident: {
    id: string;
    severity: 'low' | 'medium' | 'high' | 'critical';
    timeline: Event[];
    rootCause: string;
    resolution: string;
    prevention: string;
  };
}
```

### Ledger Table (Netting)

```typescript
interface LedgerTableProps {
  entries: {
    id: string;
    timestamp: string;
    type: 'debit' | 'credit';
    amount: number;
    token: 'NEUT' | 'NC';
    counterparty: string;
    status: 'pending' | 'settled';
    hash: string;
  }[];
}
```

### A2A Graph Widget

```typescript
interface A2AGraphProps {
  agents: {
    id: string;
    name: string;
    type: string;
    reputation: number;
    budget: number;
    x: number;
    y: number;
  }[];
  connections: {
    from: string;
    to: string;
    transactions: number;
    volume: number;
  }[];
}
```

---

## 5.5 图标系统

### 图标库

使用 `lucide-react` 作为基础图标库，定制以下业务图标：

| 图标 | 用途 |
|------|------|
| Network | 网络/连接 |
| Shield | 安全/防护 |
| Coins | 代币/经济 |
| Server | 节点/Host |
| Bot | Agent |
| Globe | 主权/区域 |
| Lock | 锁定/质押 |
| FileCheck | 审计/验证 |
| AlertTriangle | 警告/风险 |
| Activity | 监控/指标 |

### 图标规格

```css
.icon-sm { width: 16px; height: 16px; }
.icon-md { width: 20px; height: 20px; }
.icon-lg { width: 24px; height: 24px; }
.icon-xl { width: 32px; height: 32px; }
```

---

## 5.6 阴影与边框

### 阴影

```css
--shadow-sm: 0 1px 2px rgba(0, 0, 0, 0.3);
--shadow-md: 0 4px 6px rgba(0, 0, 0, 0.4);
--shadow-lg: 0 10px 15px rgba(0, 0, 0, 0.5);
--shadow-glow-blue: 0 0 20px rgba(59, 130, 246, 0.3);
--shadow-glow-green: 0 0 20px rgba(16, 185, 129, 0.3);
--shadow-glow-purple: 0 0 20px rgba(139, 92, 246, 0.3);
```

### 边框

```css
--border-color: rgba(255, 255, 255, 0.1);
--border-color-strong: rgba(255, 255, 255, 0.2);
--border-radius-sm: 4px;
--border-radius-md: 8px;
--border-radius-lg: 12px;
--border-radius-xl: 16px;
```

---

## 5.7 间距系统

```css
--space-1: 4px;
--space-2: 8px;
--space-3: 12px;
--space-4: 16px;
--space-5: 20px;
--space-6: 24px;
--space-8: 32px;
--space-10: 40px;
--space-12: 48px;
--space-16: 64px;
--space-20: 80px;
--space-24: 96px;
```

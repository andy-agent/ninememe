# NeutralNet Design System

## 版本信息
- **版本**: 1.0.0
- **更新日期**: 2024
- **项目**: NeutralNet - AI Agent经济体的主权基石
- **主题**: 极简深色 · 结构图风格 · 数据可视化主导

---

## 1. Design Tokens

### 1.1 颜色系统

#### 主色调 (Primary Colors)

```css
/* 品牌主色 - 深空蓝 */
--color-primary-50:  #E6F0FF;
--color-primary-100: #CCE0FF;
--color-primary-200: #99C2FF;
--color-primary-300: #66A3FF;
--color-primary-400: #3385FF;
--color-primary-500: #0066FF;  /* 主品牌色 */
--color-primary-600: #0052CC;
--color-primary-700: #003D99;
--color-primary-800: #002966;
--color-primary-900: #001433;

/* 强调色 - 电光青 */
--color-accent-50:  #E6FFFE;
--color-accent-100: #CCFFFD;
--color-accent-200: #99FFFB;
--color-accent-300: #66FFF9;
--color-accent-400: #33FFF7;
--color-accent-500: #00FFF5;  /* 主强调色 */
--color-accent-600: #00CCC4;
--color-accent-700: #009993;
--color-accent-800: #006662;
--color-accent-900: #003331;
```

#### 中性色 (Neutral Colors)

```css
/* 深色主题基础 */
--color-bg-primary:   #0A0A0F;    /* 主背景 - 深空黑 */
--color-bg-secondary: #12121A;    /* 次背景 - 卡片/面板 */
--color-bg-tertiary:  #1A1A24;    /* 三级背景 - 悬停状态 */
--color-bg-elevated:  #22222E;    /* 提升背景 - 浮层 */

/* 文字颜色 */
--color-text-primary:   #FFFFFF;    /* 主文字 - 100% */
--color-text-secondary: #A0A0B0;   /* 次文字 - 60% */
--color-text-tertiary:  #6A6A7A;   /* 三级文字 - 40% */
--color-text-disabled:  #4A4A5A;   /* 禁用文字 - 25% */

/* 边框颜色 */
--color-border-primary:   #2A2A3A;   /* 主边框 */
--color-border-secondary: #1E1E2A;   /* 次边框 */
--color-border-focus:     #0066FF;   /* 聚焦边框 */
```

#### 功能色 (Functional Colors)

```css
/* 成功 - 翡翠绿 */
--color-success-50:  #E6FFF0;
--color-success-100: #CCFFE0;
--color-success-200: #99FFC2;
--color-success-300: #66FFA3;
--color-success-400: #33FF85;
--color-success-500: #00FF66;  /* 主成功色 */
--color-success-600: #00CC52;
--color-success-700: #00993D;
--color-success-800: #006629;
--color-success-900: #003314;

/* 警告 - 琥珀金 */
--color-warning-50:  #FFF8E6;
--color-warning-100: #FFF1CC;
--color-warning-200: #FFE399;
--color-warning-300: #FFD566;
--color-warning-400: #FFC733;
--color-warning-500: #FFB800;  /* 主警告色 */
--color-warning-600: #CC9300;
--color-warning-700: #996E00;
--color-warning-800: #664A00;
--color-warning-900: #332500;

/* 错误 - 猩红 */
--color-error-50:  #FFE6E6;
--color-error-100: #FFCCCC;
--color-error-200: #FF9999;
--color-error-300: #FF6666;
--color-error-400: #FF3333;
--color-error-500: #FF0000;  /* 主错误色 */
--color-error-600: #CC0000;
--color-error-700: #990000;
--color-error-800: #660000;
--color-error-900: #330000;

/* 信息 - 天蓝 */
--color-info-50:  #E6F7FF;
--color-info-100: #CCEFFF;
--color-info-200: #99DFFF;
--color-info-300: #66CFFF;
--color-info-400: #33BFFF;
--color-info-500: #00AFFF;  /* 主信息色 */
--color-info-600: #008CCC;
--color-info-700: #006999;
--color-info-800: #004666;
--color-info-900: #002333;
```

#### 数据可视化色板 (Data Visualization Palette)

```css
/* 图表序列色 - 深色主题优化 */
--color-chart-1: #0066FF;   /* 蓝 */
--color-chart-2: #00FFF5;   /* 青 */
--color-chart-3: #00FF66;   /* 绿 */
--color-chart-4: #FFB800;   /* 黄 */
--color-chart-5: #FF6B35;   /* 橙 */
--color-chart-6: #FF3366;   /* 红 */
--color-chart-7: #B829DD;   /* 紫 */
--color-chart-8: #00CCFF;   /* 浅蓝 */

/* 渐变定义 */
--gradient-primary: linear-gradient(135deg, #0066FF 0%, #00FFF5 100%);
--gradient-success: linear-gradient(135deg, #00FF66 0%, #00CCFF 100%);
--gradient-warning: linear-gradient(135deg, #FFB800 0%, #FF6B35 100%);
--gradient-error:   linear-gradient(135deg, #FF3366 0%, #FF0000 100%);
--gradient-dark:    linear-gradient(180deg, #12121A 0%, #0A0A0F 100%);
```

#### 语义颜色映射 (Semantic Color Mapping)

```css
/* 背景 */
--bg-page:        var(--color-bg-primary);
--bg-card:        var(--color-bg-secondary);
--bg-hover:       var(--color-bg-tertiary);
--bg-active:      var(--color-bg-elevated);
--bg-overlay:     rgba(10, 10, 15, 0.85);

/* 文字 */
--text-primary:   var(--color-text-primary);
--text-secondary: var(--color-text-secondary);
--text-tertiary:  var(--color-text-tertiary);
--text-muted:     var(--color-text-disabled);

/* 边框 */
--border-default: var(--color-border-primary);
--border-subtle:  var(--color-border-secondary);
--border-focus:   var(--color-primary-500);

/* 状态 */
--state-success:  var(--color-success-500);
--state-warning:  var(--color-warning-500);
--state-error:    var(--color-error-500);
--state-info:     var(--color-info-500);
```

---

### 1.2 字体系统

#### 字体家族

```css
/* 主字体 - 现代无衬线 */
--font-family-primary: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;

/* 等宽字体 - 数据展示 */
--font-family-mono: 'JetBrains Mono', 'Fira Code', 'SF Mono', Consolas, monospace;

/* 显示字体 - 大标题 */
--font-family-display: 'Inter', sans-serif;
```

#### 字号系统 (Type Scale)

```css
/* 基础字号: 16px = 1rem */
--font-size-base: 16px;

/* 字号比例 - 1.25倍率 */
--font-size-2xs:  0.625rem;   /* 10px - 标签 */
--font-size-xs:   0.75rem;    /* 12px - 辅助文字 */
--font-size-sm:   0.875rem;   /* 14px - 正文小 */
--font-size-base: 1rem;       /* 16px - 正文 */
--font-size-lg:   1.125rem;   /* 18px - 大正文 */
--font-size-xl:   1.25rem;    /* 20px - 小标题 */
--font-size-2xl:  1.5rem;     /* 24px - 标题 */
--font-size-3xl:  1.875rem;   /* 30px - 大标题 */
--font-size-4xl:  2.25rem;     /* 36px - 显示标题 */
--font-size-5xl:  3rem;        /* 48px - 大显示 */
--font-size-6xl:  3.75rem;     /* 60px - 超大显示 */
```

#### 字重 (Font Weight)

```css
--font-weight-light:   300;  /* 轻体 - 大标题 */
--font-weight-regular: 400;  /* 常规 - 正文 */
--font-weight-medium:  500;  /* 中等 - 强调 */
--font-weight-semibold: 600; /* 半粗 - 小标题 */
--font-weight-bold:    700;  /* 粗体 - 重要 */
```

#### 行高 (Line Height)

```css
--line-height-tight:  1.2;   /* 紧凑 - 标题 */
--line-height-snug:   1.375; /* 紧凑舒适 */
--line-height-normal: 1.5;   /* 正常 - 正文 */
--line-height-relaxed: 1.625;/* 宽松 - 长文 */
--line-height-loose:  1.75;  /* 松散 - 阅读 */
```

#### 字间距 (Letter Spacing)

```css
--letter-spacing-tight:  -0.025em; /* 紧凑 */
--letter-spacing-normal:  0;       /* 正常 */
--letter-spacing-wide:    0.025em; /* 宽松 */
--letter-spacing-wider:   0.05em;  /* 更宽 - 标签 */
--letter-spacing-widest:  0.1em;   /* 最宽 - 大写 */
```

#### 字体组合规范

| 元素 | 字号 | 字重 | 行高 | 字间距 |
|------|------|------|------|--------|
| Hero标题 | 3.75rem (60px) | 700 | 1.1 | -0.02em |
| H1 | 2.25rem (36px) | 700 | 1.2 | -0.02em |
| H2 | 1.875rem (30px) | 600 | 1.25 | -0.015em |
| H3 | 1.5rem (24px) | 600 | 1.3 | -0.01em |
| H4 | 1.25rem (20px) | 600 | 1.4 | 0 |
| H5 | 1.125rem (18px) | 500 | 1.4 | 0 |
| Body Large | 1.125rem (18px) | 400 | 1.6 | 0 |
| Body | 1rem (16px) | 400 | 1.5 | 0 |
| Body Small | 0.875rem (14px) | 400 | 1.5 | 0 |
| Caption | 0.75rem (12px) | 400 | 1.4 | 0.02em |
| Label | 0.625rem (10px) | 500 | 1.2 | 0.05em |
| Data (Mono) | 0.875rem (14px) | 500 | 1.4 | 0 |

---

### 1.3 间距系统

#### 基础单位

```css
/* 基础间距单位: 4px */
--spacing-unit: 4px;

/* 间距比例 */
--space-0:   0;           /* 0px */
--space-1:   0.25rem;     /* 4px */
--space-2:   0.5rem;      /* 8px */
--space-3:   0.75rem;     /* 12px */
--space-4:   1rem;        /* 16px */
--space-5:   1.25rem;     /* 20px */
--space-6:   1.5rem;      /* 24px */
--space-8:   2rem;        /* 32px */
--space-10:  2.5rem;      /* 40px */
--space-12:  3rem;        /* 48px */
--space-16:  4rem;        /* 64px */
--space-20:  5rem;        /* 80px */
--space-24:  6rem;        /* 96px */
--space-32:  8rem;        /* 128px */
--space-40:  10rem;       /* 160px */
--space-48:  12rem;       /* 192px */
--space-64:  16rem;       /* 256px */
```

#### 组件间距规范

| 场景 | 值 | 用途 |
|------|-----|------|
| 组件内边距(小) | 12px (space-3) | 紧凑按钮、标签 |
| 组件内边距(中) | 16px (space-4) | 标准按钮、输入框 |
| 组件内边距(大) | 24px (space-6) | 卡片、面板 |
| 组件间隙(小) | 8px (space-2) | 紧密排列 |
| 组件间隙(中) | 16px (space-4) | 标准间距 |
| 组件间隙(大) | 24px (space-6) | 区块分隔 |
| 区块间距 | 48px (space-12) | 大区块分隔 |
| 页面边距 | 24-48px | 响应式页面边距 |

---

### 1.4 圆角系统

```css
--radius-none: 0;           /* 无圆角 */
--radius-sm:   4px;         /* 小圆角 - 标签、小按钮 */
--radius-md:   8px;         /* 中圆角 - 按钮、输入框 */
--radius-lg:   12px;        /* 大圆角 - 卡片、面板 */
--radius-xl:   16px;        /* 超大圆角 - 大卡片 */
--radius-2xl:  24px;        /* 2倍圆角 - 模态框 */
--radius-full: 9999px;      /* 全圆角 - 胶囊、头像 */
```

#### 组件圆角映射

| 组件 | 圆角值 | 说明 |
|------|--------|------|
| Button (Small) | 6px | 紧凑感 |
| Button (Default) | 8px | 标准 |
| Button (Pill) | 9999px | 胶囊形状 |
| Card | 12px | 现代感 |
| Modal | 16px | 突出感 |
| Input | 8px | 与按钮一致 |
| Tag/Badge | 4px | 紧凑 |
| Avatar | 9999px | 圆形 |
| Toast | 12px | 与卡片一致 |

---

### 1.5 阴影系统

```css
/* 深色主题阴影 - 使用发光效果 */
--shadow-none: none;

/* 微阴影 */
--shadow-xs: 0 1px 2px 0 rgba(0, 0, 0, 0.3);

/* 小阴影 */
--shadow-sm: 
  0 1px 3px 0 rgba(0, 0, 0, 0.4),
  0 1px 2px -1px rgba(0, 0, 0, 0.4);

/* 中阴影 */
--shadow-md: 
  0 4px 6px -1px rgba(0, 0, 0, 0.5),
  0 2px 4px -2px rgba(0, 0, 0, 0.5);

/* 大阴影 */
--shadow-lg: 
  0 10px 15px -3px rgba(0, 0, 0, 0.6),
  0 4px 6px -4px rgba(0, 0, 0, 0.6);

/* 超大阴影 */
--shadow-xl: 
  0 20px 25px -5px rgba(0, 0, 0, 0.7),
  0 8px 10px -6px rgba(0, 0, 0, 0.7);

/* 发光效果 */
--shadow-glow-primary: 0 0 20px rgba(0, 102, 255, 0.3);
--shadow-glow-accent:  0 0 20px rgba(0, 255, 245, 0.3);
--shadow-glow-success: 0 0 20px rgba(0, 255, 102, 0.3);
--shadow-glow-error:   0 0 20px rgba(255, 0, 0, 0.3);

/* 内阴影 */
--shadow-inner: inset 0 2px 4px 0 rgba(0, 0, 0, 0.3);
```

---

### 1.6 动画时间

#### 基础时间单位

```css
/* 基础持续时间 */
--duration-instant:   0ms;      /* 即时 */
--duration-fast:      100ms;    /* 快速反馈 */
--duration-normal:    200ms;    /* 标准过渡 */
--duration-slow:      300ms;    /* 较慢过渡 */
--duration-slower:    500ms;    /* 慢过渡 */
--duration-slowest:   800ms;    /* 最慢 */
```

#### 缓动函数

```css
/* 标准缓动 */
--ease-linear:      linear;
--ease-in:          cubic-bezier(0.4, 0, 1, 1);
--ease-out:         cubic-bezier(0, 0, 0.2, 1);
--ease-in-out:      cubic-bezier(0.4, 0, 0.2, 1);

/* 特殊缓动 */
--ease-bounce:      cubic-bezier(0.68, -0.55, 0.265, 1.55);
--ease-spring:      cubic-bezier(0.175, 0.885, 0.32, 1.275);
--ease-smooth:      cubic-bezier(0.4, 0, 0.2, 1);
```

#### 动画预设

```css
/* 悬停过渡 */
--transition-hover: all var(--duration-fast) var(--ease-out);

/* 焦点过渡 */
--transition-focus: all var(--duration-normal) var(--ease-in-out);

/* 状态变化 */
--transition-state: all var(--duration-normal) var(--ease-smooth);

/* 显示/隐藏 */
--transition-appear: all var(--duration-slow) var(--ease-out);

/* 微交互 */
--transition-micro: transform var(--duration-fast) var(--ease-spring);
```

#### 动画时长映射

| 动画类型 | 时长 | 缓动 | 用途 |
|----------|------|------|------|
| 按钮悬停 | 150ms | ease-out | 快速反馈 |
| 颜色过渡 | 200ms | ease-in-out | 状态变化 |
| 尺寸变化 | 200ms | ease-out | 展开/收起 |
| 模态显示 | 300ms | ease-out | 进入动画 |
| 模态隐藏 | 200ms | ease-in | 退出动画 |
| Toast显示 | 400ms | ease-out | 通知进入 |
| Toast自动隐藏 | 5000ms | - | 默认停留 |
| 页面过渡 | 400ms | ease-in-out | 路由切换 |
| 数据加载 | 800ms | ease-out | 骨架屏 |
| 图表动画 | 600ms | ease-out | 数据更新 |

---

### 1.7 Z-Index 层级

```css
--z-base:       0;     /* 基础层 */
--z-dropdown:   100;   /* 下拉菜单 */
--z-sticky:     200;   /* 粘性元素 */
--z-fixed:      300;   /* 固定元素 */
--z-modal-backdrop: 400; /* 模态背景 */
--z-modal:      500;   /* 模态框 */
--z-popover:    600;   /* 弹出层 */
--z-tooltip:    700;   /* 工具提示 */
--z-toast:      800;   /* 通知 */
--z-max:        9999;  /* 最高层 */
```

---

## 2. 组件库规范

### 2.1 Button 按钮

#### 变体 (Variants)

```typescript
interface ButtonProps {
  variant: 'primary' | 'secondary' | 'tertiary' | 'ghost' | 'danger';
  size: 'xs' | 'sm' | 'md' | 'lg' | 'xl';
  state: 'default' | 'hover' | 'active' | 'disabled' | 'loading';
}
```

**Primary Button**
```css
/* 默认状态 */
.btn-primary {
  background: var(--gradient-primary);
  color: #FFFFFF;
  border: none;
  font-weight: 500;
}

/* 悬停状态 */
.btn-primary:hover {
  background: linear-gradient(135deg, #3385FF 0%, #33FFF7 100%);
  box-shadow: var(--shadow-glow-primary);
  transform: translateY(-1px);
}

/* 激活状态 */
.btn-primary:active {
  transform: translateY(0);
  filter: brightness(0.95);
}

/* 禁用状态 */
.btn-primary:disabled {
  background: var(--color-bg-tertiary);
  color: var(--color-text-disabled);
  cursor: not-allowed;
  transform: none;
  box-shadow: none;
}
```

**Secondary Button**
```css
.btn-secondary {
  background: var(--color-bg-secondary);
  color: var(--color-text-primary);
  border: 1px solid var(--color-border-primary);
}

.btn-secondary:hover {
  background: var(--color-bg-tertiary);
  border-color: var(--color-border-focus);
}
```

**Ghost Button**
```css
.btn-ghost {
  background: transparent;
  color: var(--color-text-secondary);
  border: none;
}

.btn-ghost:hover {
  background: var(--color-bg-tertiary);
  color: var(--color-text-primary);
}
```

**Danger Button**
```css
.btn-danger {
  background: var(--color-error-500);
  color: #FFFFFF;
  border: none;
}

.btn-danger:hover {
  background: var(--color-error-400);
  box-shadow: var(--shadow-glow-error);
}
```

#### 尺寸规范

| 尺寸 | 高度 | 水平内边距 | 字号 | 圆角 |
|------|------|------------|------|------|
| xs | 28px | 12px | 12px | 6px |
| sm | 32px | 14px | 13px | 6px |
| md | 40px | 20px | 14px | 8px |
| lg | 48px | 24px | 16px | 8px |
| xl | 56px | 32px | 18px | 10px |

#### 状态规范

| 状态 | 视觉表现 |
|------|----------|
| Default | 标准样式 |
| Hover | 亮度+10%, 微上移, 发光效果 |
| Active | 亮度-5%, 回原位 |
| Focus | 2px outline, offset 2px |
| Disabled | 透明度40%, 无交互 |
| Loading | 显示spinner, 禁用点击 |

---

### 2.2 Card 卡片

#### 类型定义

```typescript
interface CardProps {
  variant: 'default' | 'outlined' | 'elevated' | 'interactive';
  padding: 'none' | 'sm' | 'md' | 'lg';
}
```

**Default Card**
```css
.card {
  background: var(--color-bg-secondary);
  border-radius: var(--radius-lg);
  border: 1px solid var(--color-border-secondary);
  overflow: hidden;
}

.card-header {
  padding: 20px 24px;
  border-bottom: 1px solid var(--color-border-secondary);
}

.card-body {
  padding: 24px;
}

.card-footer {
  padding: 16px 24px;
  border-top: 1px solid var(--color-border-secondary);
  background: var(--color-bg-tertiary);
}
```

**Elevated Card**
```css
.card-elevated {
  background: var(--color-bg-secondary);
  border-radius: var(--radius-lg);
  border: 1px solid var(--color-border-secondary);
  box-shadow: var(--shadow-lg);
}
```

**Interactive Card**
```css
.card-interactive {
  cursor: pointer;
  transition: var(--transition-state);
}

.card-interactive:hover {
  border-color: var(--color-border-focus);
  box-shadow: var(--shadow-glow-primary);
  transform: translateY(-2px);
}
```

#### 内容结构

```
┌─────────────────────────────────┐
│ [Card Header]                   │ ← 可选，含标题和动作
│ Title                    Action │
├─────────────────────────────────┤
│ [Card Body]                     │ ← 主要内容区
│                                 │
│ Content goes here...            │
│                                 │
├─────────────────────────────────┤
│ [Card Footer]                   │ ← 可选，含操作按钮
│          [Cancel] [Confirm]     │
└─────────────────────────────────┘
```

---

### 2.3 Input 输入框

#### 类型定义

```typescript
interface InputProps {
  type: 'text' | 'password' | 'email' | 'number' | 'search' | 'textarea';
  size: 'sm' | 'md' | 'lg';
  state: 'default' | 'hover' | 'focus' | 'error' | 'success' | 'disabled';
  variant: 'default' | 'filled' | 'outlined';
}
```

**Default Input**
```css
.input {
  height: 44px;
  padding: 0 16px;
  background: var(--color-bg-primary);
  border: 1px solid var(--color-border-primary);
  border-radius: var(--radius-md);
  color: var(--color-text-primary);
  font-size: var(--font-size-base);
  transition: var(--transition-focus);
}

.input::placeholder {
  color: var(--color-text-tertiary);
}

.input:hover {
  border-color: var(--color-border-primary);
}

.input:focus {
  outline: none;
  border-color: var(--color-primary-500);
  box-shadow: 0 0 0 3px rgba(0, 102, 255, 0.15);
}

.input:disabled {
  background: var(--color-bg-tertiary);
  color: var(--color-text-disabled);
  cursor: not-allowed;
}
```

**状态样式**

```css
/* 错误状态 */
.input-error {
  border-color: var(--color-error-500);
}

.input-error:focus {
  box-shadow: 0 0 0 3px rgba(255, 0, 0, 0.15);
}

/* 成功状态 */
.input-success {
  border-color: var(--color-success-500);
}

.input-success:focus {
  box-shadow: 0 0 0 3px rgba(0, 255, 102, 0.15);
}
```

**带图标的输入框**

```css
.input-with-icon {
  position: relative;
}

.input-with-icon .input {
  padding-left: 44px;
}

.input-with-icon .icon {
  position: absolute;
  left: 16px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--color-text-tertiary);
}
```

---

### 2.4 Table 表格

#### 基础结构

```css
.table-container {
  overflow-x: auto;
  border-radius: var(--radius-lg);
  border: 1px solid var(--color-border-secondary);
}

.table {
  width: 100%;
  border-collapse: separate;
  border-spacing: 0;
}

.table th {
  padding: 14px 20px;
  background: var(--color-bg-tertiary);
  color: var(--color-text-secondary);
  font-size: var(--font-size-sm);
  font-weight: 500;
  text-align: left;
  text-transform: uppercase;
  letter-spacing: 0.05em;
  border-bottom: 1px solid var(--color-border-primary);
}

.table td {
  padding: 16px 20px;
  color: var(--color-text-primary);
  font-size: var(--font-size-sm);
  border-bottom: 1px solid var(--color-border-secondary);
}

.table tr:hover td {
  background: var(--color-bg-tertiary);
}

.table tr:last-child td {
  border-bottom: none;
}
```

**可排序表头**

```css
.table th.sortable {
  cursor: pointer;
  user-select: none;
}

.table th.sortable:hover {
  color: var(--color-text-primary);
}

.table th .sort-icon {
  margin-left: 8px;
  opacity: 0.3;
  transition: var(--transition-fast);
}

.table th.sort-asc .sort-icon,
.table th.sort-desc .sort-icon {
  opacity: 1;
  color: var(--color-primary-500);
}
```

**行选择**

```css
.table tr.selected td {
  background: rgba(0, 102, 255, 0.08);
}

.table-checkbox {
  width: 20px;
  height: 20px;
  border-radius: 4px;
  border: 2px solid var(--color-border-primary);
  cursor: pointer;
}
```

**分页器**

```css
.pagination {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 16px 20px;
  border-top: 1px solid var(--color-border-secondary);
}

.pagination-info {
  color: var(--color-text-secondary);
  font-size: var(--font-size-sm);
}

.pagination-controls {
  display: flex;
  gap: 8px;
}

.pagination-btn {
  min-width: 36px;
  height: 36px;
  padding: 0 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--color-bg-tertiary);
  border: 1px solid var(--color-border-primary);
  border-radius: var(--radius-md);
  color: var(--color-text-secondary);
  font-size: var(--font-size-sm);
  cursor: pointer;
  transition: var(--transition-fast);
}

.pagination-btn:hover:not(:disabled) {
  background: var(--color-bg-elevated);
  color: var(--color-text-primary);
}

.pagination-btn.active {
  background: var(--color-primary-500);
  border-color: var(--color-primary-500);
  color: #FFFFFF;
}

.pagination-btn:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}
```

---

### 2.5 Modal 模态框

#### 尺寸定义

```typescript
interface ModalProps {
  size: 'sm' | 'md' | 'lg' | 'xl' | 'full';
  position: 'center' | 'top';
}
```

| 尺寸 | 最大宽度 | 用途 |
|------|----------|------|
| sm | 400px | 确认对话框 |
| md | 560px | 标准表单 |
| lg | 720px | 复杂表单 |
| xl | 960px | 详情面板 |
| full | 100% - 48px | 全屏内容 |

**模态框结构**

```css
.modal-backdrop {
  position: fixed;
  inset: 0;
  background: rgba(10, 10, 15, 0.85);
  backdrop-filter: blur(8px);
  z-index: var(--z-modal-backdrop);
  animation: fadeIn 200ms ease-out;
}

.modal {
  position: fixed;
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%);
  width: 100%;
  max-width: 560px;
  max-height: calc(100vh - 64px);
  background: var(--color-bg-secondary);
  border-radius: var(--radius-xl);
  border: 1px solid var(--color-border-primary);
  box-shadow: var(--shadow-xl);
  z-index: var(--z-modal);
  animation: modalEnter 300ms cubic-bezier(0.16, 1, 0.3, 1);
  display: flex;
  flex-direction: column;
}

.modal-header {
  padding: 24px 24px 0;
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
}

.modal-title {
  font-size: var(--font-size-xl);
  font-weight: 600;
  color: var(--color-text-primary);
}

.modal-close {
  width: 32px;
  height: 32px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: transparent;
  border: none;
  border-radius: var(--radius-md);
  color: var(--color-text-secondary);
  cursor: pointer;
  transition: var(--transition-fast);
}

.modal-close:hover {
  background: var(--color-bg-tertiary);
  color: var(--color-text-primary);
}

.modal-body {
  padding: 20px 24px;
  overflow-y: auto;
  flex: 1;
}

.modal-footer {
  padding: 16px 24px 24px;
  display: flex;
  justify-content: flex-end;
  gap: 12px;
}
```

**动画定义**

```css
@keyframes fadeIn {
  from { opacity: 0; }
  to { opacity: 1; }
}

@keyframes fadeOut {
  from { opacity: 1; }
  to { opacity: 0; }
}

@keyframes modalEnter {
  from {
    opacity: 0;
    transform: translate(-50%, -48%) scale(0.96);
  }
  to {
    opacity: 1;
    transform: translate(-50%, -50%) scale(1);
  }
}

@keyframes modalExit {
  from {
    opacity: 1;
    transform: translate(-50%, -50%) scale(1);
  }
  to {
    opacity: 0;
    transform: translate(-50%, -48%) scale(0.96);
  }
}
```

---

### 2.6 Toast 通知

#### 类型定义

```typescript
interface ToastProps {
  type: 'success' | 'error' | 'warning' | 'info';
  position: 'top-left' | 'top-right' | 'top-center' | 
            'bottom-left' | 'bottom-right' | 'bottom-center';
  duration: number;
  dismissible: boolean;
}
```

**Toast 样式**

```css
.toast-container {
  position: fixed;
  z-index: var(--z-toast);
  padding: 16px;
  display: flex;
  flex-direction: column;
  gap: 12px;
  pointer-events: none;
}

.toast-container[data-position^="top"] {
  top: 0;
}

.toast-container[data-position^="bottom"] {
  bottom: 0;
}

.toast-container[data-position$="left"] {
  left: 0;
}

.toast-container[data-position$="right"] {
  right: 0;
}

.toast-container[data-position$="center"] {
  left: 50%;
  transform: translateX(-50%);
}

.toast {
  min-width: 320px;
  max-width: 480px;
  padding: 16px 20px;
  display: flex;
  align-items: flex-start;
  gap: 14px;
  background: var(--color-bg-secondary);
  border-radius: var(--radius-lg);
  border: 1px solid var(--color-border-primary);
  box-shadow: var(--shadow-lg);
  pointer-events: auto;
  animation: toastEnter 400ms cubic-bezier(0.16, 1, 0.3, 1);
}

.toast-icon {
  width: 24px;
  height: 24px;
  flex-shrink: 0;
}

.toast-content {
  flex: 1;
  min-width: 0;
}

.toast-title {
  font-weight: 600;
  color: var(--color-text-primary);
  margin-bottom: 4px;
}

.toast-message {
  font-size: var(--font-size-sm);
  color: var(--color-text-secondary);
  line-height: 1.5;
}

.toast-close {
  width: 20px;
  height: 20px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: transparent;
  border: none;
  color: var(--color-text-tertiary);
  cursor: pointer;
  flex-shrink: 0;
}

/* 类型样式 */
.toast-success {
  border-left: 4px solid var(--color-success-500);
}

.toast-error {
  border-left: 4px solid var(--color-error-500);
}

.toast-warning {
  border-left: 4px solid var(--color-warning-500);
}

.toast-info {
  border-left: 4px solid var(--color-info-500);
}
```

**动画**

```css
@keyframes toastEnter {
  from {
    opacity: 0;
    transform: translateY(-20px) scale(0.95);
  }
  to {
    opacity: 1;
    transform: translateY(0) scale(1);
  }
}

@keyframes toastExit {
  from {
    opacity: 1;
    transform: translateY(0) scale(1);
  }
  to {
    opacity: 0;
    transform: translateY(-10px) scale(0.95);
  }
}
```

---

### 2.7 Status Indicator 状态指示器

#### 状态类型

```typescript
interface StatusIndicatorProps {
  status: 'online' | 'offline' | 'warning' | 'error' | 'pending' | 'unknown';
  size: 'sm' | 'md' | 'lg';
  pulse: boolean;
  label: string;
}
```

**状态颜色映射**

| 状态 | 颜色 | 用途 |
|------|------|------|
| online | #00FF66 | 在线/正常/活跃 |
| offline | #6A6A7A | 离线/未连接 |
| warning | #FFB800 | 警告/需要注意 |
| error | #FF0000 | 错误/故障 |
| pending | #00AFFF | 处理中/等待 |
| unknown | #4A4A5A | 未知/未确定 |

**样式定义**

```css
.status-indicator {
  display: inline-flex;
  align-items: center;
  gap: 8px;
}

.status-dot {
  border-radius: 50%;
  flex-shrink: 0;
}

.status-dot-sm { width: 8px; height: 8px; }
.status-dot-md { width: 10px; height: 10px; }
.status-dot-lg { width: 12px; height: 12px; }

.status-dot-online { background: var(--color-success-500); }
.status-dot-offline { background: var(--color-text-tertiary); }
.status-dot-warning { background: var(--color-warning-500); }
.status-dot-error { background: var(--color-error-500); }
.status-dot-pending { background: var(--color-info-500); }
.status-dot-unknown { background: var(--color-text-disabled); }

/* 脉冲动画 */
.status-dot-pulse::after {
  content: '';
  position: absolute;
  inset: -4px;
  border-radius: 50%;
  background: inherit;
  opacity: 0.4;
  animation: pulse 2s ease-out infinite;
}

@keyframes pulse {
  0% {
    transform: scale(1);
    opacity: 0.4;
  }
  100% {
    transform: scale(2.5);
    opacity: 0;
  }
}

.status-label {
  font-size: var(--font-size-sm);
  color: var(--color-text-secondary);
}
```

---

### 2.8 SLA Gauge SLA仪表盘

#### 组件定义

```typescript
interface SLAGaugeProps {
  value: number;        // 0-100
  target: number;       // 目标值
  size: 'sm' | 'md' | 'lg';
  showLabel: boolean;
  label: string;
}
```

**圆形仪表盘**

```css
.sla-gauge {
  position: relative;
  display: inline-flex;
  flex-direction: column;
  align-items: center;
}

.sla-gauge-svg {
  transform: rotate(-90deg);
}

.sla-gauge-track {
  fill: none;
  stroke: var(--color-bg-tertiary);
  stroke-width: 8;
  stroke-linecap: round;
}

.sla-gauge-fill {
  fill: none;
  stroke-width: 8;
  stroke-linecap: round;
  transition: stroke-dashoffset 800ms ease-out;
}

.sla-gauge-fill-excellent {
  stroke: var(--color-success-500);
}

.sla-gauge-fill-good {
  stroke: var(--color-primary-500);
}

.sla-gauge-fill-warning {
  stroke: var(--color-warning-500);
}

.sla-gauge-fill-critical {
  stroke: var(--color-error-500);
}

.sla-gauge-value {
  position: absolute;
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%);
  font-family: var(--font-family-mono);
  font-size: 1.5rem;
  font-weight: 600;
  color: var(--color-text-primary);
}

.sla-gauge-label {
  margin-top: 8px;
  font-size: var(--font-size-sm);
  color: var(--color-text-secondary);
}

.sla-gauge-target {
  margin-top: 4px;
  font-size: var(--font-size-xs);
  color: var(--color-text-tertiary);
}
```

**线性进度条**

```css
.sla-bar {
  width: 100%;
  height: 8px;
  background: var(--color-bg-tertiary);
  border-radius: var(--radius-full);
  overflow: hidden;
}

.sla-bar-fill {
  height: 100%;
  border-radius: var(--radius-full);
  transition: width 600ms ease-out;
}
```

---

### 2.9 Risk Score Bar 风险评分条

#### 组件定义

```typescript
interface RiskScoreBarProps {
  score: number;        // 0-100
  showLabel: boolean;
  size: 'sm' | 'md' | 'lg';
}
```

**风险等级定义**

| 分数范围 | 等级 | 颜色 | 描述 |
|----------|------|------|------|
| 0-20 | Critical | #FF0000 | 严重风险 |
| 21-40 | High | #FF6B35 | 高风险 |
| 41-60 | Medium | #FFB800 | 中等风险 |
| 61-80 | Low | #00AFFF | 低风险 |
| 81-100 | Minimal | #00FF66 | 极低风险 |

**样式定义**

```css
.risk-score {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.risk-score-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.risk-score-label {
  font-size: var(--font-size-sm);
  color: var(--color-text-secondary);
}

.risk-score-value {
  font-family: var(--font-family-mono);
  font-size: var(--font-size-lg);
  font-weight: 600;
}

.risk-score-bar {
  height: 12px;
  background: linear-gradient(
    90deg,
    #FF0000 0%,
    #FF6B35 25%,
    #FFB800 50%,
    #00AFFF 75%,
    #00FF66 100%
  );
  border-radius: var(--radius-full);
  position: relative;
}

.risk-score-marker {
  position: absolute;
  top: -4px;
  width: 20px;
  height: 20px;
  background: var(--color-bg-secondary);
  border: 3px solid var(--color-text-primary);
  border-radius: 50%;
  transform: translateX(-50%);
  box-shadow: var(--shadow-md);
  transition: left 500ms ease-out;
}

.risk-score-legend {
  display: flex;
  justify-content: space-between;
  font-size: var(--font-size-xs);
  color: var(--color-text-tertiary);
}
```

---

### 2.10 Token Flow Diagram 代币流动图

#### 组件定义

```typescript
interface TokenFlowDiagramProps {
  nodes: FlowNode[];
  edges: FlowEdge[];
  animated: boolean;
  interactive: boolean;
}

interface FlowNode {
  id: string;
  type: 'source' | 'transform' | 'destination' | 'pool';
  label: string;
  value?: number;
  token?: string;
  position: { x: number; y: number };
}

interface FlowEdge {
  from: string;
  to: string;
  value: number;
  token: string;
  animated: boolean;
}
```

**节点样式**

```css
.flow-node {
  position: absolute;
  padding: 16px 20px;
  background: var(--color-bg-secondary);
  border: 1px solid var(--color-border-primary);
  border-radius: var(--radius-lg);
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  transition: var(--transition-state);
}

.flow-node:hover {
  border-color: var(--color-primary-500);
  box-shadow: var(--shadow-glow-primary);
}

.flow-node-source {
  border-color: var(--color-success-500);
}

.flow-node-destination {
  border-color: var(--color-accent-500);
}

.flow-node-pool {
  border-radius: var(--radius-full);
  padding: 20px 24px;
}

.flow-node-icon {
  width: 40px;
  height: 40px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--color-bg-tertiary);
  border-radius: var(--radius-md);
}

.flow-node-label {
  font-size: var(--font-size-sm);
  font-weight: 500;
  color: var(--color-text-primary);
}

.flow-node-value {
  font-family: var(--font-family-mono);
  font-size: var(--font-size-lg);
  font-weight: 600;
  color: var(--color-primary-500);
}

.flow-node-token {
  font-size: var(--font-size-xs);
  color: var(--color-text-tertiary);
  text-transform: uppercase;
}
```

**连接线样式**

```css
.flow-edge {
  stroke: var(--color-border-primary);
  stroke-width: 2;
  fill: none;
  transition: stroke 200ms ease;
}

.flow-edge-animated {
  stroke: var(--color-primary-500);
  stroke-dasharray: 8 4;
  animation: flowAnimation 1s linear infinite;
}

@keyframes flowAnimation {
  from {
    stroke-dashoffset: 12;
  }
  to {
    stroke-dashoffset: 0;
  }
}

.flow-edge-label {
  font-family: var(--font-family-mono);
  font-size: var(--font-size-xs);
  fill: var(--color-text-secondary);
}

.flow-edge-value {
  font-family: var(--font-family-mono);
  font-size: var(--font-size-sm);
  font-weight: 500;
  fill: var(--color-primary-500);
}
```

---

## 3. 布局系统

### 3.1 网格系统

#### 基础网格

```css
/* 12列网格系统 */
.grid {
  display: grid;
  grid-template-columns: repeat(12, 1fr);
  gap: var(--space-6);
}

/* 列宽定义 */
.col-1  { grid-column: span 1; }
.col-2  { grid-column: span 2; }
.col-3  { grid-column: span 3; }
.col-4  { grid-column: span 4; }
.col-5  { grid-column: span 5; }
.col-6  { grid-column: span 6; }
.col-7  { grid-column: span 7; }
.col-8  { grid-column: span 8; }
.col-9  { grid-column: span 9; }
.col-10 { grid-column: span 10; }
.col-11 { grid-column: span 11; }
.col-12 { grid-column: span 12; }

/* 间隙变体 */
.gap-0  { gap: 0; }
.gap-2  { gap: var(--space-2); }
.gap-4  { gap: var(--space-4); }
.gap-6  { gap: var(--space-6); }
.gap-8  { gap: var(--space-8); }
.gap-10 { gap: var(--space-10); }
.gap-12 { gap: var(--space-12); }
```

#### Flexbox 工具类

```css
/* Flex容器 */
.flex { display: flex; }
.inline-flex { display: inline-flex; }

/* 方向 */
.flex-row    { flex-direction: row; }
.flex-col    { flex-direction: column; }
.flex-row-reverse { flex-direction: row-reverse; }
.flex-col-reverse { flex-direction: column-reverse; }

/* 换行 */
.flex-wrap     { flex-wrap: wrap; }
.flex-nowrap   { flex-wrap: nowrap; }

/* 对齐 */
.items-start   { align-items: flex-start; }
.items-center  { align-items: center; }
.items-end     { align-items: flex-end; }
.items-stretch { align-items: stretch; }

.justify-start   { justify-content: flex-start; }
.justify-center  { justify-content: center; }
.justify-end     { justify-content: flex-end; }
.justify-between { justify-content: space-between; }
.justify-around  { justify-content: space-around; }

/* Flex项 */
.flex-1 { flex: 1 1 0%; }
.flex-auto { flex: 1 1 auto; }
.flex-none { flex: none; }

.flex-grow { flex-grow: 1; }
.flex-shrink { flex-shrink: 1; }
```

---

### 3.2 断点定义

```css
/* 断点定义 */
--breakpoint-xs: 0;       /* 手机竖屏 */
--breakpoint-sm: 640px;   /* 手机横屏/小平板 */
--breakpoint-md: 768px;   /* 平板 */
--breakpoint-lg: 1024px;  /* 小桌面 */
--breakpoint-xl: 1280px;  /* 桌面 */
--breakpoint-2xl: 1536px; /* 大桌面 */
```

**响应式前缀**

| 前缀 | 断点 | CSS媒体查询 |
|------|------|-------------|
| (无) | 0+ | 默认 |
| sm: | 640px+ | `@media (min-width: 640px)` |
| md: | 768px+ | `@media (min-width: 768px)` |
| lg: | 1024px+ | `@media (min-width: 1024px)` |
| xl: | 1280px+ | `@media (min-width: 1280px)` |
| 2xl: | 1536px+ | `@media (min-width: 1536px)` |

**使用示例**

```html
<!-- 响应式列宽 -->
<div class="col-12 md:col-6 lg:col-4">
  <!-- 手机: 全宽, 平板: 半宽, 桌面: 1/3宽 -->
</div>

<!-- 响应式显示 -->
<div class="hidden md:block">
  <!-- 平板及以上显示 -->
</div>
```

---

### 3.3 容器规范

```css
/* 容器 */
.container {
  width: 100%;
  margin-left: auto;
  margin-right: auto;
  padding-left: var(--space-6);
  padding-right: var(--space-6);
}

/* 容器最大宽度 */
.container-sm { max-width: 640px; }
.container-md { max-width: 768px; }
.container-lg { max-width: 1024px; }
.container-xl { max-width: 1280px; }
.container-2xl { max-width: 1536px; }

/* 全宽容器 */
.container-full {
  max-width: none;
}

/* 响应式容器 */
@media (min-width: 640px) {
  .container { max-width: 640px; }
}

@media (min-width: 768px) {
  .container { max-width: 768px; }
}

@media (min-width: 1024px) {
  .container { max-width: 1024px; }
}

@media (min-width: 1280px) {
  .container { max-width: 1280px; }
}

@media (min-width: 1536px) {
  .container { max-width: 1536px; }
}
```

---

### 3.4 响应式策略

#### 移动优先原则

```css
/* 基础样式 - 移动优先 */
.component {
  padding: 16px;
  font-size: 14px;
}

/* 平板增强 */
@media (min-width: 768px) {
  .component {
    padding: 24px;
    font-size: 16px;
  }
}

/* 桌面增强 */
@media (min-width: 1024px) {
  .component {
    padding: 32px;
  }
}
```

#### 响应式模式

| 模式 | 描述 | 使用场景 |
|------|------|----------|
| Stack | 垂直堆叠 | 移动端默认布局 |
| Side-by-side | 水平排列 | 平板及以上 |
| Collapse | 收起为抽屉 | 导航、筛选器 |
| Reorder | 重新排序 | 内容优先级调整 |
| Resize | 尺寸调整 | 图表、图片 |
| Hide | 隐藏元素 | 非关键内容 |

---

## 4. 模式库

### 4.1 表单模式

#### 表单布局

```
┌─────────────────────────────────────────┐
│ Form Title                              │
│ Form description text...                │
├─────────────────────────────────────────┤
│                                         │
│  Label *                                │ ← 必填标记
│  ┌─────────────────────────────────┐    │
│  │ Placeholder text               │    │ ← 输入框
│  └─────────────────────────────────┘    │
│  Helper text or error message           │ ← 辅助/错误文本
│                                         │
│  ┌─────────────┐ ┌─────────────┐        │ ← 多列布局
│  │ Field 1     │ │ Field 2     │        │
│  └─────────────┘ └─────────────┘        │
│                                         │
│  [Cancel]              [Submit]         │ ← 操作按钮
│                                         │
└─────────────────────────────────────────┘
```

**表单组件规范**

```css
.form-group {
  margin-bottom: 24px;
}

.form-label {
  display: block;
  margin-bottom: 8px;
  font-size: var(--font-size-sm);
  font-weight: 500;
  color: var(--color-text-primary);
}

.form-label-required::after {
  content: ' *';
  color: var(--color-error-500);
}

.form-helper {
  margin-top: 6px;
  font-size: var(--font-size-xs);
  color: var(--color-text-tertiary);
}

.form-error {
  margin-top: 6px;
  font-size: var(--font-size-xs);
  color: var(--color-error-500);
  display: flex;
  align-items: center;
  gap: 6px;
}

.form-row {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 24px;
}

.form-actions {
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  margin-top: 32px;
  padding-top: 24px;
  border-top: 1px solid var(--color-border-secondary);
}
```

---

### 4.2 列表模式

#### 列表变体

**标准列表**
```
┌─────────────────────────────────────────┐
│ ○ Item 1                    Action      │
├─────────────────────────────────────────┤
│ ○ Item 2                    Action      │
├─────────────────────────────────────────┤
│ ○ Item 3                    Action      │
└─────────────────────────────────────────┘
```

**卡片列表**
```
┌─────────────┐ ┌─────────────┐ ┌─────────────┐
│  [Icon]     │ │  [Icon]     │ │  [Icon]     │
│  Title      │ │  Title      │ │  Title      │
│  Description│ │  Description│ │  Description│
│  [Action]   │ │  [Action]   │ │  [Action]   │
└─────────────┘ └─────────────┘ └─────────────┘
```

**数据列表**
```
┌─────────────────────────────────────────┐
│ Name          Status    Date      Action│ ← 表头
├─────────────────────────────────────────┤
│ Item 1        ● Active  2024-01   ⋯    │
├─────────────────────────────────────────┤
│ Item 2        ○ Pending 2024-01   ⋯    │
└─────────────────────────────────────────┘
```

---

### 4.3 详情模式

#### 详情页面结构

```
┌─────────────────────────────────────────┐
│ ← Back to List          [Edit] [Delete] │ ← 导航和操作
├─────────────────────────────────────────┤
│                                         │
│  [Icon] Title                           │ ← 标题区
│  Subtitle description                   │
│                                         │
├─────────────────────────────────────────┤
│                                         │
│  ┌─────────────┐ ┌───────────────────┐  │
│  │ Info Card   │ │ Main Content      │  │ ← 两栏布局
│  │             │ │                   │  │
│  │ Key: Value  │ │ Section 1         │  │
│  │ Key: Value  │ │ ───────────────   │  │
│  │ Key: Value  │ │ Content...        │  │
│  │             │ │                   │  │
│  │ [Actions]   │ │ Section 2         │  │
│  │             │ │ ───────────────   │  │
│  └─────────────┘ │ Content...        │  │
│                  │                   │  │
│                  └───────────────────┘  │
│                                         │
└─────────────────────────────────────────┘
```

---

### 4.4 空状态模式

```
┌─────────────────────────────────────────┐
│                                         │
│              [Illustration]             │
│                                         │
│           Title (H3)                    │
│                                         │
│    Description text explaining          │
│    what the user can do next...         │
│                                         │
│         [Primary Action]                │
│                                         │
└─────────────────────────────────────────┘
```

**样式定义**

```css
.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 64px 24px;
  text-align: center;
}

.empty-state-icon {
  width: 80px;
  height: 80px;
  margin-bottom: 24px;
  color: var(--color-text-tertiary);
}

.empty-state-title {
  font-size: var(--font-size-xl);
  font-weight: 600;
  color: var(--color-text-primary);
  margin-bottom: 12px;
}

.empty-state-description {
  font-size: var(--font-size-base);
  color: var(--color-text-secondary);
  max-width: 400px;
  margin-bottom: 24px;
  line-height: 1.6;
}
```

---

### 4.5 错误模式

#### 页面级错误

```
┌─────────────────────────────────────────┐
│                                         │
│              [Error Icon]               │
│                                         │
│              404 / 500                  │
│           Page Not Found                │
│                                         │
│    The page you're looking for          │
│    doesn't exist or has been moved.     │
│                                         │
│      [Go Home]    [Contact Support]     │
│                                         │
└─────────────────────────────────────────┘
```

#### 组件级错误

```
┌─────────────────────────────────────────┐
│ ⚠️ Error loading data                   │
│                                         │
│ Something went wrong. Please try again  │
│ or contact support if the problem       │
│ persists.                               │
│                                         │
│ [Retry]            [Contact Support]    │
└─────────────────────────────────────────┘
```

---

### 4.6 加载模式

#### 骨架屏

```css
.skeleton {
  background: linear-gradient(
    90deg,
    var(--color-bg-tertiary) 25%,
    var(--color-bg-elevated) 50%,
    var(--color-bg-tertiary) 75%
  );
  background-size: 200% 100%;
  border-radius: var(--radius-md);
  animation: skeleton-loading 1.5s ease-in-out infinite;
}

@keyframes skeleton-loading {
  0% { background-position: 200% 0; }
  100% { background-position: -200% 0; }
}

.skeleton-text {
  height: 1em;
  margin-bottom: 0.5em;
}

.skeleton-text:last-child {
  width: 80%;
}

.skeleton-avatar {
  width: 48px;
  height: 48px;
  border-radius: 50%;
}

.skeleton-card {
  height: 200px;
}
```

#### 加载指示器

```css
/* 旋转指示器 */
.spinner {
  width: 24px;
  height: 24px;
  border: 2px solid var(--color-bg-tertiary);
  border-top-color: var(--color-primary-500);
  border-radius: 50%;
  animation: spin 0.8s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}

/* 脉冲指示器 */
.pulse-loader {
  display: flex;
  gap: 4px;
}

.pulse-loader-dot {
  width: 8px;
  height: 8px;
  background: var(--color-primary-500);
  border-radius: 50%;
  animation: pulse-dot 1.4s ease-in-out infinite;
}

.pulse-loader-dot:nth-child(2) { animation-delay: 0.2s; }
.pulse-loader-dot:nth-child(3) { animation-delay: 0.4s; }

@keyframes pulse-dot {
  0%, 80%, 100% { transform: scale(0.6); opacity: 0.5; }
  40% { transform: scale(1); opacity: 1; }
}
```

---

## 5. 使用指南

### 5.1 组件使用原则

#### 一致性原则
- 使用组件库中的组件，避免自定义样式
- 遵循组件的变体和状态定义
- 保持交互模式的一致性

#### 层次原则
- 使用颜色、字重建立视觉层次
- 重要操作使用 Primary Button
- 次要操作使用 Secondary 或 Ghost Button

#### 反馈原则
- 所有交互操作提供即时反馈
- 加载状态明确显示
- 错误状态清晰传达

#### 简洁原则
- 每个页面只有一个主要行动号召
- 避免过多的颜色和样式
- 留白是设计的一部分

---

### 5.2 布局最佳实践

#### 内容密度
- 标准页面：舒适密度，24-32px 间距
- 数据密集型：紧凑密度，16-20px 间距
- 展示型：宽松密度，40-64px 间距

#### 视觉节奏
- 相关元素靠近（接近性原则）
- 使用一致的间距建立节奏
- 对齐所有元素到网格

#### 响应式考虑
- 移动优先设计
- 触摸目标最小 44px
- 避免水平滚动

---

### 5.3 可访问性指南

#### 颜色对比度
- 正常文字：对比度 ≥ 4.5:1
- 大文字（18px+）：对比度 ≥ 3:1
- 交互元素：对比度 ≥ 3:1

#### 键盘导航
- 所有交互元素可聚焦
- 焦点状态清晰可见
- 合理的Tab顺序

#### 屏幕阅读器
- 所有图片提供 alt 文本
- 表单元素关联 label
- 使用语义化 HTML

#### 动画
- 支持 `prefers-reduced-motion`
- 关键信息不依赖动画传达
- 动画时长不超过 500ms

```css
@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
  }
}
```

---

### 5.4 性能考虑

#### CSS 优化
- 使用 CSS 变量便于主题切换
- 避免过度嵌套选择器
- 使用 transform 和 opacity 进行动画

#### 图片优化
- 使用 WebP 格式
- 提供响应式图片
- 懒加载非首屏图片

#### 字体优化
- 使用 font-display: swap
- 预加载关键字体
- 限制字体变体数量

```css
@font-face {
  font-family: 'Inter';
  src: url('/fonts/Inter.woff2') format('woff2');
  font-weight: 400 700;
  font-display: swap;
}
```

#### JavaScript 优化
- 组件按需加载
- 使用 Intersection Observer 进行懒加载
- 防抖/节流高频事件

---

## 附录

### A. 设计令牌快速参考

| 类别 | 变量 | 值 |
|------|------|-----|
| 主背景 | `--bg-page` | #0A0A0F |
| 卡片背景 | `--bg-card` | #12121A |
| 主文字 | `--text-primary` | #FFFFFF |
| 次文字 | `--text-secondary` | #A0A0B0 |
| 主边框 | `--border-default` | #2A2A3A |
| 主品牌色 | `--color-primary-500` | #0066FF |
| 强调色 | `--color-accent-500` | #00FFF5 |
| 成功色 | `--color-success-500` | #00FF66 |
| 警告色 | `--color-warning-500` | #FFB800 |
| 错误色 | `--color-error-500` | #FF0000 |

### B. 组件尺寸快速参考

| 组件 | 小 | 中 | 大 |
|------|-----|-----|-----|
| Button | 28px | 40px | 48px |
| Input | 36px | 44px | 52px |
| Card Padding | 16px | 24px | 32px |
| Modal Width | 400px | 560px | 720px |

### C. 断点快速参考

| 断点 | 宽度 | 目标设备 |
|------|------|----------|
| sm | 640px | 手机横屏 |
| md | 768px | 平板 |
| lg | 1024px | 小桌面 |
| xl | 1280px | 桌面 |
| 2xl | 1536px | 大桌面 |

---

*NeutralNet Design System v1.0.0*
*Last Updated: 2024*

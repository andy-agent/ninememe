# NeutralNet V9 网站结构文档

## 结构选型：Narrative Landing + System Console

**选型理由**：

NeutralNet是一个复杂的跨主权AI基础设施协议，需要同时满足：
1. **叙事需求**：向投资人、合作伙伴清晰传达价值主张
2. **产品需求**：向Host、Dev、企业展示可运营的控制台
3. **技术需求**：展示架构深度和工程实力

Narrative Landing + System Console 结构能够同时满足这三层需求。

---

## 路由结构

```
/                           → 叙事型首页（电影级3D视觉大片）
├── /architecture           → 动画结构展示（可交互切面）
├── /host                   → Host经济模型（SLA/收益/风险池）
├── /tokenomics             → 双代币系统可视化
├── /security               → Iron Dome 2.0交互图
├── /docs                   → Developer-first文档（SDK/Quickstart）
└── /dashboard              → 产品控制台（生产级IA）
    ├── /overview           → 控制台概览
    ├── /projects           → 项目与环境管理
    ├── /endpoints          → 端点管理
    ├── /sessions           → 会话追踪
    ├── /policy-studio      → 策略工作室
    ├── /evidence-vault     → 证据库
    ├── /incidents          → 事件与RCA
    ├── /risk-pool          → 风险池管理
    ├── /settlements        → 结算与对账
    ├── /billing            → 账单与发票
    ├── /agents             → Agent经济体
    ├── /hosts              → Host门户
    ├── /rbac               → 权限管理
    └── /audit-logs         → 审计日志
```

---

## 页面详细设计

### 1. 首页 `/`

**目标**：震撼开场，传达核心价值

**Sections**:
1. **Hero Section**
   - 电影级3D地球可视化（主权碎片化）
   - 标题："为分裂的世界建造AI基础设施"
   - 副标题：跨主权AI访问与结算网络
   - CTA："探索架构" / "进入控制台"

2. **Problem Statement**
   - AI主权碎片化可视化
   - 四个障碍：注册/支付/网络/风控
   - 数据：受影响的Agent数量、被阻断的服务

3. **Solution Overview**
   - 8个叙事章节快速预览
   - 水平滚动卡片
   - 点击跳转详细章节

4. **Key Metrics**
   - 实时网络数据
   - Host数量、Agent数量、交易量
   - 动态更新

5. **Trust Signals**
   - 合作伙伴Logo
   - 安全认证
   - 合规说明

6. **CTA Section**
   - "成为Host" / "接入SDK" / "企业咨询"

---

### 2. 架构页 `/architecture`

**目标**：清晰展示技术架构

**Sections**:
1. **Architecture Hero**
   - 3D分层架构可视化
   - L0/L1/L2三层展示

2. **Layer Details**
   - 每层的技术细节
   - 交互式展开
   - 数据流动画

3. **Component Diagram**
   - 系统组件关系图
   - 可点击探索

4. **Data Flow**
   - 请求生命周期
   - 从SDK到响应的完整流程

5. **Tech Stack**
   - 技术栈展示
   - 开源组件说明

---

### 3. Host页 `/host`

**目标**：吸引Host加入，展示收益模型

**Sections**:
1. **Host Hero**
   - "成为AI基础设施的房东"
   - 收益计算器

2. **How It Works**
   - 三步流程：安装 → 运行 → 收益
   - 可视化流程

3. **Earnings Model**
   - 收益构成：带宽 + 账号托管 + 申诉服务
   - 收益模拟器

4. **Risk Protection**
   - Iron Dome保护
   - 法律免责
   - 风险池保险

5. **SLA & Requirements**
   - 硬件要求
   - 网络要求
   - SLA承诺

6. **Host Testimonials**
   - 现有Host评价
   - 收益展示

7. **Apply CTA**
   - 申请成为Host表单

---

### 4. 代币经济页 `/tokenomics`

**目标**：清晰解释双代币模型

**Sections**:
1. **Tokenomics Hero**
   - NEUT + NC双轨可视化
   - 代币用途对比

2. **NEUT Token**
   - 治理代币详解
   - 质押机制
   - 价值捕获

3. **NC Credits**
   - 结算点数详解
   - 使用场景
   - 与法币锚定

4. **Token Flow**
   - 代币流转图
   - 从用户到Host的完整路径

5. **Economic Model**
   - 通缩机制
   - 回购销毁
   - 风险池资金

6. **Distribution**
   - 代币分配饼图
   - 解锁时间表

---

### 5. 安全页 `/security`

**目标**：展示Iron Dome 2.0安全体系

**Sections**:
1. **Security Hero**
   - Iron Dome可视化
   - 多层防护展示

2. **Threat Landscape**
   - 威胁类型
   - 攻击向量

3. **Defense Layers**
   - 五维感知
   - 三级熔断
   - 交互式展示

4. **Evidence Chain**
   - 可审计证据链
   - 签名验证

5. **Risk Pool**
   - 保险化机制
   - 赔付流程

6. **Compliance**
   - 法律架构
   - 合规认证

---

### 6. 文档页 `/docs`

**目标**：开发者快速上手

**Sections**:
1. **Docs Hero**
   - 快速开始
   - 语言选择

2. **SDK Documentation**
   - 安装指南
   - API参考
   - 代码示例

3. **API Reference**
   - 端点列表
   - 请求/响应格式
   - 错误码

4. **Tutorials**
   - 分步教程
   - 示例项目

5. **FAQ**
   - 常见问题

---

### 7. 控制台 `/dashboard`

**目标**：生产级运营管理

**模块设计**：

#### 7.1 概览 `/dashboard/overview`
- 全局KPI仪表盘
- 网络健康状态
- 实时交易流
- 告警通知

#### 7.2 项目 `/dashboard/projects`
- 项目列表
- 环境管理
- 隔离配置

#### 7.3 端点 `/dashboard/endpoints`
- 端点列表
- 性能指标
- 健康状态

#### 7.4 会话 `/dashboard/sessions`
- 会话列表
- 详细追踪
- 性能分析

#### 7.5 策略工作室 `/dashboard/policy-studio`
- 策略编辑器
- 版本管理
- 哈希签名

#### 7.6 证据库 `/dashboard/evidence-vault`
- 证据列表
- 验证工具
- 仲裁支持

#### 7.7 事件 `/dashboard/incidents`
- 事件列表
- RCA分析
- 赔付管理

#### 7.8 风险池 `/dashboard/risk-pool`
- 池状态
- 赔付历史
- 规则配置

#### 7.9 结算 `/dashboard/settlements`
- 批次管理
- 对账工具
- 支付状态

#### 7.10 账单 `/dashboard/billing`
- 发票列表
- 用量报告
- 支付方式

#### 7.11 Agent `/dashboard/agents`
- Agent列表
- 声誉评分
- 能力市场

#### 7.12 Host `/dashboard/hosts`
- Host列表
- SLA监控
- 收益管理

#### 7.13 权限 `/dashboard/rbac`
- 用户管理
- 角色配置
- 权限矩阵

#### 7.14 审计 `/dashboard/audit-logs`
- 日志列表
- 搜索过滤
- 导出工具

---

## 导航系统

### 主导航

```
[Logo]  架构  Host  Tokenomics  Security  Docs  [Console]
```

### 控制台导航

```
┌─────────────────────────────────────────────────────────┐
│ [Logo]  NeutralNet Console                    [User] ⚙️ │
├──────────┬──────────────────────────────────────────────┤
│ Overview │                                              │
│ Projects │                                              │
│ Endpoints│           Main Content Area                  │
│ Sessions │                                              │
│ Policy   │                                              │
│ Evidence │                                              │
│ Incidents│                                              │
│ Risk Pool│                                              │
│ Settle   │                                              │
│ Billing  │                                              │
│ Agents   │                                              │
│ Hosts    │                                              │
│ RBAC     │                                              │
│ Audit    │                                              │
└──────────┴──────────────────────────────────────────────┘
```

### 面包屑导航

```
Home > Dashboard > Risk Pool > Claims
```

### 语言切换

```
[ZH / EN]  语言切换器，全局可用
```

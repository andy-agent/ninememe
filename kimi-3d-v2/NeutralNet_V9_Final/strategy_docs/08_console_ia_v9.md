# NeutralNet V9 System Console IA文档

## 控制台目标

> 让NeutralNet看起来像"可运营的协议系统"

面向用户：Ops / Security / Finance / Host / Dev

---

## 核心模块

### 1. Projects & Environments（项目与环境）

**功能**：多租户项目隔离

```typescript
interface ProjectsModule {
  // 项目列表
  list: {
    columns: ['name', 'id', 'environment', 'created', 'status'];
    actions: ['view', 'edit', 'delete', 'duplicate'];
  };
  
  // 项目详情
  detail: {
    tabs: ['overview', 'endpoints', 'sessions', 'settings'];
    overview: {
      metrics: ['total_sessions', 'bandwidth_used', 'cost_nc'];
      charts: ['usage_trend', 'cost_breakdown'];
    };
  };
  
  // 环境管理
  environments: {
    types: ['production', 'staging', 'development'];
    isolation: 'complete';
    settings: ['rate_limits', 'policy_overrides', 'alert_rules'];
  };
}
```

**协议语义**：
- 项目ID：唯一标识
- 环境隔离：零信任边界
- 策略继承与覆盖

---

### 2. Endpoints（端点管理）

**功能**：端点列表与性能监控

```typescript
interface EndpointsModule {
  // 端点列表
  list: {
    columns: [
      'id',
      'region',
      'tier',
      'type',
      'status',
      'latency_p95',
      'success_rate',
      'load'
    ];
    filters: ['region', 'tier', 'type', 'status'];
    actions: ['view', 'drain', 'restart', 'decommission'];
  };
  
  // 端点详情
  detail: {
    header: {
      status_badge: 'realtime';
      health_score: '0-100';
      sla_compliance: 'percentage';
    };
    tabs: [
      'performance',
      'configuration',
      'logs',
      'incidents'
    ];
    performance: {
      charts: [
        'latency_distribution',
        'throughput',
        'error_rate',
        'resource_usage'
      ];
    };
    configuration: {
      fields: [
        'relay_config',
        'exit_policy',
        'rate_limits',
        'hash_signature'
      ];
    };
  };
}
```

**协议语义**：
- 配置哈希：可验证
- 签名状态：已签名/待签名/过期
- SLA合规：实时计算

---

### 3. Sessions（会话追踪）

**功能**：会话列表与详细追踪

```typescript
interface SessionsModule {
  // 会话列表
  list: {
    columns: [
      'session_id',
      'project',
      'endpoint',
      'tier',
      'status',
      'duration',
      'cost_nc',
      'started_at'
    ];
    filters: ['status', 'tier', 'project', 'time_range'];
    actions: ['view', 'trace', 'terminate'];
  };
  
  // 会话详情
  detail: {
    header: {
      session_id: 'string';
      status: 'active' | 'closed' | 'failed';
      budget: { allocated: number; used: number; remaining: number };
    };
    tabs: ['overview', 'trace', 'logs', 'receipt'];
    trace: {
      visualization: 'waterfall';
      steps: [
        'discovery',
        'handshake',
        'routing',
        'execution',
        'settlement'
      ];
      timing: 'per_step_ms';
    };
    receipt: {
      fields: [
        'session_hash',
        'routing_proof',
        'cost_breakdown',
        'signature'
      ];
      verification: 'verifiable';
    };
  };
}
```

**协议语义**：
- 会话哈希：唯一标识
- 路由证明：可验证路径
- 审计回执：签名确认

---

### 4. Policy Studio（策略工作室）

**功能**：策略资产管理

```typescript
interface PolicyStudioModule {
  // 策略列表
  list: {
    columns: [
      'policy_id',
      'name',
      'type',
      'version',
      'hash',
      'status',
      'updated_at'
    ];
    types: [
      'routing',
      'rate_limit',
      'access_control',
      'risk_threshold'
    ];
  };
  
  // 策略编辑器
  editor: {
    modes: ['visual', 'json', 'yaml'];
    validation: 'realtime';
    preview: 'affected_endpoints';
  };
  
  // 版本管理
  versions: {
    history: 'full';
    compare: 'diff_view';
    rollback: 'one_click';
  };
  
  // 签名与审计
  signature: {
    hash_algorithm: 'SHA-256';
    signature_type: 'ECDSA';
    verification: 'public_key';
  };
}
```

**协议语义**：
- 策略哈希：内容寻址
- 版本签名：不可篡改
- 审计日志：完整历史

---

### 5. Evidence Vault（证据库）

**功能**：证据存储与验证

```typescript
interface EvidenceVaultModule {
  // 证据列表
  list: {
    columns: [
      'evidence_id',
      'type',
      'session_id',
      'timestamp',
      'hash',
      'verified'
    ];
    types: [
      'traffic_sample',
      'config_snapshot',
      'signature_proof',
      'audit_log'
    ];
  };
  
  // 证据详情
  detail: {
    metadata: {
      created: 'timestamp';
      creator: 'node_id';
      chain: 'evidence_chain';
    };
    content: {
      format: 'raw' | 'parsed';
      size: 'bytes';
      hash: 'SHA-256';
    };
    verification: {
      status: 'verified' | 'pending' | 'failed';
      method: 'signature' | 'merkle_proof';
      verifier: 'node_id';
    };
  };
  
  // 仲裁支持
  arbitration: {
    export: 'bundle';
    format: 'pdf' | 'json';
    timestamp: 'trusted';
  };
}
```

**协议语义**：
- 证据哈希：防篡改
- 签名链：可追溯
- 仲裁包：法庭可用

---

### 6. Incidents & RCA（事件与根因）

**功能**：事件管理与根因分析

```typescript
interface IncidentsModule {
  // 事件列表
  list: {
    columns: [
      'incident_id',
      'severity',
      'type',
      'affected_endpoints',
      'started_at',
      'resolved_at',
      'status'
    ];
    severity: ['critical', 'high', 'medium', 'low'];
    filters: ['severity', 'type', 'status', 'time_range'];
  };
  
  // 事件详情
  detail: {
    header: {
      severity_badge: 'colored';
      duration: 'calculated';
      impact_summary: 'text';
    };
    tabs: ['timeline', 'rca', 'affected', 'resolution'];
    timeline: {
      events: 'chronological';
      auto_generated: true;
      manual_edit: 'permitted';
    };
    rca: {
      root_cause: 'text';
      contributing_factors: 'list';
      evidence_links: 'to_vault';
    };
    resolution: {
      actions_taken: 'list';
      prevention_measures: 'list';
      follow_up: 'tasks';
    };
  };
  
  // 赔付管理
  payout: {
    eligibility: 'auto_calculated';
    amount: 'based_on_sla';
    status: 'pending' | 'approved' | 'paid';
    transaction_hash: 'string';
  };
}
```

**协议语义**：
- 事件ID：唯一标识
- RCA签名：责任人确认
- 赔付交易：链上可验证

---

### 7. Risk Pool（风险池）

**功能**：偿付能力与赔付管理

```typescript
interface RiskPoolModule {
  // 池概览
  overview: {
    metrics: {
      total_balance: 'NC';
      total_capacity: 'NC';
      utilization_rate: 'percentage';
      projected_runway: 'days';
    };
    charts: [
      'balance_history',
      'utilization_trend',
      'claim_frequency'
    ];
  };
  
  // 赔付规则
  rules: {
    deductible: 'NC';
    payout_cap: 'NC';
    slope: 'number';
    coverage: 'string[]';
  };
  
  // 索赔管理
  claims: {
    list: {
      columns: [
        'claim_id',
        'incident_id',
        'amount_requested',
        'amount_approved',
        'status',
        'submitted_at',
        'resolved_at'
      ];
    };
    workflow: [
      'submitted',
      'under_review',
      'evidence_requested',
      'approved',
      'paid',
      'rejected'
    ];
  };
  
  // 偿付能力
  solvency: {
    current_ratio: 'number';
    stress_test: 'scenario[]';
    recommendations: 'text[]';
  };
}
```

**协议语义**：
- 池地址：公开可审计
- 赔付规则：链上存储
- 偿付报告：定期生成

---

### 8. Netting Batches / Ledger（清算批次与对账）

**功能**：清算管理与对账

```typescript
interface LedgerModule {
  // 批次列表
  batches: {
    columns: [
      'batch_id',
      'period',
      'total_entries',
      'total_amount_nc',
      'status',
      'created_at',
      'settled_at'
    ];
    status: ['open', 'closing', 'settled', 'disputed'];
  };
  
  // 批次详情
  batch_detail: {
    summary: {
      total_debits: 'NC';
      total_credits: 'NC';
      net_amount: 'NC';
    };
    entries: {
      columns: [
        'entry_id',
        'type',
        'counterparty',
        'amount',
        'token',
        'description',
        'hash'
      ];
    };
  };
  
  // 对账工具
  reconciliation: {
    upload: 'counterparty_statement';
    compare: 'auto_match';
    discrepancies: 'highlighted';
    resolution: 'workflow';
  };
  
  // 导出
  export: {
    formats: ['csv', 'json', 'pdf'];
    periods: 'customizable';
    signatures: 'included';
  };
}
```

**协议语义**：
- 批次哈希：完整性
- 条目签名：不可否认
- 对账证明：可验证

---

### 9. Billing / Invoice（账单与发票）

**功能**：财务管理

```typescript
interface BillingModule {
  // 发票列表
  invoices: {
    columns: [
      'invoice_id',
      'period',
      'amount',
      'currency',
      'status',
      'due_date',
      'paid_at'
    ];
    actions: ['view', 'download', 'pay'];
  };
  
  // 用量报告
  usage: {
    breakdown: [
      'bandwidth',
      'sessions',
      'sha_calls',
      'premium_features'
    ];
    charts: 'daily_usage';
    export: 'csv';
  };
  
  // 支付方式
  payment_methods: {
    types: ['crypto', 'fiat'];
    crypto: ['NEUT', 'NC', 'USDC'];
    fiat: ['bank_transfer', 'card'];
  };
  
  // 设置
  settings: {
    billing_email: 'string';
    auto_pay: 'boolean';
    invoice_language: 'zh' | 'en';
  };
}
```

---

### 10. RBAC / Audit Logs（权限与审计）

**功能**：访问控制与审计

```typescript
interface RBACModule {
  // 用户管理
  users: {
    list: {
      columns: [
        'user_id',
        'name',
        'email',
        'roles',
        'last_login',
        'status'
      ];
    };
    actions: ['invite', 'edit', 'disable', 'delete'];
  };
  
  // 角色管理
  roles: {
    predefined: [
      'admin',
      'operator',
      'finance',
      'security',
      'viewer'
    ];
    custom: 'creatable';
    permissions: 'matrix';
  };
  
  // 审计日志
  audit_logs: {
    columns: [
      'timestamp',
      'user',
      'action',
      'resource',
      'result',
      'ip_address',
      'session_id'
    ];
    filters: ['user', 'action', 'resource', 'time_range'];
    retention: '90_days';
    export: 'signed_json';
  };
}
```

**协议语义**：
- 操作签名：不可否认
- 日志哈希：完整性
- 保留策略：合规

---

### 11. Agents / A2A（Agent经济体面板）

**功能**：Agent注册与A2A市场

```typescript
interface AgentsModule {
  // Agent列表
  list: {
    columns: [
      'agent_id',
      'name',
      'type',
      'reputation',
      'budget',
      'status',
      'registered_at'
    ];
    types: ['service', 'tool', 'orchestrator'];
  };
  
  // Agent详情
  detail: {
    profile: {
      did: 'string';
      capabilities: 'list';
      reputation_history: 'chart';
    };
    transactions: {
      volume: 'NC';
      count: 'number';
      partners: 'list';
    };
  };
  
  // 能力市场
  marketplace: {
    categories: 'list';
    search: 'full_text';
    filters: ['capability', 'reputation', 'price'];
  };
  
  // A2A分析
  analytics: {
    network_graph: 'interactive';
    transaction_flow: 'sankey';
    reputation_distribution: 'histogram';
  };
}
```

---

### 12. Host Portal（Host门户）

**功能**：供给侧管理

```typescript
interface HostPortalModule {
  // 概览
  overview: {
    metrics: {
      uptime: 'percentage';
      earnings_total: 'NC';
      earnings_month: 'NC';
      active_sessions: 'number';
    };
    charts: [
      'earnings_trend',
      'session_count',
      'latency_performance'
    ];
  };
  
  // SLA监控
  sla: {
    current_score: '0-100';
    commitments: {
      availability: 'percentage';
      latency_p95: 'ms';
      recovery_time: 'hours';
    };
    violations: 'list';
    penalties: 'NC';
  };
  
  // 收益管理
  earnings: {
    breakdown: [
      'bandwidth',
      'account_hosting',
      'appeal_service'
    ];
    withdrawals: 'list';
    pending: 'NC';
  };
  
  // 节点管理
  nodes: {
    list: 'registered_nodes';
    status: 'realtime';
    actions: ['restart', 'update', 'retire'];
  };
}
```

---

## 控制台布局

```
┌─────────────────────────────────────────────────────────────────┐
│  [Logo]  NeutralNet Console    [Search] [🌐] [🔔] [👤]         │
├──────────┬──────────────────────────────────────────────────────┤
│          │                                                      │
│ Overview │              Main Content Area                       │
│ ─────────│                                                      │
│ Projects │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐   │
│ Endpoints│  │  KPI 1  │ │  KPI 2  │ │  KPI 3  │ │  KPI 4  │   │
│ Sessions │  └─────────┘ └─────────┘ └─────────┘ └─────────┘   │
│ Policy   │                                                      │
│ Evidence │  ┌──────────────────────────────────────────────┐   │
│ Incidents│  │                                              │   │
│ Risk Pool│  │           Charts / Tables / Forms            │   │
│ Settle   │  │                                              │   │
│ Billing  │  └──────────────────────────────────────────────┘   │
│ Agents   │                                                      │
│ Hosts    │                                                      │
│ RBAC     │                                                      │
│ Audit    │                                                      │
│          │                                                      │
└──────────┴──────────────────────────────────────────────────────┘
```

---

## 设计原则

1. **高密度但秩序化**
   - 信息密度高，但布局清晰
   - 参考：Stripe Dashboard, Datadog

2. **协议语义显性化**
   - 哈希、签名、证明随处可见
   - 可验证性作为设计元素

3. **实时性**
   - 数据实时更新
   - 状态即时反馈

4. **可操作性**
   - 每个数据点都可深挖
   - 每个操作都有反馈

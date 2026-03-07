# NeutralNet V9 可交互参数系统文档

## 核心原则

> Landing的交互参数不是玩具，而是"可解释的系统变量"

每个参数变化必须同步：
- UI数值（risk/price/health等）
- 2D可视化（曲线/直方图/图谱）
- 3D形态变化（见7.5表）

---

## 全局参数面板

```typescript
interface GlobalParameterPanel {
  // 质押参数
  stakeNEUT: {
    value: number;
    min: 0;
    max: 100000;
    step: 100;
    unit: 'NEUT';
    description: 'Host质押数量';
  };
  
  // 预算参数
  budgetNC: {
    value: number;
    min: 0;
    max: 10000;
    step: 10;
    unit: 'NC';
    description: '会话预算';
  };
  
  // 风险参数
  riskScore: {
    value: number;
    min: 0;
    max: 100;
    step: 1;
    unit: 'points';
    description: '风险评分';
  };
  
  // 池健康度
  poolHealth: {
    value: number;
    min: 0;
    max: 100;
    step: 1;
    unit: '%';
    description: '风险池健康度';
  };
  
  // 延迟分布
  latencyProfile: {
    p50: number;
    p95: number;
    p99: number;
    unit: 'ms';
    description: '延迟分布';
  };
}
```

---

## 第5章：Economic Handshake 交互参数

### 参数定义

```typescript
interface HandshakeParameters {
  budgetNC: {
    value: number;
    range: [0, 10000];
    default: 1000;
    description: '预算锁定（NC）';
  };
  
  stakeNEUT: {
    value: number;
    range: [0, 50000];
    default: 5000;
    description: '质押锁定（NEUT）';
  };
  
  reputation: {
    value: number;
    range: [0, 100];
    default: 80;
    description: '声誉评分';
  };
  
  sessionDuration: {
    value: number;
    range: [1, 168];  // 小时
    default: 24;
    description: '会话时长';
  };
}
```

### 参数影响映射

| 参数 | UI数值 | 2D可视化 | 3D形态 |
|------|--------|----------|--------|
| budgetNC | 风险评分↓ 价格↓ | 结算曲线左移 | 轨道半径↑ 流速↑ |
| stakeNEUT | 信任度↑ 配额↑ | 质押圆环扩大 | 核心稳定度↑ 发光↑ |
| reputation | 手续费↓ 优先级↑ | 声誉曲线上升 | 连线稳定性↑ |
| sessionDuration | 总成本↑ | 时间轴延长 | 脉冲频率↓ |

### 交互模拟器

```typescript
function HandshakeSimulator() {
  const [params, setParams] = useState({
    budgetNC: 1000,
    stakeNEUT: 5000,
    reputation: 80,
    sessionDuration: 24
  });
  
  // 计算派生值
  const riskScore = calculateRiskScore(params);
  const price = calculatePrice(params);
  const quota = calculateQuota(params);
  const settlementTime = calculateSettlementTime(params);
  
  return (
    <div className="handshake-simulator">
      {/* 参数滑块 */}
      <ParameterPanel params={params} onChange={setParams} />
      
      {/* UI数值 */}
      <MetricsDisplay
        riskScore={riskScore}
        price={price}
        quota={quota}
        settlementTime={settlementTime}
      />
      
      {/* 2D可视化 */}
      <SettlementCurve params={params} />
      <QuotaChart params={params} />
      
      {/* 3D形态 */}
      <Handshake3D params={params} />
    </div>
  );
}
```

---

## 第7章：Risk Pool 交互参数

### 参数定义

```typescript
interface RiskPoolParameters {
  deductible: {
    value: number;
    range: [0, 5000];
    default: 500;
    unit: 'USD';
    description: '免赔额';
  };
  
  payoutCap: {
    value: number;
    range: [10000, 100000];
    default: 50000;
    unit: 'USD';
    description: '赔付上限';
  };
  
  slope: {
    value: number;
    range: [0.5, 2.0];
    default: 1.0;
    description: '赔付曲线斜率';
  };
  
  lossAmount: {
    value: number;
    range: [0, 100000];
    default: 10000;
    unit: 'USD';
    description: '模拟损失金额';
  };
}
```

### 参数影响映射

| 参数 | UI数值 | 2D可视化 | 3D形态 |
|------|--------|----------|--------|
| deductible | 实际赔付↓ | 曲线起始点后移 | 池底红线上升 |
| payoutCap | 最大赔付↑ | 曲线终点上限 | 池顶绿线上升 |
| slope | 赔付敏感度↑ | 曲线陡峭度 | 水面波动幅度 |
| lossAmount | 本次赔付 | 损失点标记 | 水波涟漪 |

### 赔付计算

```typescript
function calculatePayout(
  loss: number,
  deductible: number,
  payoutCap: number,
  slope: number
): number {
  if (loss <= deductible) return 0;
  
  const excess = loss - deductible;
  const payout = Math.min(
    excess * slope,
    payoutCap
  );
  
  return payout;
}

// S形赔付曲线
function payoutCurveS(x: number, slope: number): number {
  return 1 / (1 + Math.exp(-slope * (x - 0.5)));
}
```

---

## 第3章：Relay-Exit 交互参数

### 参数定义

```typescript
interface RoutingParameters {
  tier: {
    value: 'L0' | 'L1' | 'L2';
    default: 'L1';
    description: '路由层级';
  };
  
  latencyBudget: {
    value: number;
    range: [50, 1000];
    default: 200;
    unit: 'ms';
    description: '延迟预算';
  };
  
  bandwidth: {
    value: number;
    range: [1, 100];
    default: 10;
    unit: 'Mbps';
    description: '带宽需求';
  };
  
  region: {
    value: string;
    options: ['US', 'CN', 'EU', 'SG'];
    default: 'US';
    description: '目标区域';
  };
}
```

### 参数影响映射

| 参数 | UI数值 | 2D可视化 | 3D形态 |
|------|--------|----------|--------|
| tier | 成本↑ 质量↑ | 层级高亮 | 激活层发光 |
| latencyBudget | 路由选择 | P95分布 | 脉冲速度 |
| bandwidth | 节点筛选 | 容量图 | 流量密度 |
| region | 可用节点 | 地图标记 | 区域聚焦 |

### 延迟分布可视化

```typescript
interface LatencyDistribution {
  p50: number;
  p95: number;
  p99: number;
  histogram: { bin: number; count: number }[];
}

function LatencyHistogram({ data }: { data: LatencyDistribution }) {
  return (
    <div className="latency-histogram">
      <div className="percentile-markers">
        <Marker position={data.p50} label="P50" />
        <Marker position={data.p95} label="P95" />
        <Marker position={data.p99} label="P99" />
      </div>
      <BarChart data={data.histogram} />
    </div>
  );
}
```

---

## 第4章：Iron Dome 交互参数

### 参数定义

```typescript
interface IronDomeParameters {
  rateThreshold: {
    value: number;
    range: [1, 20];
    default: 5;
    unit: 'Mbps';
    description: '速率阈值（Level 1）';
  };
  
  burstThreshold: {
    value: number;
    range: [10, 100];
    default: 50;
    unit: 'req/s';
    description: '突发阈值（Level 2）';
  };
  
  criticalPatterns: {
    value: string[];
    options: ['CSAM', 'DDoS', 'C2', 'Mining'];
    default: ['CSAM', 'DDoS'];
    description: '严重模式（Level 3）';
  };
  
  simulationMode: {
    value: 'normal' | 'attack' | 'flood';
    default: 'normal';
    description: '模拟模式';
  };
}
```

### 参数影响映射

| 参数 | UI数值 | 2D可视化 | 3D形态 |
|------|--------|----------|--------|
| rateThreshold | 触发频率 | 阈值线 | 防护罩强度 |
| burstThreshold | 熔断次数 | 警报计数 | 雷达灵敏度 |
| criticalPatterns | 拦截类型 | 威胁分类 | 拦截动画 |
| simulationMode | 实时状态 | 流量模拟 | 威胁标记 |

---

## 第6章：Tokenomics 交互参数

### 参数定义

```typescript
interface TokenomicsParameters {
  networkActivity: {
    value: number;
    range: [0, 100];
    default: 50;
    unit: '%';
    description: '网络活跃度';
  };
  
  stakingRatio: {
    value: number;
    range: [0, 100];
    default: 65;
    unit: '%';
    description: '质押比例';
  };
  
  burnRate: {
    value: number;
    range: [0, 50];
    default: 30;
    unit: '%';
    description: '销毁比例';
  };
  
  feeRevenue: {
    value: number;
    range: [0, 1000000];
    default: 100000;
    unit: 'USD/month';
    description: '月手续费收入';
  };
}
```

### 参数影响映射

| 参数 | UI数值 | 2D可视化 | 3D形态 |
|------|--------|----------|--------|
| networkActivity | 代币需求↑ | 需求曲线 | 轨道活跃度 |
| stakingRatio | 流通量↓ | 质押饼图 | 核心密度 |
| burnRate | 通缩速度↑ | 燃烧曲线 | 脉冲频率 |
| feeRevenue | 回购量↑ | 资金流 | 光强变化 |

---

## 参数同步机制

### 状态管理

```typescript
interface ParameterState {
  // 原始参数
  values: Record<string, number>;
  
  // 派生计算
  computed: {
    riskScore: number;
    price: number;
    quota: number;
    payout: number;
    // ...
  };
  
  // 可视化状态
  visualization: {
    chartData: any;
    curvePoints: Point[];
    colorScale: Color[];
  };
  
  // 3D形态状态
  morphState: {
    coreStability: number;
    orbitRadius: number;
    jitterIntensity: number;
    shellIntegrity: number;
  };
}

// 参数变化处理
function handleParameterChange(
  param: string,
  value: number,
  state: ParameterState
): ParameterState {
  // 1. 更新原始值
  const newValues = { ...state.values, [param]: value };
  
  // 2. 重新计算派生值
  const newComputed = computeDerivedValues(newValues);
  
  // 3. 更新可视化
  const newVisualization = updateVisualization(newValues, newComputed);
  
  // 4. 更新3D形态
  const newMorphState = updateMorphState(newValues, newComputed);
  
  return {
    values: newValues,
    computed: newComputed,
    visualization: newVisualization,
    morphState: newMorphState
  };
}
```

### 实时同步

```typescript
// 使用requestAnimationFrame确保60fps同步
function syncVisualizations(state: ParameterState): void {
  requestAnimationFrame(() => {
    // 更新UI数值
    updateUINumbers(state.computed);
    
    // 更新2D图表
    updateCharts(state.visualization);
    
    // 更新3D场景
    update3DScene(state.morphState);
  });
}
```

---

## 参数预设

### 场景预设

```typescript
const parameterPresets = {
  'conservative': {
    stakeNEUT: 10000,
    budgetNC: 500,
    riskScore: 20,
    description: '保守模式：高质押，低预算，低风险'
  },
  
  'balanced': {
    stakeNEUT: 5000,
    budgetNC: 1000,
    riskScore: 50,
    description: '平衡模式：中等配置'
  },
  
  'aggressive': {
    stakeNEUT: 1000,
    budgetNC: 5000,
    riskScore: 80,
    description: '激进模式：低质押，高预算，高风险'
  },
  
  'enterprise': {
    stakeNEUT: 50000,
    budgetNC: 10000,
    riskScore: 10,
    description: '企业模式：最高配置'
  }
};
```

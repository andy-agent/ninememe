// NeutralNet V9 Type Definitions

// Network Types
export interface NetworkStats {
  activeHosts: number;
  activeAgents: number;
  dailyTransactions: number;
  networkUptime: number;
  totalVolume: number;
}

// Host Types
export interface Host {
  id: string;
  region: string;
  tier: 'L0' | 'L1' | 'L2';
  status: 'active' | 'inactive' | 'warning' | 'critical';
  uptime: number;
  earnings: number;
  latency: number;
  stakeNEUT: number;
}

// Agent Types
export interface Agent {
  id: string;
  name: string;
  type: 'service' | 'tool' | 'orchestrator';
  reputation: number;
  budget: number;
  status: 'active' | 'inactive';
  capabilities: string[];
}

// Session Types
export interface Session {
  id: string;
  projectId: string;
  endpointId: string;
  tier: 'L0' | 'L1' | 'L2';
  status: 'active' | 'closed' | 'failed';
  duration: number;
  costNC: number;
  startedAt: string;
}

// Token Types
export interface TokenMetrics {
  neutPrice: number;
  neutMarketCap: number;
  neutStaked: number;
  ncCirculating: number;
  ncBurned24h: number;
  treasuryBalance: number;
}

// Risk Pool Types
export interface RiskPool {
  balance: number;
  capacity: number;
  utilizationRate: number;
  deductible: number;
  payoutCap: number;
  claims30d: number;
  claimsPaid30d: number;
}

// Incident Types
export interface Incident {
  id: string;
  severity: 'critical' | 'high' | 'medium' | 'low';
  type: string;
  affectedEndpoints: string[];
  startedAt: string;
  resolvedAt?: string;
  status: 'open' | 'resolved' | 'investigating';
  description: string;
}

// Policy Types
export interface Policy {
  id: string;
  name: string;
  type: 'routing' | 'rate_limit' | 'access_control' | 'risk_threshold';
  version: string;
  hash: string;
  status: 'active' | 'draft' | 'deprecated';
  updatedAt: string;
  content: Record<string, any>;
}

// Ledger Types
export interface LedgerEntry {
  id: string;
  timestamp: string;
  type: 'debit' | 'credit';
  amount: number;
  token: 'NEUT' | 'NC';
  counterparty: string;
  description: string;
  status: 'pending' | 'settled';
  hash: string;
}

// Console Types
export interface DashboardKPI {
  label: string;
  value: number | string;
  unit?: string;
  trend?: 'up' | 'down' | 'neutral';
  trendValue?: string;
  status?: 'ok' | 'warn' | 'critical';
}

// 3D Visualization Types
export interface ParticleSystemConfig {
  count: number;
  size: number;
  color: string;
  opacity: number;
  behavior: {
    type: 'float' | 'orbit' | 'flow' | 'network';
    speed: number;
    noiseScale: number;
  };
  connections: {
    enabled: boolean;
    maxDistance: number;
    lineWidth: number;
    lineOpacity: number;
  };
}

export interface FinancialParams {
  stakeNEUT: number;
  budgetNC: number;
  riskScore: number;
  poolHealth: number;
  latencyProfile: {
    p50: number;
    p95: number;
    p99: number;
  };
}

// i18n Types
export interface TranslationKeys {
  common: {
    app: {
      name: string;
      tagline: string;
    };
    nav: {
      architecture: string;
      host: string;
      tokenomics: string;
      security: string;
      docs: string;
      console: string;
    };
    actions: {
      confirm: string;
      cancel: string;
      save: string;
      delete: string;
      edit: string;
      view: string;
      search: string;
      filter: string;
      export: string;
      explore: string;
      getStarted: string;
      learnMore: string;
      apply: string;
      connect: string;
    };
    status: {
      ok: string;
      warning: string;
      critical: string;
      unknown: string;
      processing: string;
      pending: string;
      completed: string;
      failed: string;
      active: string;
      inactive: string;
    };
    units: {
      ms: string;
      mbps: string;
      gbps: string;
      usd: string;
      neut: string;
      nc: string;
    };
  };
}

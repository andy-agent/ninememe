const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL ?? "/api").replace(/\/$/, "");
const DEFAULT_TIMEOUT_MS = 8_000;

export interface OpsDashboardResponse {
  hosts: {
    total: number;
    active: number;
    degraded: number;
    blocked: number;
  };
  sessions: Record<string, number>;
  alerts: number;
}

export interface OpsAlert {
  id: string;
  severity: "P0" | "P1" | "P2";
  source: string;
  message: string;
  createdAt: string;
}

export interface OpsHostsResponse {
  hosts: Array<{
    id: string;
    region: string;
    level: "L0" | "L1" | "L2";
    status: "active" | "degraded" | "blocked";
    endpoint: string;
    p95LatencyMs: number;
    loadPct: number;
  }>;
}

async function requestJson<T>(path: string, timeoutMs = DEFAULT_TIMEOUT_MS): Promise<T> {
  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetch(`${API_BASE_URL}${path}`, {
      method: "GET",
      headers: {
        Accept: "application/json"
      },
      signal: controller.signal
    });

    if (!response.ok) {
      throw new Error(`Request failed: ${response.status} ${response.statusText}`);
    }

    return (await response.json()) as T;
  } finally {
    window.clearTimeout(timer);
  }
}

export async function fetchOpsDashboard(): Promise<OpsDashboardResponse> {
  return requestJson<OpsDashboardResponse>("/v1/ops/dashboard");
}

export async function fetchOpsAlerts(): Promise<{ alerts: OpsAlert[] }> {
  return requestJson<{ alerts: OpsAlert[] }>("/v1/ops/alerts");
}

export async function fetchOpsHosts(): Promise<OpsHostsResponse> {
  return requestJson<OpsHostsResponse>("/v1/ops/hosts");
}

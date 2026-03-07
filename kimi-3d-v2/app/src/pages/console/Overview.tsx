import { useEffect, useMemo, useState } from "react";
import { Activity, AlertTriangle, CheckCircle2, Clock, RefreshCw } from "lucide-react";
import { KPICard, MiniKPI } from "@/components/cards/KPICard";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { fetchOpsAlerts, fetchOpsDashboard, fetchOpsHosts, type OpsAlert } from "@/lib/api";
import { cn } from "@/lib/utils";

interface EndpointStatusRow {
  id: string;
  region: string;
  type: "L0" | "L1" | "L2";
  status: "active" | "degraded" | "blocked";
  latency: number;
  load: number;
}

interface DashboardData {
  hosts: {
    total: number;
    active: number;
    degraded: number;
    blocked: number;
  };
  sessions: Record<string, number>;
  alerts: number;
}

const REFRESH_INTERVAL_MS = 15_000;

const FALLBACK_DASHBOARD: DashboardData = {
  hosts: {
    total: 3,
    active: 3,
    degraded: 0,
    blocked: 0
  },
  sessions: {
    INIT: 0,
    DISCOVERED: 0,
    HANDSHAKE_ACCEPTED: 0,
    ACTIVE: 1247,
    CLOSED: 0,
    SETTLED: 0,
    FAILED: 0
  },
  alerts: 2
};

const FALLBACK_HOSTS: EndpointStatusRow[] = [
  {
    id: "relay-us-001",
    region: "US-East",
    type: "L0",
    status: "active",
    latency: 45,
    load: 67
  },
  {
    id: "relay-eu-001",
    region: "EU-West",
    type: "L0",
    status: "active",
    latency: 52,
    load: 45
  },
  {
    id: "exit-us-045",
    region: "US-West",
    type: "L1",
    status: "active",
    latency: 120,
    load: 78
  },
  {
    id: "exit-cn-012",
    region: "CN-East",
    type: "L1",
    status: "degraded",
    latency: 280,
    load: 92
  },
  {
    id: "sha-us-003",
    region: "US-East",
    type: "L2",
    status: "active",
    latency: 180,
    load: 56
  }
];

const FALLBACK_ALERTS: OpsAlert[] = [
  {
    id: "alert-fallback-1",
    severity: "P0",
    source: "exit-cn-012",
    message: "High latency exceeded 250ms",
    createdAt: new Date().toISOString()
  },
  {
    id: "alert-fallback-2",
    severity: "P1",
    source: "relay-us-001",
    message: "Load approaching threshold",
    createdAt: new Date().toISOString()
  }
];

function mapLevelToLabel(level: "L0" | "L1" | "L2"): string {
  if (level === "L0") return "L0";
  if (level === "L1") return "L1";
  return "L2";
}

function mapHostStatusToBadge(status: EndpointStatusRow["status"]): "ok" | "warn" | "critical" {
  if (status === "degraded") return "warn";
  if (status === "blocked") return "critical";
  return "ok";
}

function mapSeverityLabel(severity: OpsAlert["severity"]): "critical" | "warning" | "normal" {
  if (severity === "P0") return "critical";
  if (severity === "P1") return "warning";
  return "normal";
}

function mapSeverityColor(severity: OpsAlert["severity"]): string {
  if (severity === "P0") return "text-red-400";
  if (severity === "P1") return "text-amber-400";
  return "text-blue-400";
}

function mapSeverityBg(severity: OpsAlert["severity"]): string {
  if (severity === "P0") return "bg-red-500/5 border border-red-500/10";
  if (severity === "P1") return "bg-amber-500/5 border border-amber-500/10";
  return "bg-blue-500/5 border border-blue-500/10";
}

export function Overview() {
  const [currentTime, setCurrentTime] = useState(new Date());
  const [dashboard, setDashboard] = useState<DashboardData>(FALLBACK_DASHBOARD);
  const [endpointStatus, setEndpointStatus] = useState<EndpointStatusRow[]>(FALLBACK_HOSTS);
  const [alerts, setAlerts] = useState<OpsAlert[]>(FALLBACK_ALERTS);
  const [isLoading, setIsLoading] = useState(true);
  const [syncMode, setSyncMode] = useState<"live" | "fallback">("fallback");
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  useEffect(() => {
    const timer = window.setInterval(() => setCurrentTime(new Date()), 1000);
    return () => window.clearInterval(timer);
  }, []);

  useEffect(() => {
    let cancelled = false;

    async function loadData() {
      try {
        const [opsDashboard, opsHosts, opsAlerts] = await Promise.all([
          fetchOpsDashboard(),
          fetchOpsHosts(),
          fetchOpsAlerts()
        ]);

        if (cancelled) return;

        setDashboard({
          hosts: opsDashboard.hosts,
          sessions: opsDashboard.sessions,
          alerts: opsDashboard.alerts
        });
        setEndpointStatus(
          opsHosts.hosts.map((host) => ({
            id: host.id,
            region: host.region,
            type: host.level,
            status: host.status,
            latency: host.p95LatencyMs,
            load: host.loadPct
          }))
        );
        setAlerts(opsAlerts.alerts);
        setSyncMode("live");
        setErrorMessage(null);
      } catch (error) {
        if (cancelled) return;
        setSyncMode("fallback");
        setErrorMessage(error instanceof Error ? error.message : "Unknown error");
        setEndpointStatus(FALLBACK_HOSTS);
        setAlerts(FALLBACK_ALERTS);
      } finally {
        if (!cancelled) {
          setIsLoading(false);
        }
      }
    }

    loadData();
    const interval = window.setInterval(loadData, REFRESH_INTERVAL_MS);
    return () => {
      cancelled = true;
      window.clearInterval(interval);
    };
  }, []);

  const activeSessions = dashboard.sessions.ACTIVE ?? 0;
  const activeHostRatio = dashboard.hosts.total
    ? dashboard.hosts.active / dashboard.hosts.total
    : 0;
  const networkHealthPct = Number((95 + activeHostRatio * 5).toFixed(2));
  const derivedVolumeNc = activeSessions * 1880;
  const riskScore = Math.min(
    100,
    dashboard.alerts * 10 + dashboard.hosts.degraded * 8 + dashboard.hosts.blocked * 16
  );

  const kpis = useMemo(
    () => [
      {
        label: "Active Sessions",
        value: activeSessions,
        unit: "",
        trend: "up" as const,
        trendValue: syncMode === "live" ? "Live" : "Fallback",
        status: "ok" as const,
        icon: <Activity className="w-5 h-5" />
      },
      {
        label: "Network Health",
        value: networkHealthPct,
        unit: "%",
        trend: "neutral" as const,
        trendValue: dashboard.hosts.blocked > 0 ? "At risk" : "Stable",
        status: dashboard.hosts.blocked > 0 ? ("warn" as const) : ("ok" as const),
        icon: <CheckCircle2 className="w-5 h-5" />
      },
      {
        label: "Token Volume (24h)",
        value: derivedVolumeNc,
        unit: "NC",
        trend: "up" as const,
        trendValue: `Hosts ${dashboard.hosts.total}`,
        status: "ok" as const,
        icon: <Activity className="w-5 h-5" />
      },
      {
        label: "Risk Score",
        value: riskScore,
        unit: "/100",
        trend: riskScore > 40 ? ("up" as const) : ("down" as const),
        trendValue: `${dashboard.alerts} alerts`,
        status: riskScore > 40 ? ("warn" as const) : ("ok" as const),
        icon: <AlertTriangle className="w-5 h-5" />
      }
    ],
    [activeSessions, dashboard.alerts, dashboard.hosts.blocked, dashboard.hosts.total, derivedVolumeNc, networkHealthPct, riskScore, syncMode]
  );

  const alertCards = alerts.slice(0, 2);

  const recentActivity = alerts.slice(0, 5).map((item) => ({
    id: item.id,
    message: item.message,
    status: mapSeverityLabel(item.severity),
    time: new Date(item.createdAt).toLocaleString()
  }));

  const bars = useMemo(
    () =>
      Array.from({ length: 60 }, (_, index) => {
        const requestHeight = 35 + ((index * 17) % 60);
        const successHeight = Math.max(18, requestHeight - ((index * 11) % 16));
        return {
          key: index,
          requestHeight,
          successHeight
        };
      }),
    []
  );

  return (
    <div className="space-y-6">
      <div className="flex items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-white">Dashboard Overview</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Real-time network status and key metrics
          </p>
          <div className="mt-2 flex items-center gap-2 text-xs">
            <span
              className={cn(
                "inline-flex items-center gap-1 rounded-full px-2 py-1",
                syncMode === "live"
                  ? "bg-emerald-500/10 text-emerald-400"
                  : "bg-amber-500/10 text-amber-400"
              )}
            >
              <RefreshCw className={cn("w-3 h-3", isLoading && "animate-spin")} />
              {syncMode === "live" ? "Live API mode" : "Fallback mode"}
            </span>
            {errorMessage ? (
              <span className="text-zinc-500 truncate max-w-[420px]">{errorMessage}</span>
            ) : null}
          </div>
        </div>
        <div className="flex items-center gap-2 text-sm text-zinc-500">
          <Clock className="w-4 h-4" />
          <span>{currentTime.toLocaleString()}</span>
        </div>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {kpis.map((kpi, index) => (
          <KPICard key={index} {...kpi} />
        ))}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
            <div className="px-6 py-4 border-b border-white/5 flex items-center justify-between">
              <h3 className="text-lg font-semibold text-white">Endpoint Status</h3>
              <button className="text-sm text-blue-400 hover:text-blue-300">View All</button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                    <th className="px-6 py-3 font-medium">Endpoint</th>
                    <th className="px-6 py-3 font-medium">Region</th>
                    <th className="px-6 py-3 font-medium">Type</th>
                    <th className="px-6 py-3 font-medium">Status</th>
                    <th className="px-6 py-3 font-medium">Latency</th>
                    <th className="px-6 py-3 font-medium">Load</th>
                  </tr>
                </thead>
                <tbody>
                  {endpointStatus.map((endpoint) => (
                    <tr key={endpoint.id} className="border-b border-white/5 last:border-0">
                      <td className="px-6 py-3">
                        <span className="text-sm text-white font-mono">{endpoint.id}</span>
                      </td>
                      <td className="px-6 py-3">
                        <span className="text-sm text-zinc-400">{endpoint.region}</span>
                      </td>
                      <td className="px-6 py-3">
                        <span
                          className={cn(
                            "text-xs px-2 py-1 rounded-full font-medium",
                            endpoint.type === "L0" && "bg-blue-500/10 text-blue-400",
                            endpoint.type === "L1" && "bg-emerald-500/10 text-emerald-400",
                            endpoint.type === "L2" && "bg-purple-500/10 text-purple-400"
                          )}
                        >
                          {mapLevelToLabel(endpoint.type)}
                        </span>
                      </td>
                      <td className="px-6 py-3">
                        <StatusBadge status={mapHostStatusToBadge(endpoint.status)} size="sm" />
                      </td>
                      <td className="px-6 py-3">
                        <span className="text-sm text-zinc-400 font-mono">{endpoint.latency}ms</span>
                      </td>
                      <td className="px-6 py-3">
                        <div className="flex items-center gap-2">
                          <div className="w-16 h-1.5 bg-white/10 rounded-full overflow-hidden">
                            <div
                              className={cn(
                                "h-full rounded-full",
                                endpoint.load > 80
                                  ? "bg-red-500"
                                  : endpoint.load > 60
                                    ? "bg-amber-500"
                                    : "bg-emerald-500"
                              )}
                              style={{ width: `${endpoint.load}%` }}
                            />
                          </div>
                          <span className="text-xs text-zinc-500">{endpoint.load}%</span>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <div className="flex items-center justify-between mb-6">
              <h3 className="text-lg font-semibold text-white">Network Activity</h3>
              <div className="flex items-center gap-4">
                <div className="flex items-center gap-2">
                  <span className="w-3 h-3 rounded-full bg-blue-500" />
                  <span className="text-sm text-zinc-400">Requests</span>
                </div>
                <div className="flex items-center gap-2">
                  <span className="w-3 h-3 rounded-full bg-emerald-500" />
                  <span className="text-sm text-zinc-400">Success</span>
                </div>
              </div>
            </div>
            <div className="h-48 flex items-end gap-1">
              {bars.map((bar) => (
                <div key={bar.key} className="flex-1 flex items-end gap-[2px]">
                  <div
                    className="w-1/2 rounded-t-sm bg-blue-500/70"
                    style={{ height: `${bar.requestHeight}%` }}
                  />
                  <div
                    className="w-1/2 rounded-t-sm bg-emerald-500/70"
                    style={{ height: `${bar.successHeight}%` }}
                  />
                </div>
              ))}
            </div>
          </div>
        </div>

        <div className="space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Quick Stats</h3>
            <div className="space-y-4">
              <MiniKPI label="Total Hosts" value={String(dashboard.hosts.total)} />
              <MiniKPI label="Active Hosts" value={String(dashboard.hosts.active)} />
              <MiniKPI label="Degraded Hosts" value={String(dashboard.hosts.degraded)} />
              <MiniKPI label="Blocked Hosts" value={String(dashboard.hosts.blocked)} />
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Recent Activity</h3>
            {recentActivity.length === 0 ? (
              <p className="text-sm text-zinc-500">No recent alerts</p>
            ) : (
              <div className="space-y-4">
                {recentActivity.map((activity) => (
                  <div key={activity.id} className="flex items-start gap-3">
                    <div
                      className={cn(
                        "w-2 h-2 rounded-full mt-2",
                        activity.status === "critical" && "bg-red-400",
                        activity.status === "warning" && "bg-amber-400",
                        activity.status === "normal" && "bg-emerald-400"
                      )}
                    />
                    <div className="flex-1 min-w-0">
                      <p className="text-sm text-zinc-300 truncate">{activity.message}</p>
                      <p className="text-xs text-zinc-500">{activity.time}</p>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-lg font-semibold text-white">Alerts</h3>
              <span className="text-xs px-2 py-1 rounded-full bg-red-500/10 text-red-400">
                {dashboard.alerts} active
              </span>
            </div>
            <div className="space-y-3">
              {alertCards.length === 0 ? (
                <p className="text-sm text-zinc-500">No active alerts</p>
              ) : (
                alertCards.map((item) => (
                  <div key={item.id} className={cn("p-3 rounded-lg", mapSeverityBg(item.severity))}>
                    <div className="flex items-center gap-2 mb-1">
                      <AlertTriangle className={cn("w-4 h-4", mapSeverityColor(item.severity))} />
                      <span className={cn("text-sm font-medium", mapSeverityColor(item.severity))}>
                        {item.severity}
                      </span>
                    </div>
                    <p className="text-xs text-zinc-400">{item.message}</p>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

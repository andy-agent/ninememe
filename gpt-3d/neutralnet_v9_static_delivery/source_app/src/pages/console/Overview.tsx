import { useState, useEffect } from 'react';
import { 
  Activity, 
  AlertTriangle,
  CheckCircle2,
  Clock
} from 'lucide-react';
import { KPICard, MiniKPI } from '@/components/cards/KPICard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { cn } from '@/lib/utils';

// Mock data for the dashboard
const mockKPIs = [
  {
    label: 'Active Sessions',
    value: 1247,
    unit: '',
    trend: 'up' as const,
    trendValue: '+12%',
    status: 'ok' as const,
    icon: <Activity className="w-5 h-5" />,
  },
  {
    label: 'Network Health',
    value: 99.97,
    unit: '%',
    trend: 'neutral' as const,
    trendValue: 'Stable',
    status: 'ok' as const,
    icon: <CheckCircle2 className="w-5 h-5" />,
  },
  {
    label: 'Token Volume (24h)',
    value: 2345000,
    unit: 'NC',
    trend: 'up' as const,
    trendValue: '+8.5%',
    status: 'ok' as const,
    icon: <Activity className="w-5 h-5" />,
  },
  {
    label: 'Risk Score',
    value: 23,
    unit: '/100',
    trend: 'down' as const,
    trendValue: '-5 pts',
    status: 'ok' as const,
    icon: <AlertTriangle className="w-5 h-5" />,
  },
];

const recentActivity = [
  { id: 1, type: 'session', message: 'New session established', time: '2 min ago', status: 'success' },
  { id: 2, type: 'host', message: 'Host node-1247 reported high latency', time: '5 min ago', status: 'warning' },
  { id: 3, type: 'settlement', message: 'Batch #4521 settled', time: '12 min ago', status: 'success' },
  { id: 4, type: 'incident', message: 'Circuit breaker triggered on exit-892', time: '18 min ago', status: 'error' },
  { id: 5, type: 'agent', message: 'Agent agent-4567 registered', time: '25 min ago', status: 'success' },
];

const endpointStatus = [
  { id: 'relay-us-001', region: 'US-East', type: 'L0', status: 'active', latency: 45, load: 67 },
  { id: 'relay-eu-001', region: 'EU-West', type: 'L0', status: 'active', latency: 52, load: 45 },
  { id: 'exit-us-045', region: 'US-West', type: 'L1', status: 'active', latency: 120, load: 78 },
  { id: 'exit-cn-012', region: 'CN-East', type: 'L1', status: 'warning', latency: 280, load: 92 },
  { id: 'sha-us-003', region: 'US-East', type: 'L2', status: 'active', latency: 180, load: 56 },
];

export function Overview() {
  const [currentTime, setCurrentTime] = useState(new Date());

  useEffect(() => {
    const timer = setInterval(() => setCurrentTime(new Date()), 1000);
    return () => clearInterval(timer);
  }, []);

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Dashboard Overview</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Real-time network status and key metrics
          </p>
        </div>
        <div className="flex items-center gap-2 text-sm text-zinc-500">
          <Clock className="w-4 h-4" />
          <span>{currentTime.toLocaleString()}</span>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {mockKPIs.map((kpi, index) => (
          <KPICard key={index} {...kpi} />
        ))}
      </div>

      {/* Main Content Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Network Status */}
        <div className="lg:col-span-2 space-y-6">
          {/* Endpoint Status */}
          <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
            <div className="px-6 py-4 border-b border-white/5 flex items-center justify-between">
              <h3 className="text-lg font-semibold text-white">Endpoint Status</h3>
              <button className="text-sm text-blue-400 hover:text-blue-300">
                View All
              </button>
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
                        <span className={cn(
                          'text-xs px-2 py-1 rounded-full font-medium',
                          endpoint.type === 'L0' && 'bg-blue-500/10 text-blue-400',
                          endpoint.type === 'L1' && 'bg-emerald-500/10 text-emerald-400',
                          endpoint.type === 'L2' && 'bg-purple-500/10 text-purple-400',
                        )}>
                          {endpoint.type}
                        </span>
                      </td>
                      <td className="px-6 py-3">
                        <StatusBadge 
                          status={endpoint.status === 'active' ? 'ok' : 'warn'} 
                          size="sm"
                        />
                      </td>
                      <td className="px-6 py-3">
                        <span className="text-sm text-zinc-400 font-mono">{endpoint.latency}ms</span>
                      </td>
                      <td className="px-6 py-3">
                        <div className="flex items-center gap-2">
                          <div className="w-16 h-1.5 bg-white/10 rounded-full overflow-hidden">
                            <div 
                              className={cn(
                                'h-full rounded-full',
                                endpoint.load > 80 ? 'bg-red-500' : endpoint.load > 60 ? 'bg-amber-500' : 'bg-emerald-500'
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

          {/* Network Activity Chart */}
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
              {[...Array(60)].map((_, i) => {
                const height = 20 + Math.random() * 70;
                const isSuccess = Math.random() > 0.05;
                return (
                  <div
                    key={i}
                    className="flex-1 rounded-t-sm transition-all duration-500"
                    style={{
                      height: `${height}%`,
                      backgroundColor: isSuccess ? '#3B82F6' : '#EF4444',
                      opacity: 0.3 + (i / 60) * 0.7,
                    }}
                  />
                );
              })}
            </div>
          </div>
        </div>

        {/* Sidebar */}
        <div className="space-y-6">
          {/* Quick Stats */}
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Quick Stats</h3>
            <div className="space-y-4">
              <MiniKPI label="Total Hosts" value="1,247" change="12" positive />
              <MiniKPI label="Active Agents" value="45.6K" change="8.5%" positive />
              <MiniKPI label="Risk Pool" value="2.4M" unit="NC" />
              <MiniKPI label="Pending Claims" value="3" />
            </div>
          </div>

          {/* Recent Activity */}
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Recent Activity</h3>
            <div className="space-y-4">
              {recentActivity.map((activity) => (
                <div key={activity.id} className="flex items-start gap-3">
                  <div className={cn(
                    'w-2 h-2 rounded-full mt-2',
                    activity.status === 'success' && 'bg-emerald-400',
                    activity.status === 'warning' && 'bg-amber-400',
                    activity.status === 'error' && 'bg-red-400',
                  )} />
                  <div className="flex-1 min-w-0">
                    <p className="text-sm text-zinc-300 truncate">{activity.message}</p>
                    <p className="text-xs text-zinc-500">{activity.time}</p>
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Alerts */}
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-lg font-semibold text-white">Alerts</h3>
              <span className="text-xs px-2 py-1 rounded-full bg-red-500/10 text-red-400">
                3 active
              </span>
            </div>
            <div className="space-y-3">
              <div className="p-3 rounded-lg bg-red-500/5 border border-red-500/10">
                <div className="flex items-center gap-2 mb-1">
                  <AlertTriangle className="w-4 h-4 text-red-400" />
                  <span className="text-sm font-medium text-red-400">High Latency</span>
                </div>
                <p className="text-xs text-zinc-400">exit-cn-012 latency exceeded 250ms</p>
              </div>
              <div className="p-3 rounded-lg bg-amber-500/5 border border-amber-500/10">
                <div className="flex items-center gap-2 mb-1">
                  <AlertTriangle className="w-4 h-4 text-amber-400" />
                  <span className="text-sm font-medium text-amber-400">High Load</span>
                </div>
                <p className="text-xs text-zinc-400">exit-us-045 load at 78%</p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

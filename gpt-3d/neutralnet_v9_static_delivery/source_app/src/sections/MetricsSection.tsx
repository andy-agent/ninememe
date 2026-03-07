import { useState, useEffect } from 'react';
import { Activity, Server, Bot, ArrowRightLeft } from 'lucide-react';
import { KPICard } from '@/components/cards/KPICard';

interface MetricData {
  label: string;
  value: number;
  unit: string;
  trend: 'up' | 'down' | 'neutral';
  trendValue: string;
  icon: React.ReactNode;
}

export function MetricsSection() {
  const [metrics, setMetrics] = useState<MetricData[]>([
    {
      label: 'Active Hosts',
      value: 1247,
      unit: '',
      trend: 'up',
      trendValue: '+12%',
      icon: <Server className="w-5 h-5" />,
    },
    {
      label: 'Active Agents',
      value: 45678,
      unit: '',
      trend: 'up',
      trendValue: '+28%',
      icon: <Bot className="w-5 h-5" />,
    },
    {
      label: 'Daily Transactions',
      value: 234567,
      unit: '',
      trend: 'up',
      trendValue: '+15%',
      icon: <ArrowRightLeft className="w-5 h-5" />,
    },
    {
      label: 'Network Uptime',
      value: 99.97,
      unit: '%',
      trend: 'neutral',
      trendValue: 'Stable',
      icon: <Activity className="w-5 h-5" />,
    },
  ]);

  // Simulate live updates
  useEffect(() => {
    const interval = setInterval(() => {
      setMetrics(prev => prev.map(m => {
        if (m.label === 'Daily Transactions') {
          return { ...m, value: m.value + Math.floor(Math.random() * 10) };
        }
        return m;
      }));
    }, 3000);

    return () => clearInterval(interval);
  }, []);

  return (
    <section className="relative py-24 bg-[#0A0A0F]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Section Header */}
        <div className="text-center mb-12">
          <h2 className="text-3xl sm:text-4xl font-bold text-white mb-4">
            Network Real-time Data
          </h2>
          <div className="flex items-center justify-center gap-2">
            <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
            <span className="text-sm text-zinc-400">Live updates every 3s</span>
          </div>
        </div>

        {/* Metrics Grid */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
          {metrics.map((metric, index) => (
            <KPICard
              key={index}
              label={metric.label}
              value={metric.value}
              unit={metric.unit}
              trend={metric.trend}
              trendValue={metric.trendValue}
              status="ok"
              icon={metric.icon}
            />
          ))}
        </div>

        {/* Network Activity Graph Placeholder */}
        <div className="mt-12 p-6 rounded-2xl bg-[#111118] border border-white/5">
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
          
          {/* Simulated Graph */}
          <div className="h-48 flex items-end gap-1">
            {[...Array(60)].map((_, i) => {
              const height = 30 + Math.random() * 60;
              const isSuccess = Math.random() > 0.1;
              return (
                <div
                  key={i}
                  className="flex-1 rounded-t-sm transition-all duration-500"
                  style={{
                    height: `${height}%`,
                    backgroundColor: isSuccess ? '#10B981' : '#EF4444',
                    opacity: 0.3 + (i / 60) * 0.7,
                  }}
                />
              );
            })}
          </div>
          
          {/* Time labels */}
          <div className="flex justify-between mt-4 text-xs text-zinc-500">
            <span>60 min ago</span>
            <span>45 min ago</span>
            <span>30 min ago</span>
            <span>15 min ago</span>
            <span>Now</span>
          </div>
        </div>
      </div>
    </section>
  );
}

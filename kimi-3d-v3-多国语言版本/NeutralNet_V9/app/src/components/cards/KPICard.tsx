import { TrendingUp, TrendingDown, Minus } from 'lucide-react';
import { cn, formatCompactNumber } from '@/lib/utils';

interface KPICardProps {
  label: string;
  value: number | string;
  unit?: string;
  trend?: 'up' | 'down' | 'neutral';
  trendValue?: string;
  status?: 'ok' | 'warn' | 'critical';
  icon?: React.ReactNode;
  className?: string;
}

export function KPICard({
  label,
  value,
  unit,
  trend,
  trendValue,
  status = 'ok',
  icon,
  className,
}: KPICardProps) {
  const statusColors = {
    ok: 'border-emerald-500/30 bg-emerald-500/5',
    warn: 'border-amber-500/30 bg-amber-500/5',
    critical: 'border-red-500/30 bg-red-500/5',
  };

  const trendIcons = {
    up: <TrendingUp className="w-4 h-4" />,
    down: <TrendingDown className="w-4 h-4" />,
    neutral: <Minus className="w-4 h-4" />,
  };

  const trendColors = {
    up: 'text-emerald-400',
    down: 'text-red-400',
    neutral: 'text-zinc-400',
  };

  const formattedValue = typeof value === 'number' 
    ? value > 1000000 
      ? formatCompactNumber(value)
      : value.toLocaleString()
    : value;

  return (
    <div
      className={cn(
        'relative p-6 rounded-xl border backdrop-blur-sm',
        statusColors[status],
        className
      )}
    >
      {/* Icon */}
      {icon && (
        <div className="absolute top-4 right-4 text-zinc-500">
          {icon}
        </div>
      )}

      {/* Label */}
      <p className="text-sm text-zinc-400 mb-2">{label}</p>

      {/* Value */}
      <div className="flex items-baseline gap-1">
        <span className="text-3xl font-bold text-white font-mono">
          {formattedValue}
        </span>
        {unit && (
          <span className="text-sm text-zinc-500">{unit}</span>
        )}
      </div>

      {/* Trend */}
      {trend && (
        <div className={cn(
          'flex items-center gap-1 mt-3 text-sm',
          trendColors[trend]
        )}>
          {trendIcons[trend]}
          <span>{trendValue}</span>
        </div>
      )}
    </div>
  );
}

// Mini KPI for dense layouts
interface MiniKPIProps {
  label: string;
  value: string | number;
  unit?: string;
  change?: string;
  positive?: boolean;
}

export function MiniKPI({ label, value, unit, change, positive }: MiniKPIProps) {
  return (
    <div className="flex flex-col">
      <span className="text-xs text-zinc-500 mb-1">{label}</span>
      <div className="flex items-baseline gap-1">
        <span className="text-lg font-semibold text-white font-mono">
          {value}
        </span>
        {unit && <span className="text-xs text-zinc-500">{unit}</span>}
      </div>
      {change && (
        <span className={cn(
          'text-xs mt-0.5',
          positive ? 'text-emerald-400' : 'text-red-400'
        )}>
          {positive ? '+' : ''}{change}
        </span>
      )}
    </div>
  );
}

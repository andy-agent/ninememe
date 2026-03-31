import { cn } from '@/lib/utils';

interface StatusBadgeProps {
  status: 'ok' | 'warn' | 'critical' | 'unknown' | 'processing' | 'active' | 'inactive' | 'pending' | 'error' | 'neutral';
  label?: string;
  pulse?: boolean;
  size?: 'sm' | 'md' | 'lg';
  className?: string;
}

const statusConfig = {
  ok: {
    bg: 'bg-emerald-500/10',
    text: 'text-emerald-400',
    dot: 'bg-emerald-400',
    defaultLabel: '正常',
  },
  active: {
    bg: 'bg-emerald-500/10',
    text: 'text-emerald-400',
    dot: 'bg-emerald-400',
    defaultLabel: '活跃',
  },
  warn: {
    bg: 'bg-amber-500/10',
    text: 'text-amber-400',
    dot: 'bg-amber-400',
    defaultLabel: '警告',
  },
  critical: {
    bg: 'bg-red-500/10',
    text: 'text-red-400',
    dot: 'bg-red-400',
    defaultLabel: '严重',
  },
  unknown: {
    bg: 'bg-zinc-500/10',
    text: 'text-zinc-400',
    dot: 'bg-zinc-400',
    defaultLabel: '未知',
  },
  processing: {
    bg: 'bg-blue-500/10',
    text: 'text-blue-400',
    dot: 'bg-blue-400',
    defaultLabel: '处理中',
  },
  pending: {
    bg: 'bg-blue-500/10',
    text: 'text-blue-400',
    dot: 'bg-blue-400',
    defaultLabel: '待处理',
  },
  inactive: {
    bg: 'bg-zinc-500/10',
    text: 'text-zinc-400',
    dot: 'bg-zinc-400',
    defaultLabel: '非活跃',
  },
  error: {
    bg: 'bg-red-500/10',
    text: 'text-red-400',
    dot: 'bg-red-400',
    defaultLabel: '错误',
  },
  neutral: {
    bg: 'bg-zinc-500/10',
    text: 'text-zinc-400',
    dot: 'bg-zinc-400',
    defaultLabel: '中性',
  },
};

const sizeConfig = {
  sm: {
    padding: 'px-2 py-0.5',
    text: 'text-xs',
    dot: 'w-1.5 h-1.5',
  },
  md: {
    padding: 'px-2.5 py-1',
    text: 'text-sm',
    dot: 'w-2 h-2',
  },
  lg: {
    padding: 'px-3 py-1.5',
    text: 'text-base',
    dot: 'w-2.5 h-2.5',
  },
};

export function StatusBadge({
  status,
  label,
  pulse = false,
  size = 'md',
  className,
}: StatusBadgeProps) {
  const config = statusConfig[status];
  const sizeStyles = sizeConfig[size];

  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 rounded-full font-medium',
        config.bg,
        config.text,
        sizeStyles.padding,
        sizeStyles.text,
        className
      )}
    >
      <span
        className={cn(
          'rounded-full',
          config.dot,
          sizeStyles.dot,
          pulse && 'animate-pulse'
        )}
      />
      {label || config.defaultLabel}
    </span>
  );
}

// Simple dot-only status indicator
interface StatusDotProps {
  status: 'ok' | 'warn' | 'critical' | 'unknown';
  size?: 'sm' | 'md' | 'lg';
  pulse?: boolean;
  className?: string;
}

export function StatusDot({ status, size = 'md', pulse = false, className }: StatusDotProps) {
  const config = statusConfig[status];
  
  const sizeMap = {
    sm: 'w-2 h-2',
    md: 'w-3 h-3',
    lg: 'w-4 h-4',
  };

  return (
    <span
      className={cn(
        'inline-block rounded-full',
        config.dot,
        sizeMap[size],
        pulse && 'animate-pulse',
        className
      )}
    />
  );
}

import { useState } from 'react';
import { 
  Bell, 
  Check, 
  Trash2, 
  AlertTriangle,
  Info,
  CheckCircle2,
  XCircle,
  Clock,
  Settings
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';

interface Notification {
  id: string;
  type: 'info' | 'success' | 'warning' | 'error';
  title: string;
  message: string;
  timestamp: string;
  read: boolean;
  category: 'system' | 'security' | 'billing' | 'project';
}

const mockNotifications: Notification[] = [
  { id: 'notif-001', type: 'warning', title: 'High latency detected', message: 'Exit node exit-cn-012 is experiencing latency >250ms', timestamp: '2 min ago', read: false, category: 'system' },
  { id: 'notif-002', type: 'success', title: 'Deployment successful', message: 'Project "AI Inference Platform" deployed successfully', timestamp: '15 min ago', read: false, category: 'project' },
  { id: 'notif-003', type: 'info', title: 'New feature available', message: 'A2A agent communication is now in beta', timestamp: '1 hour ago', read: true, category: 'system' },
  { id: 'notif-004', type: 'error', title: 'Payment failed', message: 'Invoice INV-2024-003 payment could not be processed', timestamp: '2 hours ago', read: false, category: 'billing' },
  { id: 'notif-005', type: 'success', title: 'API Key created', message: 'New API key "Production" has been created', timestamp: '3 hours ago', read: true, category: 'security' },
  { id: 'notif-006', type: 'warning', title: 'Session limit approaching', message: 'You are using 85% of your session quota', timestamp: '5 hours ago', read: true, category: 'system' },
  { id: 'notif-007', type: 'info', title: 'Scheduled maintenance', message: 'System maintenance scheduled for March 20, 02:00 UTC', timestamp: '1 day ago', read: true, category: 'system' },
  { id: 'notif-008', type: 'error', title: 'Security alert', message: 'Suspicious login attempt from unknown IP', timestamp: '2 days ago', read: true, category: 'security' },
];

const typeConfig = {
  info: { icon: Info, color: 'bg-blue-500/10 text-blue-400', border: 'border-blue-500/20' },
  success: { icon: CheckCircle2, color: 'bg-emerald-500/10 text-emerald-400', border: 'border-emerald-500/20' },
  warning: { icon: AlertTriangle, color: 'bg-amber-500/10 text-amber-400', border: 'border-amber-500/20' },
  error: { icon: XCircle, color: 'bg-red-500/10 text-red-400', border: 'border-red-500/20' },
};

const categoryLabels: Record<string, string> = {
  system: 'System',
  security: 'Security',
  billing: 'Billing',
  project: 'Project',
};

export function Notifications() {
  const [notifications, setNotifications] = useState<Notification[]>(mockNotifications);
  const [filter, setFilter] = useState<'all' | 'unread' | Notification['category']>('all');

  const filteredNotifications = notifications.filter(n => {
    if (filter === 'all') return true;
    if (filter === 'unread') return !n.read;
    return n.category === filter;
  });

  const unreadCount = notifications.filter(n => !n.read).length;

  const markAsRead = (id: string) => {
    setNotifications(notifications.map(n => n.id === id ? { ...n, read: true } : n));
  };

  const markAllAsRead = () => {
    setNotifications(notifications.map(n => ({ ...n, read: true })));
  };

  const deleteNotification = (id: string) => {
    setNotifications(notifications.filter(n => n.id !== id));
  };

  const clearAll = () => {
    setNotifications([]);
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-3">
          <h1 className="text-2xl font-bold text-white">Notifications</h1>
          {unreadCount > 0 && (
            <Badge variant="destructive" className="text-xs">
              {unreadCount} unread
            </Badge>
          )}
        </div>
        <div className="flex items-center gap-2">
          <Button 
            variant="outline" 
            size="sm"
            onClick={markAllAsRead}
            disabled={unreadCount === 0}
            className="border-white/10 text-zinc-300"
          >
            <Check className="w-4 h-4 mr-1" />
            Mark all read
          </Button>
          <Button 
            variant="outline" 
            size="sm"
            onClick={clearAll}
            disabled={notifications.length === 0}
            className="border-white/10 text-red-400 hover:bg-red-500/10"
          >
            <Trash2 className="w-4 h-4 mr-1" />
            Clear all
          </Button>
        </div>
      </div>

      {/* Filters */}
      <div className="flex items-center gap-2 flex-wrap">
        <button
          onClick={() => setFilter('all')}
          className={cn(
            'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
            filter === 'all'
              ? 'bg-blue-500/20 text-blue-400'
              : 'text-zinc-400 hover:text-white hover:bg-white/5'
          )}
        >
          All
        </button>
        <button
          onClick={() => setFilter('unread')}
          className={cn(
            'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
            filter === 'unread'
              ? 'bg-blue-500/20 text-blue-400'
              : 'text-zinc-400 hover:text-white hover:bg-white/5'
          )}
        >
          Unread
        </button>
        {(['system', 'security', 'billing', 'project'] as const).map((cat) => (
          <button
            key={cat}
            onClick={() => setFilter(cat)}
            className={cn(
              'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
              filter === cat
                ? 'bg-blue-500/20 text-blue-400'
                : 'text-zinc-400 hover:text-white hover:bg-white/5'
            )}
          >
            {categoryLabels[cat]}
          </button>
        ))}
      </div>

      {/* Notifications List */}
      <div className="space-y-2">
        {filteredNotifications.length === 0 ? (
          <div className="text-center py-12">
            <Bell className="w-12 h-12 text-zinc-600 mx-auto mb-4" />
            <h3 className="text-lg font-medium text-white mb-2">No notifications</h3>
            <p className="text-zinc-500">You're all caught up!</p>
          </div>
        ) : (
          filteredNotifications.map((notification) => {
            const config = typeConfig[notification.type];
            const Icon = config.icon;
            return (
              <div
                key={notification.id}
                className={cn(
                  'flex items-start gap-4 p-4 rounded-xl border transition-all',
                  notification.read 
                    ? 'bg-[#111118] border-white/5' 
                    : 'bg-white/5 border-white/10'
                )}
              >
                <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center flex-shrink-0', config.color)}>
                  <Icon className="w-5 h-5" />
                </div>
                <div className="flex-1 min-w-0">
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className={cn('text-sm font-medium', notification.read ? 'text-zinc-300' : 'text-white')}>
                          {notification.title}
                        </h3>
                        {!notification.read && (
                          <span className="w-2 h-2 rounded-full bg-blue-500" />
                        )}
                      </div>
                      <p className="text-sm text-zinc-500 mt-1">{notification.message}</p>
                      <div className="flex items-center gap-3 mt-2">
                        <span className="flex items-center gap-1 text-xs text-zinc-600">
                          <Clock className="w-3 h-3" />
                          {notification.timestamp}
                        </span>
                        <Badge variant="outline" className="border-white/10 text-zinc-500 text-xs">
                          {categoryLabels[notification.category]}
                        </Badge>
                      </div>
                    </div>
                    <div className="flex items-center gap-1">
                      {!notification.read && (
                        <Button
                          variant="ghost"
                          size="icon"
                          onClick={() => markAsRead(notification.id)}
                          className="text-zinc-500 hover:text-zinc-300"
                        >
                          <Check className="w-4 h-4" />
                        </Button>
                      )}
                      <Button
                        variant="ghost"
                        size="icon"
                        onClick={() => deleteNotification(notification.id)}
                        className="text-zinc-500 hover:text-red-400"
                      >
                        <Trash2 className="w-4 h-4" />
                      </Button>
                    </div>
                  </div>
                </div>
              </div>
            );
          })
        )}
      </div>

      {/* Settings Link */}
      <div className="flex items-center justify-center pt-4 border-t border-white/5">
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Settings className="w-4 h-4" />
          Notification Settings
        </Button>
      </div>
    </div>
  );
}

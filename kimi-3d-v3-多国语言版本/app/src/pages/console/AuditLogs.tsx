import { useState } from 'react';
import { 
  FileText, 
  Search, 
  Filter,
  Clock,
  Shield,
  AlertTriangle,
  CheckCircle2,
  Download,
  Eye,
  Calendar
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { StatusBadge } from '@/components/ui/StatusBadge';

import { cn } from '@/lib/utils';

interface AuditLog {
  id: string;
  timestamp: string;
  user: string;
  userId: string;
  action: string;
  resource: string;
  resourceType: string;
  status: 'success' | 'failure' | 'warning';
  ip: string;
  userAgent: string;
  details?: string;
}

const mockLogs: AuditLog[] = [
  { id: 'log-001', timestamp: '2024-03-15 14:23:45', user: 'admin@example.com', userId: 'usr-001', action: 'CREATE', resource: 'proj-new-ai', resourceType: 'project', status: 'success', ip: '10.0.1.100', userAgent: 'Mozilla/5.0', details: 'Created new AI inference project' },
  { id: 'log-002', timestamp: '2024-03-15 14:20:12', user: 'john.doe@example.com', userId: 'usr-002', action: 'UPDATE', resource: 'pol-001', resourceType: 'policy', status: 'success', ip: '10.0.1.101', userAgent: 'Mozilla/5.0', details: 'Updated access control policy' },
  { id: 'log-003', timestamp: '2024-03-15 14:15:33', user: 'jane.smith@example.com', userId: 'usr-003', action: 'DELETE', resource: 'sess-4521', resourceType: 'session', status: 'success', ip: '10.0.1.102', userAgent: 'API Client', details: 'Terminated user session' },
  { id: 'log-004', timestamp: '2024-03-15 14:10:00', user: 'system', userId: 'system', action: 'LOGIN_ATTEMPT', resource: 'auth', resourceType: 'auth', status: 'failure', ip: '192.168.1.50', userAgent: 'Unknown', details: 'Failed login attempt from unknown IP' },
  { id: 'log-005', timestamp: '2024-03-15 14:05:22', user: 'bob.wilson@example.com', userId: 'usr-004', action: 'READ', resource: 'evd-001', resourceType: 'evidence', status: 'success', ip: '10.0.1.103', userAgent: 'Mozilla/5.0', details: 'Viewed evidence vault entry' },
  { id: 'log-006', timestamp: '2024-03-15 14:00:15', user: 'alice.brown@example.com', userId: 'usr-005', action: 'PAYMENT', resource: 'INV-2024-003', resourceType: 'invoice', status: 'success', ip: '10.0.1.104', userAgent: 'Mozilla/5.0', details: 'Paid invoice $2,450.00' },
  { id: 'log-007', timestamp: '2024-03-15 13:55:40', user: 'system', userId: 'system', action: 'ALERT', resource: 'host-cn-001', resourceType: 'host', status: 'warning', ip: '-', userAgent: 'Monitoring', details: 'High latency detected on CN-East host' },
  { id: 'log-008', timestamp: '2024-03-15 13:50:00', user: 'charlie.davis@example.com', userId: 'usr-006', action: 'LOGIN', resource: 'auth', resourceType: 'auth', status: 'success', ip: '10.0.1.105', userAgent: 'Mozilla/5.0', details: 'User login successful' },
];

const actionColors: Record<string, string> = {
  CREATE: 'bg-emerald-500/10 text-emerald-400',
  UPDATE: 'bg-blue-500/10 text-blue-400',
  DELETE: 'bg-red-500/10 text-red-400',
  READ: 'bg-zinc-500/10 text-zinc-400',
  LOGIN: 'bg-purple-500/10 text-purple-400',
  LOGIN_ATTEMPT: 'bg-orange-500/10 text-orange-400',
  PAYMENT: 'bg-cyan-500/10 text-cyan-400',
  ALERT: 'bg-amber-500/10 text-amber-400',
};

export function AuditLogs() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedLog, setSelectedLog] = useState<AuditLog | null>(null);

  const filteredLogs = mockLogs.filter(log =>
    log.user.toLowerCase().includes(searchQuery.toLowerCase()) ||
    log.action.toLowerCase().includes(searchQuery.toLowerCase()) ||
    log.resource.toLowerCase().includes(searchQuery.toLowerCase()) ||
    log.details?.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const stats = {
    total: mockLogs.length,
    success: mockLogs.filter(l => l.status === 'success').length,
    failure: mockLogs.filter(l => l.status === 'failure').length,
    warning: mockLogs.filter(l => l.status === 'warning').length,
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Audit Logs</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Comprehensive audit trail of all system activities
          </p>
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Download className="w-4 h-4" />
          Export
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Events (24h)</span>
            <FileText className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.total}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Success</span>
            <CheckCircle2 className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.success}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Failures</span>
            <AlertTriangle className="w-4 h-4 text-red-500" />
          </div>
          <div className="text-2xl font-bold text-red-400 mt-2">{stats.failure}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Warnings</span>
            <Shield className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-bold text-amber-400 mt-2">{stats.warning}</div>
        </div>
      </div>

      {/* Filters */}
      <div className="flex items-center gap-4 flex-wrap">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search logs..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Calendar className="w-4 h-4" />
          Date Range
        </Button>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Filter className="w-4 h-4" />
          Filters
        </Button>
      </div>

      {/* Logs Table */}
      <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                <th className="px-4 py-3 font-medium">Timestamp</th>
                <th className="px-4 py-3 font-medium">User</th>
                <th className="px-4 py-3 font-medium">Action</th>
                <th className="px-4 py-3 font-medium">Resource</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 font-medium">IP Address</th>
                <th className="px-4 py-3 font-medium"></th>
              </tr>
            </thead>
            <tbody>
              {filteredLogs.map((log) => (
                <tr 
                  key={log.id} 
                  className="border-b border-white/5 last:border-0 hover:bg-white/5 cursor-pointer"
                  onClick={() => setSelectedLog(log)}
                >
                  <td className="px-4 py-3">
                    <span className="flex items-center gap-1 text-sm text-zinc-400">
                      <Clock className="w-3 h-3" />
                      {log.timestamp}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-2">
                      <div className="w-6 h-6 rounded-full bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center">
                        <span className="text-white text-xs">{log.user[0].toUpperCase()}</span>
                      </div>
                      <span className="text-sm text-white">{log.user}</span>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <Badge variant="outline" className={cn('text-xs', actionColors[log.action] || 'bg-zinc-500/10 text-zinc-400')}>
                      {log.action}
                    </Badge>
                  </td>
                  <td className="px-4 py-3">
                    <div>
                      <span className="text-sm text-white font-mono">{log.resource}</span>
                      <span className="text-xs text-zinc-500 ml-2">({log.resourceType})</span>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <StatusBadge 
                      status={log.status === 'success' ? 'ok' : log.status === 'failure' ? 'error' : 'warn'}
                      size="sm"
                    />
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400 font-mono">{log.ip}</span>
                  </td>
                  <td className="px-4 py-3">
                    <Button variant="ghost" size="icon" className="text-zinc-400">
                      <Eye className="w-4 h-4" />
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Log Detail Modal */}
      {selectedLog && (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
          <div className="bg-[#111118] rounded-xl border border-white/10 w-full max-w-2xl max-h-[90vh] overflow-auto">
            <div className="p-6 border-b border-white/5 flex items-center justify-between">
              <h2 className="text-xl font-bold text-white">Log Details</h2>
              <button 
                onClick={() => setSelectedLog(null)} 
                className="text-zinc-400 hover:text-white"
              >
                <AlertTriangle className="w-5 h-5" />
              </button>
            </div>
            <div className="p-6 space-y-4">
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="text-xs text-zinc-500">Log ID</label>
                  <p className="text-sm text-white font-mono">{selectedLog.id}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">Timestamp</label>
                  <p className="text-sm text-white">{selectedLog.timestamp}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">User</label>
                  <p className="text-sm text-white">{selectedLog.user}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">User ID</label>
                  <p className="text-sm text-white font-mono">{selectedLog.userId}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">Action</label>
                  <Badge variant="outline" className={cn('mt-1', actionColors[selectedLog.action])}>
                    {selectedLog.action}
                  </Badge>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">Status</label>
                  <div className="mt-1">
                    <StatusBadge 
                      status={selectedLog.status === 'success' ? 'ok' : selectedLog.status === 'failure' ? 'error' : 'warn'}
                      size="sm"
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">Resource</label>
                  <p className="text-sm text-white font-mono">{selectedLog.resource}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">Resource Type</label>
                  <p className="text-sm text-white">{selectedLog.resourceType}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">IP Address</label>
                  <p className="text-sm text-white font-mono">{selectedLog.ip}</p>
                </div>
                <div>
                  <label className="text-xs text-zinc-500">User Agent</label>
                  <p className="text-sm text-white">{selectedLog.userAgent}</p>
                </div>
              </div>
              {selectedLog.details && (
                <div>
                  <label className="text-xs text-zinc-500">Details</label>
                  <p className="text-sm text-white mt-1 p-3 bg-white/5 rounded-lg">{selectedLog.details}</p>
                </div>
              )}
              <div className="flex justify-end gap-2 pt-4">
                <Button variant="outline" className="border-white/10 text-zinc-300" onClick={() => setSelectedLog(null)}>
                  Close
                </Button>
                <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
                  <Download className="w-4 h-4" />
                  Export
                </Button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

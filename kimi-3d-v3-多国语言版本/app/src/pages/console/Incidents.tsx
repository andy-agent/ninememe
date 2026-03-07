import { useState } from 'react';
import { 
  AlertTriangle, 
  Search, 
  Clock,
  User,
  CheckCircle2,
  MoreVertical,
  FileText,
  TrendingUp,
  Activity,
  MessageSquare
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { cn } from '@/lib/utils';

interface Incident {
  id: string;
  title: string;
  description: string;
  severity: 'critical' | 'high' | 'medium' | 'low';
  status: 'open' | 'investigating' | 'resolved' | 'closed';
  createdAt: string;
  resolvedAt?: string;
  assignee?: string;
  affectedServices: string[];
  rca?: string;
  comments: number;
}

const mockIncidents: Incident[] = [
  { id: 'INC-4521', title: 'High Latency on CN-East Exit', description: 'Exit node experiencing latency >250ms affecting user sessions', severity: 'high', status: 'investigating', createdAt: '2024-03-15 09:23:00', assignee: 'sre-oncall@example.com', affectedServices: ['exit-cn-012', 'relay-ap-001'], comments: 12 },
  { id: 'INC-4520', title: 'Circuit Breaker Triggered', description: 'Automatic circuit breaker activated on exit-us-045 due to error rate', severity: 'medium', status: 'resolved', createdAt: '2024-03-15 08:15:00', resolvedAt: '2024-03-15 08:45:00', assignee: 'platform-team@example.com', affectedServices: ['exit-us-045'], rca: 'Temporary network partition caused increased error rates. Circuit breaker functioned as expected.', comments: 5 },
  { id: 'INC-4519', title: 'Token Bridge Delay', description: 'Settlement batch processing delayed by 15 minutes', severity: 'medium', status: 'resolved', createdAt: '2024-03-14 22:00:00', resolvedAt: '2024-03-14 22:20:00', assignee: 'blockchain-team@example.com', affectedServices: ['token-bridge', 'settlements'], rca: 'High network congestion caused transaction confirmation delays.', comments: 3 },
  { id: 'INC-4518', title: 'DDoS Attack Mitigated', description: 'Layer 7 DDoS attack detected and mitigated by Iron Dome', severity: 'critical', status: 'closed', createdAt: '2024-03-14 14:30:00', resolvedAt: '2024-03-14 14:35:00', assignee: 'security-team@example.com', affectedServices: ['relay-us-001', 'relay-eu-001'], rca: 'Automated DDoS protection successfully blocked 2.3M malicious requests.', comments: 8 },
  { id: 'INC-4517', title: 'Host Node Offline', description: 'Host node host-us-1247 reported offline', severity: 'low', status: 'open', createdAt: '2024-03-14 10:00:00', assignee: 'host-ops@example.com', affectedServices: ['host-us-1247'], comments: 2 },
  { id: 'INC-4516', title: 'Policy Engine Latency', description: 'Policy evaluation latency exceeded 100ms threshold', severity: 'medium', status: 'resolved', createdAt: '2024-03-13 16:20:00', resolvedAt: '2024-03-13 17:00:00', assignee: 'policy-team@example.com', affectedServices: ['policy-engine'], rca: 'Database query optimization reduced evaluation time by 60%.', comments: 4 },
];

const severityConfig = {
  critical: { color: 'bg-red-500 text-white', label: 'Critical' },
  high: { color: 'bg-orange-500 text-white', label: 'High' },
  medium: { color: 'bg-amber-500 text-black', label: 'Medium' },
  low: { color: 'bg-blue-500 text-white', label: 'Low' },
};

export function Incidents() {
  const [searchQuery, setSearchQuery] = useState('');
  const [severityFilter, setSeverityFilter] = useState<string>('all');
  const [statusFilter, setStatusFilter] = useState<string>('all');
  const [selectedIncident, setSelectedIncident] = useState<Incident | null>(null);

  const filteredIncidents = mockIncidents.filter(inc => {
    const matchesSearch = inc.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         inc.description.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         inc.id.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesSeverity = severityFilter === 'all' || inc.severity === severityFilter;
    const matchesStatus = statusFilter === 'all' || inc.status === statusFilter;
    return matchesSearch && matchesSeverity && matchesStatus;
  });

  const stats = {
    open: mockIncidents.filter(i => i.status === 'open' || i.status === 'investigating').length,
    resolved: mockIncidents.filter(i => i.status === 'resolved').length,
    critical: mockIncidents.filter(i => i.severity === 'critical').length,
    mttr: '23m',
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Incidents & RCA</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Track and manage incidents with root cause analysis
          </p>
        </div>
        <Button className="gap-2 bg-red-600 hover:bg-red-700">
          <AlertTriangle className="w-4 h-4" />
          Report Incident
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Open</span>
            <div className="w-2 h-2 rounded-full bg-red-400" />
          </div>
          <div className="text-2xl font-bold text-red-400 mt-2">{stats.open}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Resolved (24h)</span>
            <div className="w-2 h-2 rounded-full bg-emerald-400" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.resolved}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Critical</span>
            <div className="w-2 h-2 rounded-full bg-red-500" />
          </div>
          <div className="text-2xl font-bold text-red-500 mt-2">{stats.critical}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">MTTR</span>
            <Clock className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.mttr}</div>
        </div>
      </div>

      {/* Filters */}
      <div className="flex items-center gap-4 flex-wrap">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search incidents..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <div className="flex items-center gap-2">
          <span className="text-sm text-zinc-500">Severity:</span>
          {(['all', 'critical', 'high', 'medium', 'low'] as const).map((sev) => (
            <button
              key={sev}
              onClick={() => setSeverityFilter(sev)}
              className={cn(
                'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
                severityFilter === sev
                  ? 'bg-blue-500/20 text-blue-400'
                  : 'text-zinc-400 hover:text-white hover:bg-white/5'
              )}
            >
              {sev.charAt(0).toUpperCase() + sev.slice(1)}
            </button>
          ))}
        </div>
        <div className="flex items-center gap-2">
          <span className="text-sm text-zinc-500">Status:</span>
          {(['all', 'open', 'investigating', 'resolved', 'closed'] as const).map((st) => (
            <button
              key={st}
              onClick={() => setStatusFilter(st)}
              className={cn(
                'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
                statusFilter === st
                  ? 'bg-blue-500/20 text-blue-400'
                  : 'text-zinc-400 hover:text-white hover:bg-white/5'
              )}
            >
              {st.charAt(0).toUpperCase() + st.slice(1)}
            </button>
          ))}
        </div>
      </div>

      {/* Incidents List */}
      <div className="space-y-4">
        {filteredIncidents.map((incident) => (
          <div
            key={incident.id}
            onClick={() => setSelectedIncident(incident)}
            className={cn(
              'bg-[#111118] rounded-xl border p-5 cursor-pointer transition-all',
              selectedIncident?.id === incident.id
                ? 'border-blue-500/50 ring-1 ring-blue-500/50'
                : 'border-white/5 hover:border-white/10'
            )}
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start gap-4">
                <div className={cn(
                  'w-10 h-10 rounded-lg flex items-center justify-center',
                  severityConfig[incident.severity].color
                )}>
                  <AlertTriangle className="w-5 h-5" />
                </div>
                <div>
                  <div className="flex items-center gap-2">
                    <span className="text-sm text-zinc-500 font-mono">{incident.id}</span>
                    <Badge className={severityConfig[incident.severity].color}>
                      {severityConfig[incident.severity].label}
                    </Badge>
                    <StatusBadge 
                      status={
                        incident.status === 'open' ? 'error' :
                        incident.status === 'investigating' ? 'warn' :
                        incident.status === 'resolved' ? 'ok' : 'neutral'
                      }
                      size="sm"
                    />
                  </div>
                  <h3 className="text-lg font-semibold text-white mt-1">{incident.title}</h3>
                  <p className="text-sm text-zinc-400 mt-1">{incident.description}</p>
                  <div className="flex items-center gap-4 mt-3">
                    <span className="flex items-center gap-1 text-xs text-zinc-500">
                      <Clock className="w-3 h-3" />
                      {incident.createdAt}
                    </span>
                    {incident.assignee && (
                      <span className="flex items-center gap-1 text-xs text-zinc-500">
                        <User className="w-3 h-3" />
                        {incident.assignee}
                      </span>
                    )}
                    <span className="flex items-center gap-1 text-xs text-zinc-500">
                      <MessageSquare className="w-3 h-3" />
                      {incident.comments} comments
                    </span>
                  </div>
                  <div className="flex items-center gap-2 mt-3">
                    <span className="text-xs text-zinc-500">Affected:</span>
                    {incident.affectedServices.map((service) => (
                      <Badge key={service} variant="outline" className="border-white/10 text-zinc-400 text-xs">
                        {service}
                      </Badge>
                    ))}
                  </div>
                </div>
              </div>
              <DropdownMenu>
                <DropdownMenuTrigger asChild>
                  <Button variant="ghost" size="icon" className="text-zinc-400">
                    <MoreVertical className="w-4 h-4" />
                  </Button>
                </DropdownMenuTrigger>
                <DropdownMenuContent align="end" className="bg-[#1A1A24] border-white/10">
                  <DropdownMenuItem className="text-zinc-300">
                    <Activity className="w-4 h-4 mr-2" />
                    View Details
                  </DropdownMenuItem>
                  <DropdownMenuItem className="text-zinc-300">
                    <FileText className="w-4 h-4 mr-2" />
                    View RCA
                  </DropdownMenuItem>
                  <DropdownMenuItem className="text-zinc-300">
                    <CheckCircle2 className="w-4 h-4 mr-2" />
                    Mark Resolved
                  </DropdownMenuItem>
                </DropdownMenuContent>
              </DropdownMenu>
            </div>
            {incident.rca && (
              <div className="mt-4 pt-4 border-t border-white/5">
                <div className="flex items-center gap-2 mb-2">
                  <TrendingUp className="w-4 h-4 text-emerald-400" />
                  <span className="text-sm font-medium text-emerald-400">Root Cause Analysis</span>
                </div>
                <p className="text-sm text-zinc-400">{incident.rca}</p>
              </div>
            )}
          </div>
        ))}
      </div>

      {/* Incident Trends */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
          <h3 className="text-lg font-semibold text-white mb-4">Incident Trends (7 Days)</h3>
          <div className="h-40 flex items-end gap-2">
            {[2, 5, 3, 8, 4, 6, 3].map((count, i) => (
              <div key={i} className="flex-1 flex flex-col items-center gap-1">
                <div className="w-full flex flex-col gap-1">
                  <div 
                    className="w-full bg-red-500/30 rounded-t-sm"
                    style={{ height: `${count * 8}px` }}
                  />
                </div>
                <span className="text-xs text-zinc-600">
                  {['M', 'T', 'W', 'T', 'F', 'S', 'S'][i]}
                </span>
              </div>
            ))}
          </div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
          <h3 className="text-lg font-semibold text-white mb-4">Severity Distribution</h3>
          <div className="space-y-3">
            {(['critical', 'high', 'medium', 'low'] as const).map((sev) => {
              const count = mockIncidents.filter(i => i.severity === sev).length;
              const percentage = (count / mockIncidents.length) * 100;
              return (
                <div key={sev} className="flex items-center gap-3">
                  <span className="text-sm text-zinc-400 w-20 capitalize">{sev}</span>
                  <div className="flex-1 h-2 bg-white/10 rounded-full overflow-hidden">
                    <div 
                      className={cn(
                        'h-full rounded-full',
                        sev === 'critical' && 'bg-red-500',
                        sev === 'high' && 'bg-orange-500',
                        sev === 'medium' && 'bg-amber-500',
                        sev === 'low' && 'bg-blue-500'
                      )}
                      style={{ width: `${percentage}%` }}
                    />
                  </div>
                  <span className="text-sm text-zinc-500 w-8">{count}</span>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
}

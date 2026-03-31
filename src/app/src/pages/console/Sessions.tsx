import { useState } from 'react';
import { 
  Activity, 
  Search, 
  Filter,
  Clock,
  Server,
  Shield,
  MoreVertical,
  X,
  Pause,
  Play
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { cn } from '@/lib/utils';

interface Session {
  id: string;
  userId: string;
  userEmail: string;
  endpoint: string;
  status: 'active' | 'idle' | 'closed' | 'error';
  startTime: string;
  duration: string;
  requests: number;
  bytesTransferred: number;
  encryption: 'AES-256-GCM' | 'ChaCha20-Poly1305';
  region: string;
}

const mockSessions: Session[] = [
  { id: 'sess-001', userId: 'usr-4521', userEmail: 'alice@example.com', endpoint: 'relay-us-001', status: 'active', startTime: '2024-03-15 09:23:45', duration: '2h 34m', requests: 1247, bytesTransferred: 45.2, encryption: 'AES-256-GCM', region: 'US-East' },
  { id: 'sess-002', userId: 'usr-8923', userEmail: 'bob@example.com', endpoint: 'relay-eu-001', status: 'active', startTime: '2024-03-15 10:15:22', duration: '1h 42m', requests: 892, bytesTransferred: 32.1, encryption: 'ChaCha20-Poly1305', region: 'EU-West' },
  { id: 'sess-003', userId: 'usr-1234', userEmail: 'carol@example.com', endpoint: 'exit-us-045', status: 'idle', startTime: '2024-03-15 08:45:10', duration: '3h 12m', requests: 423, bytesTransferred: 18.5, encryption: 'AES-256-GCM', region: 'US-West' },
  { id: 'sess-004', userId: 'usr-5678', userEmail: 'dave@example.com', endpoint: 'relay-ap-001', status: 'active', startTime: '2024-03-15 11:30:00', duration: '27m', requests: 234, bytesTransferred: 8.7, encryption: 'AES-256-GCM', region: 'APAC' },
  { id: 'sess-005', userId: 'usr-9012', userEmail: 'eve@example.com', endpoint: 'sha-us-003', status: 'error', startTime: '2024-03-15 07:20:15', duration: '4h 37m', requests: 89, bytesTransferred: 4.5, encryption: 'ChaCha20-Poly1305', region: 'US-East' },
  { id: 'sess-006', userId: 'usr-3456', userEmail: 'frank@example.com', endpoint: 'exit-eu-023', status: 'closed', startTime: '2024-03-15 06:10:30', duration: '5h 48m', requests: 1567, bytesTransferred: 67.3, encryption: 'AES-256-GCM', region: 'EU-Central' },
  { id: 'sess-007', userId: 'usr-7890', userEmail: 'grace@example.com', endpoint: 'relay-us-001', status: 'active', startTime: '2024-03-15 12:00:00', duration: '0m', requests: 12, bytesTransferred: 0.5, encryption: 'AES-256-GCM', region: 'US-East' },
];

export function Sessions() {
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'idle' | 'closed' | 'error'>('all');
  const [,] = useState<string[]>([]);

  const filteredSessions = mockSessions.filter(session => {
    const matchesSearch = session.userEmail.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         session.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         session.endpoint.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesStatus = statusFilter === 'all' || session.status === statusFilter;
    return matchesSearch && matchesStatus;
  });

  const stats = {
    total: mockSessions.length,
    active: mockSessions.filter(s => s.status === 'active').length,
    idle: mockSessions.filter(s => s.status === 'idle').length,
    error: mockSessions.filter(s => s.status === 'error').length,
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Sessions</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Monitor and manage active user sessions
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
            <Activity className="w-4 h-4" />
            Live View
          </Button>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Sessions</span>
            <Activity className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.total}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Active</span>
            <div className="w-2 h-2 rounded-full bg-emerald-400" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.active}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Idle</span>
            <div className="w-2 h-2 rounded-full bg-amber-400" />
          </div>
          <div className="text-2xl font-bold text-amber-400 mt-2">{stats.idle}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Errors</span>
            <div className="w-2 h-2 rounded-full bg-red-400" />
          </div>
          <div className="text-2xl font-bold text-red-400 mt-2">{stats.error}</div>
        </div>
      </div>

      {/* Filters */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search sessions..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <div className="flex items-center gap-2">
          {(['all', 'active', 'idle', 'closed', 'error'] as const).map((status) => (
            <button
              key={status}
              onClick={() => setStatusFilter(status)}
              className={cn(
                'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors',
                statusFilter === status
                  ? 'bg-blue-500/20 text-blue-400'
                  : 'text-zinc-400 hover:text-white hover:bg-white/5'
              )}
            >
              {status.charAt(0).toUpperCase() + status.slice(1)}
            </button>
          ))}
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Filter className="w-4 h-4" />
          More Filters
        </Button>
      </div>

      {/* Sessions Table */}
      <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                <th className="px-4 py-3 font-medium">Session ID</th>
                <th className="px-4 py-3 font-medium">User</th>
                <th className="px-4 py-3 font-medium">Endpoint</th>
                <th className="px-4 py-3 font-medium">Region</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 font-medium">Duration</th>
                <th className="px-4 py-3 font-medium">Requests</th>
                <th className="px-4 py-3 font-medium">Data</th>
                <th className="px-4 py-3 font-medium">Encryption</th>
                <th className="px-4 py-3 font-medium"></th>
              </tr>
            </thead>
            <tbody>
              {filteredSessions.map((session) => (
                <tr key={session.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                  <td className="px-4 py-3">
                    <span className="text-sm text-white font-mono">{session.id}</span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-2">
                      <div className="w-6 h-6 rounded-full bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center">
                        <span className="text-white text-xs">{session.userEmail[0].toUpperCase()}</span>
                      </div>
                      <span className="text-sm text-zinc-300">{session.userEmail}</span>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <span className="flex items-center gap-1 text-sm text-zinc-400">
                      <Server className="w-3 h-3" />
                      {session.endpoint}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{session.region}</span>
                  </td>
                  <td className="px-4 py-3">
                    <StatusBadge 
                      status={
                        session.status === 'active' ? 'ok' : 
                        session.status === 'idle' ? 'warn' : 
                        session.status === 'error' ? 'error' : 'neutral'
                      } 
                      size="sm"
                    />
                  </td>
                  <td className="px-4 py-3">
                    <span className="flex items-center gap-1 text-sm text-zinc-400">
                      <Clock className="w-3 h-3" />
                      {session.duration}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{session.requests.toLocaleString()}</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{session.bytesTransferred} MB</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="flex items-center gap-1 text-xs text-emerald-400">
                      <Shield className="w-3 h-3" />
                      {session.encryption}
                    </span>
                  </td>
                  <td className="px-4 py-3">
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
                          {session.status === 'active' ? (
                            <><Pause className="w-4 h-4 mr-2" /> Pause</>
                          ) : (
                            <><Play className="w-4 h-4 mr-2" /> Resume</>
                          )}
                        </DropdownMenuItem>
                        <DropdownMenuItem className="text-red-400">
                          <X className="w-4 h-4 mr-2" />
                          Terminate
                        </DropdownMenuItem>
                      </DropdownMenuContent>
                    </DropdownMenu>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Session Analytics */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
          <h3 className="text-lg font-semibold text-white mb-4">Session Duration Distribution</h3>
          <div className="h-40 flex items-end gap-2">
            {[15, 25, 45, 35, 55, 40, 30, 50, 35, 25, 20, 30].map((h, i) => (
              <div key={i} className="flex-1 flex flex-col items-center gap-1">
                <div 
                  className="w-full bg-blue-500/30 rounded-t-sm"
                  style={{ height: `${h * 2}px` }}
                />
                <span className="text-xs text-zinc-600">{i * 2}h</span>
              </div>
            ))}
          </div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
          <h3 className="text-lg font-semibold text-white mb-4">Regional Distribution</h3>
          <div className="space-y-3">
            {['US-East', 'EU-West', 'APAC', 'US-West', 'EU-Central'].map((region) => {
              const count = mockSessions.filter(s => s.region === region).length;
              const percentage = (count / mockSessions.length) * 100;
              return (
                <div key={region} className="flex items-center gap-3">
                  <span className="text-sm text-zinc-400 w-24">{region}</span>
                  <div className="flex-1 h-2 bg-white/10 rounded-full overflow-hidden">
                    <div 
                      className="h-full bg-blue-500 rounded-full"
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

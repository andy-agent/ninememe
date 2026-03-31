import { useState } from 'react';
import { 
  Server, 
  Plus, 
  Search, 
  MapPin,
  Activity,
  Cpu,
  HardDrive,
  TrendingUp,
  MoreVertical,
  Settings,
  Power,
  Trash2,
  Wallet,
  Globe,
  Shield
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

interface Host {
  id: string;
  name: string;
  region: string;
  status: 'online' | 'offline' | 'maintenance' | 'degraded';
  type: 'relay' | 'exit' | 'sha';
  uptime: string;
  cpuUsage: number;
  memoryUsage: number;
  diskUsage: number;
  bandwidth: number;
  earnings: number;
  staked: number;
  version: string;
  ip: string;
}

const mockHosts: Host[] = [
  { id: 'host-us-001', name: 'US-East Primary', region: 'US-East', status: 'online', type: 'relay', uptime: '99.99%', cpuUsage: 45, memoryUsage: 62, diskUsage: 34, bandwidth: 78.5, earnings: 5234.50, staked: 50000, version: 'v2.4.1', ip: '192.168.1.1' },
  { id: 'host-us-002', name: 'US-West Backup', region: 'US-West', status: 'online', type: 'relay', uptime: '99.95%', cpuUsage: 32, memoryUsage: 45, diskUsage: 28, bandwidth: 45.2, earnings: 3456.20, staked: 30000, version: 'v2.4.1', ip: '192.168.2.1' },
  { id: 'host-eu-001', name: 'EU-West Primary', region: 'EU-West', status: 'online', type: 'exit', uptime: '99.97%', cpuUsage: 67, memoryUsage: 78, diskUsage: 52, bandwidth: 92.1, earnings: 6789.30, staked: 75000, version: 'v2.4.0', ip: '10.0.1.1' },
  { id: 'host-eu-002', name: 'EU-Central Node', region: 'EU-Central', status: 'maintenance', type: 'exit', uptime: '98.50%', cpuUsage: 0, memoryUsage: 0, diskUsage: 45, bandwidth: 0, earnings: 1234.50, staked: 25000, version: 'v2.3.9', ip: '10.0.2.1' },
  { id: 'host-ap-001', name: 'APAC Singapore', region: 'APAC', status: 'online', type: 'sha', uptime: '99.92%', cpuUsage: 78, memoryUsage: 82, diskUsage: 67, bandwidth: 156.3, earnings: 8923.40, staked: 100000, version: 'v2.4.1', ip: '172.16.1.1' },
  { id: 'host-cn-001', name: 'CN-East Beijing', region: 'CN-East', status: 'degraded', type: 'exit', uptime: '95.50%', cpuUsage: 92, memoryUsage: 89, diskUsage: 78, bandwidth: 34.5, earnings: 2345.60, staked: 40000, version: 'v2.3.8', ip: '172.16.2.1' },
];

const hostTypes = {
  relay: { label: 'L0 Relay', color: 'bg-blue-500/10 text-blue-400' },
  exit: { label: 'L1 Exit', color: 'bg-emerald-500/10 text-emerald-400' },
  sha: { label: 'L2 SHA', color: 'bg-purple-500/10 text-purple-400' },
};

export function Hosts() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedHost, setSelectedHost] = useState<Host | null>(null);

  const filteredHosts = mockHosts.filter(host =>
    host.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    host.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
    host.region.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const stats = {
    total: mockHosts.length,
    online: mockHosts.filter(h => h.status === 'online').length,
    totalEarnings: mockHosts.reduce((sum, h) => sum + h.earnings, 0),
    totalStaked: mockHosts.reduce((sum, h) => sum + h.staked, 0),
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Host Portal</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage host nodes and monitor performance
          </p>
        </div>
        <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
          <Plus className="w-4 h-4" />
          Register Host
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Hosts</span>
            <Server className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.total}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Online</span>
            <div className="w-2 h-2 rounded-full bg-emerald-400" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.online}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Earnings</span>
            <Wallet className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.totalEarnings.toFixed(2)} NC</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Staked</span>
            <Shield className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">{stats.totalStaked.toLocaleString()} NC</div>
        </div>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search hosts..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
      </div>

      {/* Hosts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {filteredHosts.map((host) => (
          <div
            key={host.id}
            className={cn(
              'bg-[#111118] rounded-xl border p-5 cursor-pointer transition-all',
              selectedHost?.id === host.id
                ? 'border-blue-500/50 ring-1 ring-blue-500/50'
                : 'border-white/5 hover:border-white/10'
            )}
            onClick={() => setSelectedHost(selectedHost?.id === host.id ? null : host)}
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start gap-3">
                <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center', hostTypes[host.type].color)}>
                  <Server className="w-5 h-5" />
                </div>
                <div>
                  <div className="flex items-center gap-2">
                    <h3 className="text-sm font-semibold text-white">{host.name}</h3>
                    <StatusBadge 
                      status={
                        host.status === 'online' ? 'ok' :
                        host.status === 'degraded' ? 'warn' :
                        host.status === 'maintenance' ? 'neutral' : 'error'
                      }
                      size="sm"
                    />
                  </div>
                  <div className="flex items-center gap-2 mt-1">
                    <Badge variant="outline" className={cn('text-xs', hostTypes[host.type].color)}>
                      {hostTypes[host.type].label}
                    </Badge>
                    <span className="flex items-center gap-1 text-xs text-zinc-500">
                      <MapPin className="w-3 h-3" />
                      {host.region}
                    </span>
                  </div>
                </div>
              </div>
              <DropdownMenu>
                <DropdownMenuTrigger asChild onClick={(e) => e.stopPropagation()}>
                  <Button variant="ghost" size="icon" className="text-zinc-400">
                    <MoreVertical className="w-4 h-4" />
                  </Button>
                </DropdownMenuTrigger>
                <DropdownMenuContent align="end" className="bg-[#1A1A24] border-white/10">
                  <DropdownMenuItem className="text-zinc-300">
                    <Settings className="w-4 h-4 mr-2" />
                    Configure
                  </DropdownMenuItem>
                  <DropdownMenuItem className="text-zinc-300">
                    <Power className="w-4 h-4 mr-2" />
                    {host.status === 'online' ? 'Stop' : 'Start'}
                  </DropdownMenuItem>
                  <DropdownMenuItem className="text-red-400">
                    <Trash2 className="w-4 h-4 mr-2" />
                    Deregister
                  </DropdownMenuItem>
                </DropdownMenuContent>
              </DropdownMenu>
            </div>

            {/* Resource Usage */}
            <div className="grid grid-cols-4 gap-3 mt-4 pt-4 border-t border-white/5">
              <div>
                <div className="flex items-center gap-1 text-xs text-zinc-500 mb-1">
                  <Cpu className="w-3 h-3" />
                  CPU
                </div>
                <div className="flex items-center gap-2">
                  <div className="flex-1 h-1.5 bg-white/10 rounded-full overflow-hidden">
                    <div 
                      className={cn(
                        'h-full rounded-full',
                        host.cpuUsage > 80 ? 'bg-red-500' :
                        host.cpuUsage > 60 ? 'bg-amber-500' : 'bg-emerald-500'
                      )}
                      style={{ width: `${host.cpuUsage}%` }}
                    />
                  </div>
                  <span className="text-xs text-zinc-400">{host.cpuUsage}%</span>
                </div>
              </div>
              <div>
                <div className="flex items-center gap-1 text-xs text-zinc-500 mb-1">
                  <Activity className="w-3 h-3" />
                  RAM
                </div>
                <div className="flex items-center gap-2">
                  <div className="flex-1 h-1.5 bg-white/10 rounded-full overflow-hidden">
                    <div 
                      className={cn(
                        'h-full rounded-full',
                        host.memoryUsage > 80 ? 'bg-red-500' :
                        host.memoryUsage > 60 ? 'bg-amber-500' : 'bg-emerald-500'
                      )}
                      style={{ width: `${host.memoryUsage}%` }}
                    />
                  </div>
                  <span className="text-xs text-zinc-400">{host.memoryUsage}%</span>
                </div>
              </div>
              <div>
                <div className="flex items-center gap-1 text-xs text-zinc-500 mb-1">
                  <HardDrive className="w-3 h-3" />
                  Disk
                </div>
                <div className="flex items-center gap-2">
                  <div className="flex-1 h-1.5 bg-white/10 rounded-full overflow-hidden">
                    <div 
                      className={cn(
                        'h-full rounded-full',
                        host.diskUsage > 80 ? 'bg-red-500' :
                        host.diskUsage > 60 ? 'bg-amber-500' : 'bg-emerald-500'
                      )}
                      style={{ width: `${host.diskUsage}%` }}
                    />
                  </div>
                  <span className="text-xs text-zinc-400">{host.diskUsage}%</span>
                </div>
              </div>
              <div>
                <div className="text-xs text-zinc-500 mb-1">Uptime</div>
                <span className="text-xs text-emerald-400">{host.uptime}</span>
              </div>
            </div>

            {/* Earnings & Network */}
            <div className="flex items-center justify-between mt-4 pt-4 border-t border-white/5">
              <div className="flex items-center gap-4">
                <span className="flex items-center gap-1 text-xs text-zinc-400">
                  <TrendingUp className="w-3 h-3" />
                  {host.earnings.toFixed(2)} NC earned
                </span>
                <span className="flex items-center gap-1 text-xs text-zinc-400">
                  <Globe className="w-3 h-3" />
                  {host.bandwidth} GB/s
                </span>
              </div>
              <span className="text-xs text-zinc-500 font-mono">{host.ip}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

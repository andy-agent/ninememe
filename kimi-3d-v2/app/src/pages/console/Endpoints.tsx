import { useState } from 'react';
import { 
  Network, 
  Plus, 
  Search, 
  Filter,
  MapPin,
  Activity,
  MoreVertical,
  RefreshCw,
  Power,
  Trash2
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

interface Endpoint {
  id: string;
  name: string;
  type: 'L0' | 'L1' | 'L2';
  region: string;
  status: 'active' | 'inactive' | 'maintenance' | 'error';
  latency: number;
  load: number;
  uptime: string;
  version: string;
  connections: number;
  throughput: number;
}

const mockEndpoints: Endpoint[] = [
  { id: 'relay-us-001', name: 'US-East Relay', type: 'L0', region: 'US-East', status: 'active', latency: 45, load: 67, uptime: '99.99%', version: 'v2.4.1', connections: 1247, throughput: 45.2 },
  { id: 'relay-eu-001', name: 'EU-West Relay', type: 'L0', region: 'EU-West', status: 'active', latency: 52, load: 45, uptime: '99.97%', version: 'v2.4.1', connections: 892, throughput: 32.1 },
  { id: 'relay-ap-001', name: 'APAC Relay', type: 'L0', region: 'APAC', status: 'active', latency: 78, load: 56, uptime: '99.95%', version: 'v2.4.0', connections: 1567, throughput: 58.7 },
  { id: 'exit-us-045', name: 'US-West Exit', type: 'L1', region: 'US-West', status: 'active', latency: 120, load: 78, uptime: '99.92%', version: 'v2.3.9', connections: 423, throughput: 18.5 },
  { id: 'exit-eu-023', name: 'EU-Central Exit', type: 'L1', region: 'EU-Central', status: 'maintenance', latency: 0, load: 0, uptime: '99.85%', version: 'v2.3.8', connections: 0, throughput: 0 },
  { id: 'exit-cn-012', name: 'CN-East Exit', type: 'L1', region: 'CN-East', status: 'error', latency: 280, load: 92, uptime: '98.45%', version: 'v2.3.7', connections: 234, throughput: 8.2 },
  { id: 'sha-us-003', name: 'US-East SHA', type: 'L2', region: 'US-East', status: 'active', latency: 180, load: 56, uptime: '99.98%', version: 'v2.4.1', connections: 89, throughput: 4.5 },
  { id: 'sha-eu-007', name: 'EU-North SHA', type: 'L2', region: 'EU-North', status: 'active', latency: 195, load: 43, uptime: '99.96%', version: 'v2.4.0', connections: 67, throughput: 3.2 },
];

const typeConfig = {
  L0: { label: 'Relay', color: 'bg-blue-500/10 text-blue-400', description: 'Entry point nodes' },
  L1: { label: 'Exit', color: 'bg-emerald-500/10 text-emerald-400', description: 'Exit gateway nodes' },
  L2: { label: 'SHA', color: 'bg-purple-500/10 text-purple-400', description: 'Secure host anchors' },
};

export function Endpoints() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedType, setSelectedType] = useState<'all' | 'L0' | 'L1' | 'L2'>('all');
  const [selectedEndpoints, setSelectedEndpoints] = useState<string[]>([]);

  const filteredEndpoints = mockEndpoints.filter(ep => {
    const matchesSearch = ep.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         ep.id.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesType = selectedType === 'all' || ep.type === selectedType;
    return matchesSearch && matchesType;
  });

  const toggleSelection = (id: string) => {
    setSelectedEndpoints(prev => 
      prev.includes(id) ? prev.filter(i => i !== id) : [...prev, id]
    );
  };

  const selectAll = () => {
    if (selectedEndpoints.length === filteredEndpoints.length) {
      setSelectedEndpoints([]);
    } else {
      setSelectedEndpoints(filteredEndpoints.map(ep => ep.id));
    }
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Endpoints</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage network endpoints across all regions
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
            <RefreshCw className="w-4 h-4" />
            Refresh
          </Button>
          <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
            <Plus className="w-4 h-4" />
            Add Endpoint
          </Button>
        </div>
      </div>

      {/* Type Stats */}
      <div className="grid grid-cols-3 gap-4">
        {(['L0', 'L1', 'L2'] as const).map((type) => {
          const count = mockEndpoints.filter(ep => ep.type === type).length;
          const active = mockEndpoints.filter(ep => ep.type === type && ep.status === 'active').length;
          return (
            <div
              key={type}
              onClick={() => setSelectedType(selectedType === type ? 'all' : type)}
              className={cn(
                'p-4 rounded-xl border cursor-pointer transition-all',
                selectedType === type 
                  ? 'bg-white/10 border-blue-500/50' 
                  : 'bg-[#111118] border-white/5 hover:border-white/10'
              )}
            >
              <div className="flex items-center justify-between">
                <div>
                  <span className={cn('text-xs px-2 py-1 rounded-full', typeConfig[type].color)}>
                    {typeConfig[type].label}
                  </span>
                  <p className="text-xs text-zinc-500 mt-2">{typeConfig[type].description}</p>
                </div>
                <div className="text-right">
                  <div className="text-2xl font-bold text-white">{count}</div>
                  <div className="text-xs text-emerald-400">{active} active</div>
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Filters */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search endpoints..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Filter className="w-4 h-4" />
          Filters
        </Button>
        {selectedEndpoints.length > 0 && (
          <div className="flex items-center gap-2">
            <span className="text-sm text-zinc-400">{selectedEndpoints.length} selected</span>
            <Button variant="outline" size="sm" className="border-white/10 text-red-400">
              <Trash2 className="w-4 h-4" />
            </Button>
          </div>
        )}
      </div>

      {/* Endpoints Table */}
      <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                <th className="px-4 py-3">
                  <input
                    type="checkbox"
                    checked={selectedEndpoints.length === filteredEndpoints.length && filteredEndpoints.length > 0}
                    onChange={selectAll}
                    className="rounded border-white/20 bg-white/5"
                  />
                </th>
                <th className="px-4 py-3 font-medium">Endpoint</th>
                <th className="px-4 py-3 font-medium">Type</th>
                <th className="px-4 py-3 font-medium">Region</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 font-medium">Latency</th>
                <th className="px-4 py-3 font-medium">Load</th>
                <th className="px-4 py-3 font-medium">Connections</th>
                <th className="px-4 py-3 font-medium">Throughput</th>
                <th className="px-4 py-3 font-medium"></th>
              </tr>
            </thead>
            <tbody>
              {filteredEndpoints.map((endpoint) => (
                <tr key={endpoint.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                  <td className="px-4 py-3">
                    <input
                      type="checkbox"
                      checked={selectedEndpoints.includes(endpoint.id)}
                      onChange={() => toggleSelection(endpoint.id)}
                      className="rounded border-white/20 bg-white/5"
                    />
                  </td>
                  <td className="px-4 py-3">
                    <div>
                      <span className="text-sm text-white font-medium">{endpoint.name}</span>
                      <p className="text-xs text-zinc-500 font-mono">{endpoint.id}</p>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <span className={cn('text-xs px-2 py-1 rounded-full', typeConfig[endpoint.type].color)}>
                      {endpoint.type}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="flex items-center gap-1 text-sm text-zinc-400">
                      <MapPin className="w-3 h-3" />
                      {endpoint.region}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <StatusBadge 
                      status={
                        endpoint.status === 'active' ? 'ok' : 
                        endpoint.status === 'maintenance' ? 'warn' : 
                        endpoint.status === 'error' ? 'error' : 'neutral'
                      } 
                      size="sm"
                    />
                  </td>
                  <td className="px-4 py-3">
                    <span className={cn(
                      'text-sm font-mono',
                      endpoint.latency > 200 ? 'text-red-400' :
                      endpoint.latency > 100 ? 'text-amber-400' : 'text-emerald-400'
                    )}>
                      {endpoint.latency > 0 ? `${endpoint.latency}ms` : '-'}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-2">
                      <div className="w-16 h-1.5 bg-white/10 rounded-full overflow-hidden">
                        <div 
                          className={cn(
                            'h-full rounded-full',
                            endpoint.load > 80 ? 'bg-red-500' : 
                            endpoint.load > 60 ? 'bg-amber-500' : 'bg-emerald-500'
                          )}
                          style={{ width: `${endpoint.load}%` }}
                        />
                      </div>
                      <span className="text-xs text-zinc-500">{endpoint.load}%</span>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{endpoint.connections.toLocaleString()}</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{endpoint.throughput > 0 ? `${endpoint.throughput} MB/s` : '-'}</span>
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
                          View Metrics
                        </DropdownMenuItem>
                        <DropdownMenuItem className="text-zinc-300">
                          <Power className="w-4 h-4 mr-2" />
                          {endpoint.status === 'active' ? 'Stop' : 'Start'}
                        </DropdownMenuItem>
                        <DropdownMenuItem className="text-red-400">
                          <Trash2 className="w-4 h-4 mr-2" />
                          Remove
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

      {/* Network Topology Preview */}
      <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
        <div className="flex items-center justify-between mb-4">
          <h3 className="text-lg font-semibold text-white">Network Topology</h3>
          <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
            View Full Map
          </Button>
        </div>
        <div className="h-48 bg-[#0A0A0F] rounded-lg border border-white/5 flex items-center justify-center">
          <div className="text-center">
            <Network className="w-12 h-12 text-zinc-600 mx-auto mb-3" />
            <p className="text-zinc-500 text-sm">Interactive topology visualization</p>
            <p className="text-zinc-600 text-xs mt-1">Click "View Full Map" to explore</p>
          </div>
        </div>
      </div>
    </div>
  );
}

import { useState } from 'react';
import { 
  Shield, 
  Plus, 
  Search, 
  Play,
  Save,
  Copy,
  Trash2,
  MoreVertical,
  CheckCircle2,
  AlertTriangle,
  Code,
  FileText,
  Lock,
  Globe,
  Clock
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

interface Policy {
  id: string;
  name: string;
  description: string;
  type: 'access' | 'rate_limit' | 'encryption' | 'audit' | 'geo';
  status: 'active' | 'draft' | 'deprecated';
  version: string;
  createdAt: string;
  updatedAt: string;
  rules: number;
  appliedTo: string[];
  priority: number;
}

const mockPolicies: Policy[] = [
  { id: 'pol-001', name: 'Default Access Control', description: 'Base access control policy for all endpoints', type: 'access', status: 'active', version: 'v2.1', createdAt: '2024-01-15', updatedAt: '2024-03-10', rules: 12, appliedTo: ['All Projects'], priority: 100 },
  { id: 'pol-002', name: 'High-Frequency Rate Limit', description: 'Rate limiting for high-traffic endpoints', type: 'rate_limit', status: 'active', version: 'v1.5', createdAt: '2024-02-01', updatedAt: '2024-03-12', rules: 8, appliedTo: ['AI Inference Platform'], priority: 200 },
  { id: 'pol-003', name: 'Enterprise Encryption', description: 'Enhanced encryption requirements for enterprise', type: 'encryption', status: 'active', version: 'v3.0', createdAt: '2024-01-20', updatedAt: '2024-03-08', rules: 5, appliedTo: ['Enterprise Tier'], priority: 150 },
  { id: 'pol-004', name: 'GDPR Audit Trail', description: 'Comprehensive audit logging for GDPR compliance', type: 'audit', status: 'active', version: 'v1.2', createdAt: '2024-02-15', updatedAt: '2024-03-05', rules: 15, appliedTo: ['EU Projects'], priority: 300 },
  { id: 'pol-005', name: 'China Geo-Restriction', description: 'Geographic access controls for China region', type: 'geo', status: 'draft', version: 'v0.9', createdAt: '2024-03-01', updatedAt: '2024-03-14', rules: 6, appliedTo: ['CN-East Exit'], priority: 250 },
  { id: 'pol-006', name: 'Legacy Access Policy', description: 'Deprecated access policy for legacy systems', type: 'access', status: 'deprecated', version: 'v1.0', createdAt: '2023-11-01', updatedAt: '2024-01-01', rules: 8, appliedTo: [], priority: 50 },
];

const policyTypes = {
  access: { label: 'Access Control', icon: Lock, color: 'bg-blue-500/10 text-blue-400' },
  rate_limit: { label: 'Rate Limit', icon: Clock, color: 'bg-amber-500/10 text-amber-400' },
  encryption: { label: 'Encryption', icon: Shield, color: 'bg-emerald-500/10 text-emerald-400' },
  audit: { label: 'Audit', icon: FileText, color: 'bg-purple-500/10 text-purple-400' },
  geo: { label: 'Geographic', icon: Globe, color: 'bg-cyan-500/10 text-cyan-400' },
};

export function PolicyStudio() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedType, setSelectedType] = useState<string>('all');
  const [editorOpen, setEditorOpen] = useState(false);

  const filteredPolicies = mockPolicies.filter(policy => {
    const matchesSearch = policy.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         policy.description.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesType = selectedType === 'all' || policy.type === selectedType;
    return matchesSearch && matchesType;
  });

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Policy Studio</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Create and manage security policies across the network
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
            <Play className="w-4 h-4" />
            Test Policy
          </Button>
          <Button className="gap-2 bg-blue-600 hover:bg-blue-700" onClick={() => setEditorOpen(true)}>
            <Plus className="w-4 h-4" />
            New Policy
          </Button>
        </div>
      </div>

      {/* Policy Type Cards */}
      <div className="grid grid-cols-5 gap-4">
        {Object.entries(policyTypes).map(([type, config]) => {
          const Icon = config.icon;
          const count = mockPolicies.filter(p => p.type === type).length;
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
              <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center mb-3', config.color)}>
                <Icon className="w-5 h-5" />
              </div>
              <div className="text-sm font-medium text-white">{config.label}</div>
              <div className="text-xs text-zinc-500 mt-1">{count} policies</div>
            </div>
          );
        })}
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search policies..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <div className="flex items-center gap-2">
          <Badge variant="outline" className="border-white/10 text-zinc-400">
            {filteredPolicies.length} policies
          </Badge>
        </div>
      </div>

      {/* Policies List */}
      <div className="space-y-4">
        {filteredPolicies.map((policy) => {
          const typeConfig = policyTypes[policy.type];
          const TypeIcon = typeConfig.icon;
          return (
            <div
              key={policy.id}
              className="bg-[#111118] rounded-xl border border-white/5 p-6 hover:border-white/10 transition-colors"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-4">
                  <div className={cn('w-12 h-12 rounded-xl flex items-center justify-center', typeConfig.color)}>
                    <TypeIcon className="w-6 h-6" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <h3 className="text-lg font-semibold text-white">{policy.name}</h3>
                      <StatusBadge 
                        status={policy.status === 'active' ? 'ok' : policy.status === 'draft' ? 'warn' : 'neutral'} 
                        size="sm"
                      />
                      <span className="text-xs px-2 py-0.5 rounded-full bg-zinc-800 text-zinc-400">
                        {policy.version}
                      </span>
                    </div>
                    <p className="text-sm text-zinc-400 mt-1">{policy.description}</p>
                    <div className="flex items-center gap-4 mt-3">
                      <span className="text-xs text-zinc-500">
                        <span className="text-zinc-400">{policy.rules}</span> rules
                      </span>
                      <span className="text-xs text-zinc-500">
                        Priority: <span className="text-zinc-400">{policy.priority}</span>
                      </span>
                      <span className="text-xs text-zinc-500">
                        Updated {policy.updatedAt}
                      </span>
                    </div>
                    {policy.appliedTo.length > 0 && (
                      <div className="flex items-center gap-2 mt-3">
                        <span className="text-xs text-zinc-500">Applied to:</span>
                        {policy.appliedTo.map((target) => (
                          <Badge key={target} variant="outline" className="border-white/10 text-zinc-400 text-xs">
                            {target}
                          </Badge>
                        ))}
                      </div>
                    )}
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <Button variant="outline" size="sm" className="border-white/10 text-zinc-300 gap-1">
                    <Code className="w-4 h-4" />
                    Edit
                  </Button>
                  <DropdownMenu>
                    <DropdownMenuTrigger asChild>
                      <Button variant="ghost" size="icon" className="text-zinc-400">
                        <MoreVertical className="w-4 h-4" />
                      </Button>
                    </DropdownMenuTrigger>
                    <DropdownMenuContent align="end" className="bg-[#1A1A24] border-white/10">
                      <DropdownMenuItem className="text-zinc-300">
                        <Copy className="w-4 h-4 mr-2" />
                        Duplicate
                      </DropdownMenuItem>
                      <DropdownMenuItem className="text-zinc-300">
                        <Save className="w-4 h-4 mr-2" />
                        Export
                      </DropdownMenuItem>
                      <DropdownMenuItem className="text-red-400">
                        <Trash2 className="w-4 h-4 mr-2" />
                        Delete
                      </DropdownMenuItem>
                    </DropdownMenuContent>
                  </DropdownMenu>
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Policy Editor Placeholder */}
      {editorOpen && (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
          <div className="bg-[#111118] rounded-xl border border-white/10 w-full max-w-4xl max-h-[90vh] overflow-auto">
            <div className="p-6 border-b border-white/5 flex items-center justify-between">
              <h2 className="text-xl font-bold text-white">New Policy</h2>
              <button onClick={() => setEditorOpen(false)} className="text-zinc-400 hover:text-white">
                <AlertTriangle className="w-5 h-5" />
              </button>
            </div>
            <div className="p-6 space-y-4">
              <div>
                <label className="text-sm text-zinc-400">Policy Name</label>
                <Input className="bg-white/5 border-white/10 text-white mt-1" placeholder="Enter policy name" />
              </div>
              <div>
                <label className="text-sm text-zinc-400">Description</label>
                <Input className="bg-white/5 border-white/10 text-white mt-1" placeholder="Enter description" />
              </div>
              <div>
                <label className="text-sm text-zinc-400">Policy Rules (YAML)</label>
                <div className="mt-1 p-4 bg-[#0A0A0F] rounded-lg border border-white/5 font-mono text-sm text-zinc-400">
                  <pre>{`rules:
  - name: "rate_limit_rule"
    type: "rate_limit"
    config:
      requests_per_second: 100
      burst_size: 150
  - name: "access_control"
    type: "allow_list"
    config:
      ips:
        - "10.0.0.0/8"
        - "192.168.0.0/16"`}</pre>
                </div>
              </div>
              <div className="flex justify-end gap-2 pt-4">
                <Button variant="outline" className="border-white/10 text-zinc-300" onClick={() => setEditorOpen(false)}>
                  Cancel
                </Button>
                <Button className="bg-blue-600 hover:bg-blue-700 gap-2">
                  <CheckCircle2 className="w-4 h-4" />
                  Create Policy
                </Button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

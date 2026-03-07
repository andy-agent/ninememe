import { useState } from 'react';
import { 
  Bot, 
  Plus, 
  Search, 
  MessageSquare,
  Cpu,
  MoreVertical,
  Play,
  Pause,
  Settings,
  Trash2,
  Zap,
  Network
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

interface Agent {
  id: string;
  name: string;
  type: 'llm' | 'tool' | 'orchestrator' | 'custom';
  status: 'active' | 'idle' | 'error' | 'paused';
  version: string;
  endpoint: string;
  requests: number;
  latency: number;
  capabilities: string[];
  lastActive: string;
  a2aEnabled: boolean;
}

interface A2AConnection {
  id: string;
  from: string;
  to: string;
  status: 'connected' | 'disconnected' | 'error';
  messages: number;
  lastMessage: string;
}

const mockAgents: Agent[] = [
  { id: 'agent-001', name: 'Customer Support Bot', type: 'llm', status: 'active', version: 'v2.1', endpoint: 'relay-us-001', requests: 45231, latency: 145, capabilities: ['chat', 'classification', 'sentiment'], lastActive: '2 min ago', a2aEnabled: true },
  { id: 'agent-002', name: 'Data Processor', type: 'tool', status: 'active', version: 'v1.5', endpoint: 'relay-eu-001', requests: 12890, latency: 89, capabilities: ['etl', 'transform', 'validate'], lastActive: '5 min ago', a2aEnabled: false },
  { id: 'agent-003', name: 'Workflow Orchestrator', type: 'orchestrator', status: 'active', version: 'v3.0', endpoint: 'exit-us-045', requests: 5672, latency: 234, capabilities: ['schedule', 'coordinate', 'monitor'], lastActive: '1 min ago', a2aEnabled: true },
  { id: 'agent-004', name: 'Code Assistant', type: 'llm', status: 'idle', version: 'v2.0', endpoint: 'relay-ap-001', requests: 8923, latency: 0, capabilities: ['code-gen', 'review', 'explain'], lastActive: '15 min ago', a2aEnabled: true },
  { id: 'agent-005', name: 'Custom Analytics', type: 'custom', status: 'error', version: 'v1.2', endpoint: 'exit-cn-012', requests: 1234, latency: 0, capabilities: ['analyze', 'report'], lastActive: '1 hour ago', a2aEnabled: false },
  { id: 'agent-006', name: 'Document Parser', type: 'tool', status: 'active', version: 'v1.8', endpoint: 'sha-us-003', requests: 3456, latency: 67, capabilities: ['ocr', 'extract', 'classify'], lastActive: '3 min ago', a2aEnabled: true },
];

const mockConnections: A2AConnection[] = [
  { id: 'conn-001', from: 'agent-003', to: 'agent-001', status: 'connected', messages: 1247, lastMessage: '2 min ago' },
  { id: 'conn-002', from: 'agent-003', to: 'agent-002', status: 'connected', messages: 892, lastMessage: '5 min ago' },
  { id: 'conn-003', from: 'agent-001', to: 'agent-006', status: 'connected', messages: 456, lastMessage: '3 min ago' },
  { id: 'conn-004', from: 'agent-004', to: 'agent-003', status: 'disconnected', messages: 0, lastMessage: '15 min ago' },
];

const agentTypes = {
  llm: { label: 'LLM', color: 'bg-purple-500/10 text-purple-400', icon: MessageSquare },
  tool: { label: 'Tool', color: 'bg-blue-500/10 text-blue-400', icon: Cpu },
  orchestrator: { label: 'Orchestrator', color: 'bg-emerald-500/10 text-emerald-400', icon: Network },
  custom: { label: 'Custom', color: 'bg-amber-500/10 text-amber-400', icon: Bot },
};

export function Agents() {
  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState<'agents' | 'a2a'>('agents');

  const filteredAgents = mockAgents.filter(agent =>
    agent.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    agent.id.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const stats = {
    total: mockAgents.length,
    active: mockAgents.filter(a => a.status === 'active').length,
    a2aEnabled: mockAgents.filter(a => a.a2aEnabled).length,
    totalRequests: mockAgents.reduce((sum, a) => sum + a.requests, 0),
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Agents / A2A</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage AI agents and agent-to-agent communication
          </p>
        </div>
        <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
          <Plus className="w-4 h-4" />
          Deploy Agent
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Agents</span>
            <Bot className="w-4 h-4 text-zinc-500" />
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
            <span className="text-sm text-zinc-400">A2A Enabled</span>
            <Network className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">{stats.a2aEnabled}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Requests</span>
            <Zap className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.totalRequests.toLocaleString()}</div>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-2 border-b border-white/5">
        <button
          onClick={() => setActiveTab('agents')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'agents'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Agents
        </button>
        <button
          onClick={() => setActiveTab('a2a')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'a2a'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          A2A Connections
          <Badge variant="outline" className="ml-2 border-blue-500/30 text-blue-400 text-xs">
            {mockConnections.filter(c => c.status === 'connected').length}
          </Badge>
        </button>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder={activeTab === 'agents' ? "Search agents..." : "Search connections..."}
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
      </div>

      {activeTab === 'agents' ? (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
          {filteredAgents.map((agent) => {
            const typeConfig = agentTypes[agent.type];
            const TypeIcon = typeConfig.icon;
            return (
              <div
                key={agent.id}
                className="bg-[#111118] rounded-xl border border-white/5 p-5 hover:border-white/10 transition-colors"
              >
                <div className="flex items-start justify-between">
                  <div className="flex items-start gap-3">
                    <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center', typeConfig.color)}>
                      <TypeIcon className="w-5 h-5" />
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className="text-sm font-semibold text-white">{agent.name}</h3>
                        <StatusBadge 
                          status={
                            agent.status === 'active' ? 'ok' :
                            agent.status === 'idle' ? 'warn' :
                            agent.status === 'error' ? 'error' : 'neutral'
                          }
                          size="sm"
                        />
                      </div>
                      <div className="flex items-center gap-2 mt-1">
                        <Badge variant="outline" className={cn('text-xs', typeConfig.color)}>
                          {typeConfig.label}
                        </Badge>
                        <span className="text-xs text-zinc-500">{agent.version}</span>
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
                        <Settings className="w-4 h-4 mr-2" />
                        Configure
                      </DropdownMenuItem>
                      <DropdownMenuItem className="text-zinc-300">
                        {agent.status === 'active' ? (
                          <><Pause className="w-4 h-4 mr-2" /> Pause</>
                        ) : (
                          <><Play className="w-4 h-4 mr-2" /> Start</>
                        )}
                      </DropdownMenuItem>
                      <DropdownMenuItem className="text-red-400">
                        <Trash2 className="w-4 h-4 mr-2" />
                        Delete
                      </DropdownMenuItem>
                    </DropdownMenuContent>
                  </DropdownMenu>
                </div>

                <div className="grid grid-cols-3 gap-4 mt-4 pt-4 border-t border-white/5">
                  <div>
                    <div className="text-xs text-zinc-500">Requests</div>
                    <div className="text-sm text-white font-medium">{agent.requests.toLocaleString()}</div>
                  </div>
                  <div>
                    <div className="text-xs text-zinc-500">Latency</div>
                    <div className={cn(
                      'text-sm font-medium',
                      agent.latency > 200 ? 'text-red-400' :
                      agent.latency > 100 ? 'text-amber-400' : 'text-emerald-400'
                    )}>
                      {agent.latency > 0 ? `${agent.latency}ms` : '-'}
                    </div>
                  </div>
                  <div>
                    <div className="text-xs text-zinc-500">Last Active</div>
                    <div className="text-sm text-zinc-400">{agent.lastActive}</div>
                  </div>
                </div>

                <div className="flex items-center gap-2 mt-4">
                  <span className="text-xs text-zinc-500">Capabilities:</span>
                  {agent.capabilities.map((cap) => (
                    <Badge key={cap} variant="outline" className="border-white/10 text-zinc-400 text-xs">
                      {cap}
                    </Badge>
                  ))}
                </div>

                {agent.a2aEnabled && (
                  <div className="flex items-center gap-2 mt-3 pt-3 border-t border-white/5">
                    <Network className="w-3 h-3 text-blue-400" />
                    <span className="text-xs text-blue-400">A2A Enabled</span>
                  </div>
                )}
              </div>
            );
          })}
        </div>
      ) : (
        <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                  <th className="px-4 py-3 font-medium">Connection</th>
                  <th className="px-4 py-3 font-medium">Status</th>
                  <th className="px-4 py-3 font-medium">Messages</th>
                  <th className="px-4 py-3 font-medium">Last Message</th>
                </tr>
              </thead>
              <tbody>
                {mockConnections.map((conn) => (
                  <tr key={conn.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        <span className="text-sm text-white">{mockAgents.find(a => a.id === conn.from)?.name}</span>
                        <ArrowRightIcon className="w-4 h-4 text-zinc-500" />
                        <span className="text-sm text-white">{mockAgents.find(a => a.id === conn.to)?.name}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge 
                        status={conn.status === 'connected' ? 'ok' : conn.status === 'error' ? 'error' : 'warn'}
                        size="sm"
                      />
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-white">{conn.messages.toLocaleString()}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{conn.lastMessage}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}

function ArrowRightIcon({ className }: { className?: string }) {
  return (
    <svg className={className} width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M5 12h14" />
      <path d="m12 5 7 7-7 7" />
    </svg>
  );
}

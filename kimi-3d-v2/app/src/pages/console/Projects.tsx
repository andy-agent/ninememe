import { useState } from 'react';
import { 
  FolderKanban, 
  Plus, 
  Search, 
  MoreVertical,
  Globe,
  Shield,
  Activity,
  Users,
  Settings,
  ExternalLink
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

interface Project {
  id: string;
  name: string;
  description: string;
  environments: Environment[];
  status: 'active' | 'paused' | 'archived';
  createdAt: string;
  owner: string;
  region: string;
}

interface Environment {
  id: string;
  name: string;
  type: 'production' | 'staging' | 'development';
  status: 'healthy' | 'degraded' | 'down';
  endpoints: number;
  sessions: number;
}

const mockProjects: Project[] = [
  {
    id: 'proj-001',
    name: 'AI Inference Platform',
    description: 'Production-grade LLM inference infrastructure',
    environments: [
      { id: 'env-001', name: 'Production', type: 'production', status: 'healthy', endpoints: 12, sessions: 1247 },
      { id: 'env-002', name: 'Staging', type: 'staging', status: 'healthy', endpoints: 4, sessions: 45 },
    ],
    status: 'active',
    createdAt: '2024-01-15',
    owner: 'team-ml@example.com',
    region: 'US-East',
  },
  {
    id: 'proj-002',
    name: 'Data Pipeline Service',
    description: 'Real-time data processing and analytics',
    environments: [
      { id: 'env-003', name: 'Production', type: 'production', status: 'degraded', endpoints: 8, sessions: 523 },
      { id: 'env-004', name: 'Dev', type: 'development', status: 'healthy', endpoints: 2, sessions: 12 },
    ],
    status: 'active',
    createdAt: '2024-02-20',
    owner: 'team-data@example.com',
    region: 'EU-West',
  },
  {
    id: 'proj-003',
    name: 'Multi-Agent System',
    description: 'Distributed AI agent orchestration',
    environments: [
      { id: 'env-005', name: 'Production', type: 'production', status: 'healthy', endpoints: 24, sessions: 3456 },
    ],
    status: 'active',
    createdAt: '2024-03-10',
    owner: 'team-ai@example.com',
    region: 'APAC',
  },
  {
    id: 'proj-004',
    name: 'Legacy Migration',
    description: 'Legacy system migration project',
    environments: [
      { id: 'env-006', name: 'Staging', type: 'staging', status: 'down', endpoints: 0, sessions: 0 },
    ],
    status: 'paused',
    createdAt: '2023-11-05',
    owner: 'team-platform@example.com',
    region: 'US-West',
  },
];

export function Projects() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedProject, setSelectedProject] = useState<Project | null>(null);

  const filteredProjects = mockProjects.filter(p => 
    p.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    p.description.toLowerCase().includes(searchQuery.toLowerCase())
  );

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Projects & Environments</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage your projects and deployment environments
          </p>
        </div>
        <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
          <Plus className="w-4 h-4" />
          New Project
        </Button>
      </div>

      {/* Search and Filters */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search projects..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <div className="flex items-center gap-2">
          <Badge variant="outline" className="border-white/10 text-zinc-400 cursor-pointer hover:bg-white/5">
            All
          </Badge>
          <Badge variant="outline" className="border-white/10 text-zinc-400 cursor-pointer hover:bg-white/5">
            Active
          </Badge>
          <Badge variant="outline" className="border-white/10 text-zinc-400 cursor-pointer hover:bg-white/5">
            Archived
          </Badge>
        </div>
      </div>

      {/* Projects Grid */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
        {filteredProjects.map((project) => (
          <div
            key={project.id}
            className={cn(
              'bg-[#111118] rounded-xl border border-white/5 overflow-hidden transition-all',
              selectedProject?.id === project.id && 'ring-2 ring-blue-500/50'
            )}
            onClick={() => setSelectedProject(project)}
          >
            {/* Project Header */}
            <div className="p-6 border-b border-white/5">
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-4">
                  <div className="w-12 h-12 rounded-xl bg-gradient-to-br from-blue-500/20 to-purple-500/20 flex items-center justify-center">
                    <FolderKanban className="w-6 h-6 text-blue-400" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <h3 className="text-lg font-semibold text-white">{project.name}</h3>
                      <StatusBadge 
                        status={project.status === 'active' ? 'ok' : project.status === 'paused' ? 'warn' : 'neutral'} 
                        size="sm"
                      />
                    </div>
                    <p className="text-sm text-zinc-400 mt-1">{project.description}</p>
                    <div className="flex items-center gap-4 mt-3">
                      <span className="flex items-center gap-1 text-xs text-zinc-500">
                        <Globe className="w-3 h-3" />
                        {project.region}
                      </span>
                      <span className="flex items-center gap-1 text-xs text-zinc-500">
                        <Users className="w-3 h-3" />
                        {project.owner}
                      </span>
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
                      Settings
                    </DropdownMenuItem>
                    <DropdownMenuItem className="text-zinc-300">
                      <ExternalLink className="w-4 h-4 mr-2" />
                      View Details
                    </DropdownMenuItem>
                  </DropdownMenuContent>
                </DropdownMenu>
              </div>
            </div>

            {/* Environments */}
            <div className="p-4 space-y-3">
              <h4 className="text-sm font-medium text-zinc-400 mb-3">Environments</h4>
              {project.environments.map((env) => (
                <div
                  key={env.id}
                  className="flex items-center justify-between p-3 rounded-lg bg-white/5 hover:bg-white/10 transition-colors"
                >
                  <div className="flex items-center gap-3">
                    <div className={cn(
                      'w-2 h-2 rounded-full',
                      env.status === 'healthy' && 'bg-emerald-400',
                      env.status === 'degraded' && 'bg-amber-400',
                      env.status === 'down' && 'bg-red-400'
                    )} />
                    <div>
                      <span className="text-sm text-white font-medium">{env.name}</span>
                      <Badge 
                        variant="outline" 
                        className={cn(
                          'ml-2 text-xs',
                          env.type === 'production' && 'border-red-500/30 text-red-400',
                          env.type === 'staging' && 'border-amber-500/30 text-amber-400',
                          env.type === 'development' && 'border-blue-500/30 text-blue-400'
                        )}
                      >
                        {env.type}
                      </Badge>
                    </div>
                  </div>
                  <div className="flex items-center gap-4 text-xs text-zinc-500">
                    <span className="flex items-center gap-1">
                      <Shield className="w-3 h-3" />
                      {env.endpoints} endpoints
                    </span>
                    <span className="flex items-center gap-1">
                      <Activity className="w-3 h-3" />
                      {env.sessions.toLocaleString()} sessions
                    </span>
                  </div>
                </div>
              ))}
            </div>

            {/* Footer */}
            <div className="px-6 py-3 border-t border-white/5 flex items-center justify-between">
              <span className="text-xs text-zinc-500">
                Created {project.createdAt}
              </span>
              <Button variant="ghost" size="sm" className="text-blue-400 hover:text-blue-300">
                Manage Environments
              </Button>
            </div>
          </div>
        ))}
      </div>

      {/* Quick Actions */}
      <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
        <h3 className="text-lg font-semibold text-white mb-4">Quick Actions</h3>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <Button variant="outline" className="border-white/10 text-zinc-300 hover:bg-white/5 h-auto py-4 flex-col gap-2">
            <Plus className="w-5 h-5" />
            <span className="text-sm">New Environment</span>
          </Button>
          <Button variant="outline" className="border-white/10 text-zinc-300 hover:bg-white/5 h-auto py-4 flex-col gap-2">
            <Shield className="w-5 h-5" />
            <span className="text-sm">Security Scan</span>
          </Button>
          <Button variant="outline" className="border-white/10 text-zinc-300 hover:bg-white/5 h-auto py-4 flex-col gap-2">
            <Activity className="w-5 h-5" />
            <span className="text-sm">Health Check</span>
          </Button>
          <Button variant="outline" className="border-white/10 text-zinc-300 hover:bg-white/5 h-auto py-4 flex-col gap-2">
            <Settings className="w-5 h-5" />
            <span className="text-sm">Bulk Config</span>
          </Button>
        </div>
      </div>
    </div>
  );
}

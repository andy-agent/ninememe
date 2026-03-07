import { useState } from 'react';
import { 
  Plug, 
  Plus, 
  Search, 
  XCircle,
  Settings,
  Webhook,
  Code,
  Database,
  Cloud,
  Shield,
  Trash2
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { Switch } from '@/components/ui/switch';
import { cn } from '@/lib/utils';

interface Integration {
  id: string;
  name: string;
  description: string;
  icon: React.ReactNode;
  category: string;
  status: 'connected' | 'disconnected' | 'error';
  connectedAt?: string;
  features: string[];
}

interface WebhookConfig {
  id: string;
  name: string;
  url: string;
  events: string[];
  status: 'active' | 'inactive';
  lastTriggered?: string;
}

const mockIntegrations: Integration[] = [
  { id: 'int-001', name: 'GitHub', description: 'Sync repositories and trigger deployments', icon: <Code className="w-6 h-6" />, category: 'Development', status: 'connected', connectedAt: '2024-01-15', features: ['Auto-deploy', 'PR comments'] },
  { id: 'int-002', name: 'Slack', description: 'Receive notifications in your channels', icon: <Cloud className="w-6 h-6" />, category: 'Communication', status: 'connected', connectedAt: '2024-02-01', features: ['Alerts', 'Commands'] },
  { id: 'int-003', name: 'Datadog', description: 'Monitor performance metrics', icon: <Database className="w-6 h-6" />, category: 'Monitoring', status: 'disconnected', features: ['Metrics', 'Dashboards'] },
  { id: 'int-004', name: 'Stripe', description: 'Process payments and subscriptions', icon: <Shield className="w-6 h-6" />, category: 'Payments', status: 'connected', connectedAt: '2023-12-10', features: ['Billing', 'Invoices'] },
  { id: 'int-005', name: 'AWS S3', description: 'Store and retrieve files', icon: <Cloud className="w-6 h-6" />, category: 'Storage', status: 'error', connectedAt: '2024-01-20', features: ['File storage', 'Backups'] },
];

const mockWebhooks: WebhookConfig[] = [
  { id: 'wh-001', name: 'Deployment Notifications', url: 'https://api.example.com/webhooks/deploy', events: ['deployment.success', 'deployment.failed'], status: 'active', lastTriggered: '2 min ago' },
  { id: 'wh-002', name: 'Incident Alerts', url: 'https://alerts.example.com/webhook', events: ['incident.created', 'incident.resolved'], status: 'active', lastTriggered: '1 hour ago' },
  { id: 'wh-003', name: 'Billing Events', url: 'https://billing.example.com/webhook', events: ['invoice.paid', 'invoice.failed'], status: 'inactive' },
];

const availableIntegrations = [
  { id: 'avail-001', name: 'Terraform', description: 'Infrastructure as Code', category: 'DevOps', icon: <Code className="w-6 h-6" /> },
  { id: 'avail-002', name: 'PagerDuty', description: 'Incident management', category: 'Operations', icon: <AlertIcon className="w-6 h-6" /> },
  { id: 'avail-003', name: 'Jira', description: 'Issue tracking', category: 'Project Management', icon: <Database className="w-6 h-6" /> },
];

function AlertIcon({ className }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z" />
      <line x1="12" y1="9" x2="12" y2="13" />
      <line x1="12" y1="17" x2="12.01" y2="17" />
    </svg>
  );
}

export function Integrations() {
  const [activeTab, setActiveTab] = useState<'integrations' | 'webhooks'>('integrations');
  const [searchQuery, setSearchQuery] = useState('');
  const [showAddModal, setShowAddModal] = useState(false);

  const filteredIntegrations = mockIntegrations.filter(i =>
    i.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    i.description.toLowerCase().includes(searchQuery.toLowerCase())
  );

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Integrations</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Connect NeutralNet with your favorite tools
          </p>
        </div>
        <Button 
          onClick={() => setShowAddModal(true)}
          className="gap-2 bg-blue-600 hover:bg-blue-700"
        >
          <Plus className="w-4 h-4" />
          Add Integration
        </Button>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-2 border-b border-white/5">
        <button
          onClick={() => setActiveTab('integrations')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors flex items-center gap-2',
            activeTab === 'integrations'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          <Plug className="w-4 h-4" />
          Integrations
          <Badge variant="outline" className="border-white/10 text-zinc-500 text-xs">
            {mockIntegrations.filter(i => i.status === 'connected').length}
          </Badge>
        </button>
        <button
          onClick={() => setActiveTab('webhooks')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors flex items-center gap-2',
            activeTab === 'webhooks'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          <Webhook className="w-4 h-4" />
          Webhooks
          <Badge variant="outline" className="border-white/10 text-zinc-500 text-xs">
            {mockWebhooks.length}
          </Badge>
        </button>
      </div>

      {activeTab === 'integrations' ? (
        <>
          {/* Search */}
          <div className="relative max-w-md">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
            <Input
              placeholder="Search integrations..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-10 bg-white/5 border-white/10 text-white"
            />
          </div>

          {/* Connected Integrations */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {filteredIntegrations.map((integration) => (
              <div
                key={integration.id}
                className="bg-[#111118] rounded-xl border border-white/5 p-5 hover:border-white/10 transition-colors"
              >
                <div className="flex items-start justify-between">
                  <div className="flex items-start gap-4">
                    <div className="w-12 h-12 rounded-xl bg-white/5 flex items-center justify-center text-zinc-400">
                      {integration.icon}
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className="text-sm font-semibold text-white">{integration.name}</h3>
                        <Badge 
                          variant="outline" 
                          className={cn(
                            'text-xs',
                            integration.status === 'connected' && 'border-emerald-500/30 text-emerald-400',
                            integration.status === 'disconnected' && 'border-zinc-500/30 text-zinc-500',
                            integration.status === 'error' && 'border-red-500/30 text-red-400'
                          )}
                        >
                          {integration.status}
                        </Badge>
                      </div>
                      <p className="text-xs text-zinc-500 mt-1">{integration.description}</p>
                      <div className="flex flex-wrap gap-1 mt-2">
                        {integration.features.map((feature) => (
                          <Badge key={feature} variant="outline" className="border-white/10 text-zinc-500 text-xs">
                            {feature}
                          </Badge>
                        ))}
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-1">
                    <Button variant="ghost" size="icon" className="text-zinc-500 hover:text-zinc-300">
                      <Settings className="w-4 h-4" />
                    </Button>
                    {integration.status === 'connected' && (
                      <Button variant="ghost" size="icon" className="text-zinc-500 hover:text-red-400">
                        <Trash2 className="w-4 h-4" />
                      </Button>
                    )}
                  </div>
                </div>
                {integration.connectedAt && (
                  <div className="mt-4 pt-4 border-t border-white/5 text-xs text-zinc-500">
                    Connected since {integration.connectedAt}
                  </div>
                )}
              </div>
            ))}
          </div>
        </>
      ) : (
        <>
          {/* Webhooks */}
          <div className="flex items-center justify-between">
            <div className="relative max-w-md flex-1">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
              <Input
                placeholder="Search webhooks..."
                className="pl-10 bg-white/5 border-white/10 text-white"
              />
            </div>
            <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
              <Plus className="w-4 h-4" />
              Add Webhook
            </Button>
          </div>

          <div className="space-y-4">
            {mockWebhooks.map((webhook) => (
              <div
                key={webhook.id}
                className="bg-[#111118] rounded-xl border border-white/5 p-5"
              >
                <div className="flex items-start justify-between">
                  <div className="flex items-start gap-4">
                    <div className="w-10 h-10 rounded-lg bg-blue-500/10 flex items-center justify-center">
                      <Webhook className="w-5 h-5 text-blue-400" />
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className="text-sm font-semibold text-white">{webhook.name}</h3>
                        <Switch 
                          checked={webhook.status === 'active'}
                          className="data-[state=checked]:bg-blue-600"
                        />
                      </div>
                      <code className="text-xs text-zinc-500 font-mono mt-1 block">{webhook.url}</code>
                      <div className="flex flex-wrap gap-1 mt-2">
                        {webhook.events.map((event) => (
                          <Badge key={event} variant="outline" className="border-white/10 text-zinc-500 text-xs">
                            {event}
                          </Badge>
                        ))}
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-1">
                    <Button variant="ghost" size="icon" className="text-zinc-500 hover:text-zinc-300">
                      <Settings className="w-4 h-4" />
                    </Button>
                    <Button variant="ghost" size="icon" className="text-zinc-500 hover:text-red-400">
                      <Trash2 className="w-4 h-4" />
                    </Button>
                  </div>
                </div>
                {webhook.lastTriggered && (
                  <div className="mt-4 pt-4 border-t border-white/5 text-xs text-zinc-500">
                    Last triggered {webhook.lastTriggered}
                  </div>
                )}
              </div>
            ))}
          </div>
        </>
      )}

      {/* Add Integration Modal */}
      {showAddModal && (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
          <div className="bg-[#111118] rounded-xl border border-white/10 w-full max-w-2xl max-h-[80vh] overflow-auto p-6">
            <div className="flex items-center justify-between mb-6">
              <h2 className="text-xl font-bold text-white">Add Integration</h2>
              <button 
                onClick={() => setShowAddModal(false)}
                className="text-zinc-500 hover:text-white"
              >
                <XCircle className="w-5 h-5" />
              </button>
            </div>
            <div className="relative mb-6">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
              <Input
                placeholder="Search available integrations..."
                className="pl-10 bg-white/5 border-white/10 text-white"
              />
            </div>
            <div className="space-y-3">
              {availableIntegrations.map((integration) => (
                <div
                  key={integration.id}
                  className="flex items-center justify-between p-4 bg-white/5 rounded-lg hover:bg-white/10 transition-colors cursor-pointer"
                >
                  <div className="flex items-center gap-4">
                    <div className="w-10 h-10 rounded-lg bg-white/5 flex items-center justify-center text-zinc-400">
                      {integration.icon}
                    </div>
                    <div>
                      <h3 className="text-sm font-medium text-white">{integration.name}</h3>
                      <p className="text-xs text-zinc-500">{integration.description}</p>
                    </div>
                  </div>
                  <Badge variant="outline" className="border-white/10 text-zinc-500 text-xs">
                    {integration.category}
                  </Badge>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

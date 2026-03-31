import { useState } from 'react';
import { 
  Key, 
  Plus, 
  Copy, 
  Eye, 
  EyeOff, 
  Trash2, 
  RefreshCw,
  Clock,
  Shield,
  AlertTriangle,
  CheckCircle2
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';

interface APIKey {
  id: string;
  name: string;
  key: string;
  prefix: string;
  createdAt: string;
  lastUsed: string;
  permissions: string[];
  status: 'active' | 'revoked';
}

const mockKeys: APIKey[] = [
  { 
    id: 'key-001', 
    name: 'Production API Key', 
    key: 'nn_live_51H8m...9xK2p', 
    prefix: 'nn_live',
    createdAt: '2024-01-15', 
    lastUsed: '2 hours ago',
    permissions: ['read', 'write'],
    status: 'active'
  },
  { 
    id: 'key-002', 
    name: 'Development API Key', 
    key: 'nn_test_7aB3...4cD9e', 
    prefix: 'nn_test',
    createdAt: '2024-02-20', 
    lastUsed: '5 minutes ago',
    permissions: ['read', 'write', 'delete'],
    status: 'active'
  },
  { 
    id: 'key-003', 
    name: 'Monitoring Key', 
    key: 'nn_live_9xK2...51H8m', 
    prefix: 'nn_live',
    createdAt: '2023-12-01', 
    lastUsed: '1 day ago',
    permissions: ['read'],
    status: 'active'
  },
  { 
    id: 'key-004', 
    name: 'Legacy Integration', 
    key: 'nn_live_aB3c...7xK2p', 
    prefix: 'nn_live',
    createdAt: '2023-06-15', 
    lastUsed: '3 months ago',
    permissions: ['read', 'write'],
    status: 'revoked'
  },
];

export function APIKeys() {
  const [keys, setKeys] = useState<APIKey[]>(mockKeys);
  const [showKey, setShowKey] = useState<string | null>(null);
  const [copied, setCopied] = useState<string | null>(null);
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [newKeyName, setNewKeyName] = useState('');
  const [newlyCreatedKey, setNewlyCreatedKey] = useState<string | null>(null);

  const handleCopy = (keyId: string, keyValue: string) => {
    navigator.clipboard.writeText(keyValue);
    setCopied(keyId);
    setTimeout(() => setCopied(null), 2000);
  };

  const handleRevoke = (keyId: string) => {
    setKeys(keys.map(k => k.id === keyId ? { ...k, status: 'revoked' } : k));
  };

  const handleCreate = () => {
    if (!newKeyName) return;
    
    const newKey: APIKey = {
      id: `key-${Date.now()}`,
      name: newKeyName,
      key: `nn_live_${Math.random().toString(36).substring(2, 15)}...${Math.random().toString(36).substring(2, 7)}`,
      prefix: 'nn_live',
      createdAt: new Date().toISOString().split('T')[0],
      lastUsed: 'Never',
      permissions: ['read'],
      status: 'active'
    };
    
    setKeys([newKey, ...keys]);
    setNewlyCreatedKey(newKey.key);
    setNewKeyName('');
    setShowCreateModal(false);
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">API Keys</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage API keys for programmatic access
          </p>
        </div>
        <Button 
          onClick={() => setShowCreateModal(true)}
          className="gap-2 bg-blue-600 hover:bg-blue-700"
        >
          <Plus className="w-4 h-4" />
          Create API Key
        </Button>
      </div>

      {/* Info Card */}
      <div className="bg-gradient-to-r from-blue-500/5 to-purple-500/5 rounded-xl border border-blue-500/20 p-4">
        <div className="flex items-start gap-3">
          <Shield className="w-5 h-5 text-blue-400 mt-0.5" />
          <div>
            <h3 className="text-sm font-medium text-white">Keep your API keys secure</h3>
            <p className="text-xs text-zinc-400 mt-1">
              Never share your API keys in client-side code or public repositories. 
              Use environment variables to store them securely.
            </p>
          </div>
        </div>
      </div>

      {/* Keys List */}
      <div className="space-y-4">
        {keys.map((apiKey) => (
          <div 
            key={apiKey.id}
            className={cn(
              'bg-[#111118] rounded-xl border p-5',
              apiKey.status === 'revoked' ? 'border-white/5 opacity-60' : 'border-white/5'
            )}
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start gap-4">
                <div className={cn(
                  'w-10 h-10 rounded-lg flex items-center justify-center',
                  apiKey.status === 'active' ? 'bg-blue-500/10' : 'bg-zinc-500/10'
                )}>
                  <Key className={cn(
                    'w-5 h-5',
                    apiKey.status === 'active' ? 'text-blue-400' : 'text-zinc-500'
                  )} />
                </div>
                <div>
                  <div className="flex items-center gap-2">
                    <h3 className="text-sm font-semibold text-white">{apiKey.name}</h3>
                    <Badge 
                      variant="outline" 
                      className={cn(
                        'text-xs',
                        apiKey.status === 'active' 
                          ? 'border-emerald-500/30 text-emerald-400' 
                          : 'border-zinc-500/30 text-zinc-500'
                      )}
                    >
                      {apiKey.status}
                    </Badge>
                  </div>
                  <div className="flex items-center gap-4 mt-2">
                    <code className="text-sm text-zinc-400 font-mono bg-white/5 px-2 py-1 rounded">
                      {showKey === apiKey.id ? apiKey.key : `${apiKey.prefix}_••••••••`}
                    </code>
                    <button
                      onClick={() => setShowKey(showKey === apiKey.id ? null : apiKey.id)}
                      className="text-zinc-500 hover:text-zinc-300"
                    >
                      {showKey === apiKey.id ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                    </button>
                    <button
                      onClick={() => handleCopy(apiKey.id, apiKey.key)}
                      className="text-zinc-500 hover:text-zinc-300"
                    >
                      {copied === apiKey.id ? <CheckCircle2 className="w-4 h-4 text-emerald-400" /> : <Copy className="w-4 h-4" />}
                    </button>
                  </div>
                </div>
              </div>
              <div className="flex items-center gap-2">
                {apiKey.status === 'active' && (
                  <Button 
                    variant="ghost" 
                    size="sm"
                    onClick={() => handleRevoke(apiKey.id)}
                    className="text-red-400 hover:text-red-300 hover:bg-red-500/10"
                  >
                    <Trash2 className="w-4 h-4 mr-1" />
                    Revoke
                  </Button>
                )}
              </div>
            </div>

            <div className="flex items-center gap-6 mt-4 pt-4 border-t border-white/5">
              <div className="flex items-center gap-2 text-xs text-zinc-500">
                <Clock className="w-3 h-3" />
                Created {apiKey.createdAt}
              </div>
              <div className="flex items-center gap-2 text-xs text-zinc-500">
                <RefreshCw className="w-3 h-3" />
                Last used {apiKey.lastUsed}
              </div>
              <div className="flex items-center gap-2">
                <span className="text-xs text-zinc-500">Permissions:</span>
                {apiKey.permissions.map((perm) => (
                  <Badge key={perm} variant="outline" className="border-white/10 text-zinc-400 text-xs capitalize">
                    {perm}
                  </Badge>
                ))}
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Create Modal */}
      {showCreateModal && (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
          <div className="bg-[#111118] rounded-xl border border-white/10 w-full max-w-md p-6">
            <h2 className="text-xl font-bold text-white mb-4">Create API Key</h2>
            <div className="space-y-4">
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Key name</label>
                <Input
                  value={newKeyName}
                  onChange={(e) => setNewKeyName(e.target.value)}
                  placeholder="e.g., Production API Key"
                  className="bg-white/5 border-white/10 text-white"
                />
              </div>
              <div className="p-3 bg-amber-500/5 border border-amber-500/20 rounded-lg">
                <div className="flex items-start gap-2">
                  <AlertTriangle className="w-4 h-4 text-amber-400 mt-0.5" />
                  <p className="text-xs text-amber-400">
                    Make sure to copy your API key now. You won't be able to see it again.
                  </p>
                </div>
              </div>
              <div className="flex gap-3">
                <Button
                  variant="outline"
                  onClick={() => setShowCreateModal(false)}
                  className="flex-1 border-white/10 text-zinc-300"
                >
                  Cancel
                </Button>
                <Button
                  onClick={handleCreate}
                  disabled={!newKeyName}
                  className="flex-1 bg-blue-600 hover:bg-blue-700"
                >
                  Create Key
                </Button>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* New Key Modal */}
      {newlyCreatedKey && (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
          <div className="bg-[#111118] rounded-xl border border-white/10 w-full max-w-md p-6">
            <div className="text-center mb-4">
              <div className="w-12 h-12 rounded-xl bg-emerald-500/10 flex items-center justify-center mx-auto mb-3">
                <CheckCircle2 className="w-6 h-6 text-emerald-400" />
              </div>
              <h2 className="text-xl font-bold text-white">API Key Created</h2>
              <p className="text-sm text-zinc-400 mt-1">
                Copy this key now. You won't be able to see it again.
              </p>
            </div>
            <div className="p-3 bg-white/5 rounded-lg mb-4">
              <code className="text-sm text-white font-mono break-all">{newlyCreatedKey}</code>
            </div>
            <Button
              onClick={() => {
                handleCopy('new', newlyCreatedKey);
                setNewlyCreatedKey(null);
              }}
              className="w-full bg-blue-600 hover:bg-blue-700"
            >
              <Copy className="w-4 h-4 mr-2" />
              Copy and Close
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}

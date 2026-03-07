import { useState } from 'react';
import { 
  Database, 
  Search, 
  Filter,
  FileText,
  Shield,
  Lock,
  Download,
  Eye,
  MoreVertical,
  CheckCircle2,
  Clock,
  Hash,
  Fingerprint
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { cn } from '@/lib/utils';

interface Evidence {
  id: string;
  hash: string;
  type: 'session_log' | 'audit_trail' | 'incident_report' | 'compliance_doc';
  title: string;
  description: string;
  createdAt: string;
  size: string;
  encryption: 'AES-256-GCM' | 'RSA-4096';
  chainVerified: boolean;
  retention: string;
  tags: string[];
}

const mockEvidence: Evidence[] = [
  { id: 'evd-001', hash: '0x7a3f...9e2d', type: 'session_log', title: 'Session Logs - March 2024', description: 'Complete session logs for all active endpoints', createdAt: '2024-03-15 00:00:00', size: '2.4 GB', encryption: 'AES-256-GCM', chainVerified: true, retention: '90 days', tags: ['session', 'march-2024'] },
  { id: 'evd-002', hash: '0x8b4c...1f3a', type: 'audit_trail', title: 'Audit Trail - Q1 2024', description: 'Quarterly audit trail for compliance review', createdAt: '2024-03-01 00:00:00', size: '856 MB', encryption: 'RSA-4096', chainVerified: true, retention: '7 years', tags: ['audit', 'compliance', 'q1-2024'] },
  { id: 'evd-003', hash: '0x9d5e...2g4b', type: 'incident_report', title: 'Incident #4521 Report', description: 'Detailed incident report with forensic analysis', createdAt: '2024-03-10 14:23:00', size: '45 MB', encryption: 'AES-256-GCM', chainVerified: true, retention: 'Permanent', tags: ['incident', 'forensic'] },
  { id: 'evd-004', hash: '0x1a6f...3h5c', type: 'compliance_doc', title: 'GDPR Compliance Certificate', description: 'Annual GDPR compliance verification document', createdAt: '2024-01-15 00:00:00', size: '12 MB', encryption: 'RSA-4096', chainVerified: true, retention: '10 years', tags: ['gdpr', 'compliance', 'certificate'] },
  { id: 'evd-005', hash: '0x2b7g...4i6d', type: 'session_log', title: 'Session Logs - February 2024', description: 'Complete session logs for all active endpoints', createdAt: '2024-02-29 00:00:00', size: '2.1 GB', encryption: 'AES-256-GCM', chainVerified: true, retention: '90 days', tags: ['session', 'february-2024'] },
  { id: 'evd-006', hash: '0x3c8h...5j7e', type: 'audit_trail', title: 'Policy Change Audit', description: 'Audit trail of all policy modifications', createdAt: '2024-03-12 09:00:00', size: '234 MB', encryption: 'AES-256-GCM', chainVerified: true, retention: '5 years', tags: ['policy', 'audit'] },
];

const evidenceTypes = {
  session_log: { label: 'Session Log', icon: FileText, color: 'bg-blue-500/10 text-blue-400' },
  audit_trail: { label: 'Audit Trail', icon: Clock, color: 'bg-purple-500/10 text-purple-400' },
  incident_report: { label: 'Incident Report', icon: Shield, color: 'bg-red-500/10 text-red-400' },
  compliance_doc: { label: 'Compliance', icon: CheckCircle2, color: 'bg-emerald-500/10 text-emerald-400' },
};

export function EvidenceVault() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedType, setSelectedType] = useState<string>('all');

  const filteredEvidence = mockEvidence.filter(ev => {
    const matchesSearch = ev.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         ev.description.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         ev.tags.some(t => t.toLowerCase().includes(searchQuery.toLowerCase()));
    const matchesType = selectedType === 'all' || ev.type === selectedType;
    return matchesSearch && matchesType;
  });

  const stats = {
    total: mockEvidence.length,
    totalSize: '5.7 GB',
    verified: mockEvidence.filter(e => e.chainVerified).length,
    permanent: mockEvidence.filter(e => e.retention === 'Permanent').length,
  };

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Evidence Vault</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Tamper-proof evidence storage with cryptographic verification
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
            <Fingerprint className="w-4 h-4" />
            Verify Chain
          </Button>
        </div>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Evidence</span>
            <Database className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.total}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Storage Used</span>
            <Database className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{stats.totalSize}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Chain Verified</span>
            <CheckCircle2 className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{stats.verified}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Permanent</span>
            <Lock className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-bold text-amber-400 mt-2">{stats.permanent}</div>
        </div>
      </div>

      {/* Type Filter */}
      <div className="flex items-center gap-2">
        <button
          onClick={() => setSelectedType('all')}
          className={cn(
            'px-4 py-2 rounded-lg text-sm font-medium transition-colors',
            selectedType === 'all'
              ? 'bg-blue-500/20 text-blue-400'
              : 'text-zinc-400 hover:text-white hover:bg-white/5'
          )}
        >
          All Types
        </button>
        {Object.entries(evidenceTypes).map(([type, config]) => (
          <button
            key={type}
            onClick={() => setSelectedType(type)}
            className={cn(
              'px-4 py-2 rounded-lg text-sm font-medium transition-colors',
              selectedType === type
                ? 'bg-blue-500/20 text-blue-400'
                : 'text-zinc-400 hover:text-white hover:bg-white/5'
            )}
          >
            {config.label}
          </button>
        ))}
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search evidence..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Filter className="w-4 h-4" />
          Filters
        </Button>
      </div>

      {/* Evidence Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {filteredEvidence.map((evidence) => {
          const typeConfig = evidenceTypes[evidence.type];
          const TypeIcon = typeConfig.icon;
          return (
            <div
              key={evidence.id}
              className="bg-[#111118] rounded-xl border border-white/5 p-5 hover:border-white/10 transition-colors"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-4">
                  <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center', typeConfig.color)}>
                    <TypeIcon className="w-5 h-5" />
                  </div>
                  <div className="flex-1">
                    <div className="flex items-center gap-2">
                      <h3 className="text-sm font-semibold text-white">{evidence.title}</h3>
                      {evidence.chainVerified && (
                        <Badge variant="outline" className="border-emerald-500/30 text-emerald-400 text-xs">
                          <CheckCircle2 className="w-3 h-3 mr-1" />
                          Verified
                        </Badge>
                      )}
                    </div>
                    <p className="text-xs text-zinc-400 mt-1">{evidence.description}</p>
                    <div className="flex items-center gap-3 mt-2">
                      <span className="flex items-center gap-1 text-xs text-zinc-500">
                        <Hash className="w-3 h-3" />
                        {evidence.hash}
                      </span>
                      <span className="flex items-center gap-1 text-xs text-zinc-500">
                        <Lock className="w-3 h-3" />
                        {evidence.encryption}
                      </span>
                    </div>
                    <div className="flex items-center gap-2 mt-3">
                      {evidence.tags.map((tag) => (
                        <Badge key={tag} variant="outline" className="border-white/10 text-zinc-500 text-xs">
                          {tag}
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
                      <Eye className="w-4 h-4 mr-2" />
                      View
                    </DropdownMenuItem>
                    <DropdownMenuItem className="text-zinc-300">
                      <Download className="w-4 h-4 mr-2" />
                      Download
                    </DropdownMenuItem>
                  </DropdownMenuContent>
                </DropdownMenu>
              </div>
              <div className="flex items-center justify-between mt-4 pt-4 border-t border-white/5">
                <div className="flex items-center gap-4 text-xs text-zinc-500">
                  <span>{evidence.size}</span>
                  <span className="flex items-center gap-1">
                    <Clock className="w-3 h-3" />
                    {evidence.createdAt}
                  </span>
                </div>
                <Badge variant="outline" className="border-white/10 text-zinc-400 text-xs">
                  Retention: {evidence.retention}
                </Badge>
              </div>
            </div>
          );
        })}
      </div>

      {/* Blockchain Verification Info */}
      <div className="bg-gradient-to-r from-emerald-500/5 to-blue-500/5 rounded-xl border border-emerald-500/20 p-6">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-10 h-10 rounded-lg bg-emerald-500/10 flex items-center justify-center">
            <Shield className="w-5 h-5 text-emerald-400" />
          </div>
          <div>
            <h3 className="text-lg font-semibold text-white">Blockchain Verification</h3>
            <p className="text-sm text-zinc-400">All evidence is cryptographically hashed and stored on-chain</p>
          </div>
        </div>
        <div className="grid grid-cols-3 gap-4">
          <div className="p-3 bg-[#0A0A0F] rounded-lg">
            <div className="text-xs text-zinc-500">Last Block</div>
            <div className="text-sm text-white font-mono mt-1">#18,452,391</div>
          </div>
          <div className="p-3 bg-[#0A0A0F] rounded-lg">
            <div className="text-xs text-zinc-500">Network</div>
            <div className="text-sm text-white mt-1">NeutralNet Mainnet</div>
          </div>
          <div className="p-3 bg-[#0A0A0F] rounded-lg">
            <div className="text-xs text-zinc-500">Consensus</div>
            <div className="text-sm text-white mt-1">Proof of Authority</div>
          </div>
        </div>
      </div>
    </div>
  );
}

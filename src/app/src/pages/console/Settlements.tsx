import { useState } from 'react';
import { 
  Receipt, 
  Search, 
  Filter,
  Download,
  TrendingUp,
  Wallet,
  Clock
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { StatusBadge } from '@/components/ui/StatusBadge';

import { cn } from '@/lib/utils';

interface SettlementBatch {
  id: string;
  type: 'host_payout' | 'token_transfer' | 'fee_collection' | 'staking_reward';
  status: 'pending' | 'processing' | 'completed' | 'failed';
  createdAt: string;
  completedAt?: string;
  totalAmount: number;
  transactionCount: number;
  gasUsed: number;
  txHash?: string;
  participants: string[];
}

interface LedgerEntry {
  id: string;
  timestamp: string;
  from: string;
  to: string;
  amount: number;
  type: 'credit' | 'debit';
  batchId: string;
  status: 'confirmed' | 'pending';
}

const mockBatches: SettlementBatch[] = [
  { id: 'batch-4521', type: 'host_payout', status: 'completed', createdAt: '2024-03-15 00:00:00', completedAt: '2024-03-15 00:05:23', totalAmount: 125000, transactionCount: 1247, gasUsed: 0.045, txHash: '0x7a3f...9e2d', participants: ['host-us-001', 'host-eu-002'] },
  { id: 'batch-4520', type: 'fee_collection', status: 'completed', createdAt: '2024-03-14 00:00:00', completedAt: '2024-03-14 00:03:12', totalAmount: 45000, transactionCount: 8923, gasUsed: 0.032, txHash: '0x8b4c...1f3a', participants: ['all-hosts'] },
  { id: 'batch-4519', type: 'staking_reward', status: 'processing', createdAt: '2024-03-13 00:00:00', totalAmount: 89000, transactionCount: 456, gasUsed: 0.028, participants: ['stakers'] },
  { id: 'batch-4518', type: 'token_transfer', status: 'completed', createdAt: '2024-03-12 14:30:00', completedAt: '2024-03-12 14:32:45', totalAmount: 500000, transactionCount: 1, gasUsed: 0.015, txHash: '0x9d5e...2g4b', participants: ['treasury'] },
  { id: 'batch-4517', type: 'host_payout', status: 'pending', createdAt: '2024-03-15 12:00:00', totalAmount: 78000, transactionCount: 892, gasUsed: 0, participants: ['host-ap-003'] },
];

const mockLedger: LedgerEntry[] = [
  { id: 'led-001', timestamp: '2024-03-15 00:05:23', from: 'network-treasury', to: 'host-us-001', amount: 5000, type: 'credit', batchId: 'batch-4521', status: 'confirmed' },
  { id: 'led-002', timestamp: '2024-03-15 00:05:24', from: 'network-treasury', to: 'host-eu-002', amount: 4500, type: 'credit', batchId: 'batch-4521', status: 'confirmed' },
  { id: 'led-003', timestamp: '2024-03-14 00:03:12', from: 'all-hosts', to: 'fee-pool', amount: 45000, type: 'debit', batchId: 'batch-4520', status: 'confirmed' },
];

const batchTypes = {
  host_payout: { label: 'Host Payout', color: 'bg-blue-500/10 text-blue-400' },
  token_transfer: { label: 'Token Transfer', color: 'bg-emerald-500/10 text-emerald-400' },
  fee_collection: { label: 'Fee Collection', color: 'bg-amber-500/10 text-amber-400' },
  staking_reward: { label: 'Staking Reward', color: 'bg-purple-500/10 text-purple-400' },
};

export function Settlements() {
  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState<'batches' | 'ledger'>('batches');

  const filteredBatches = mockBatches.filter(batch =>
    batch.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
    batch.txHash?.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const totalVolume = mockBatches.filter(b => b.status === 'completed').reduce((sum, b) => sum + b.totalAmount, 0);
  const pendingAmount = mockBatches.filter(b => b.status === 'pending' || b.status === 'processing').reduce((sum, b) => sum + b.totalAmount, 0);

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Settlements & Ledger</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Track settlement batches and on-chain ledger entries
          </p>
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Download className="w-4 h-4" />
          Export
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">24h Volume</span>
            <TrendingUp className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{totalVolume.toLocaleString()} NC</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Pending</span>
            <Clock className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-bold text-amber-400 mt-2">{pendingAmount.toLocaleString()} NC</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Batches (24h)</span>
            <Receipt className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">{mockBatches.length}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Avg Gas</span>
            <Wallet className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">0.032 NC</div>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-2 border-b border-white/5">
        <button
          onClick={() => setActiveTab('batches')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'batches'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Settlement Batches
        </button>
        <button
          onClick={() => setActiveTab('ledger')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'ledger'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Ledger Entries
        </button>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder={activeTab === 'batches' ? "Search batches..." : "Search ledger..."}
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Filter className="w-4 h-4" />
          Filter
        </Button>
      </div>

      {activeTab === 'batches' ? (
        <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                  <th className="px-4 py-3 font-medium">Batch ID</th>
                  <th className="px-4 py-3 font-medium">Type</th>
                  <th className="px-4 py-3 font-medium">Status</th>
                  <th className="px-4 py-3 font-medium">Amount</th>
                  <th className="px-4 py-3 font-medium">Transactions</th>
                  <th className="px-4 py-3 font-medium">Gas</th>
                  <th className="px-4 py-3 font-medium">Tx Hash</th>
                  <th className="px-4 py-3 font-medium">Created</th>
                </tr>
              </thead>
              <tbody>
                {filteredBatches.map((batch) => (
                  <tr key={batch.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                    <td className="px-4 py-3">
                      <span className="text-sm text-white font-mono">{batch.id}</span>
                    </td>
                    <td className="px-4 py-3">
                      <Badge variant="outline" className={cn('text-xs', batchTypes[batch.type].color)}>
                        {batchTypes[batch.type].label}
                      </Badge>
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge 
                        status={
                          batch.status === 'completed' ? 'ok' :
                          batch.status === 'processing' ? 'warn' :
                          batch.status === 'pending' ? 'neutral' : 'error'
                        }
                        size="sm"
                      />
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-white">{batch.totalAmount.toLocaleString()} NC</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{batch.transactionCount.toLocaleString()}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{batch.gasUsed > 0 ? `${batch.gasUsed} NC` : '-'}</span>
                    </td>
                    <td className="px-4 py-3">
                      {batch.txHash ? (
                        <span className="text-sm text-blue-400 font-mono">{batch.txHash}</span>
                      ) : (
                        <span className="text-sm text-zinc-600">-</span>
                      )}
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{batch.createdAt}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      ) : (
        <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                  <th className="px-4 py-3 font-medium">Entry ID</th>
                  <th className="px-4 py-3 font-medium">Timestamp</th>
                  <th className="px-4 py-3 font-medium">From</th>
                  <th className="px-4 py-3 font-medium">To</th>
                  <th className="px-4 py-3 font-medium">Amount</th>
                  <th className="px-4 py-3 font-medium">Type</th>
                  <th className="px-4 py-3 font-medium">Status</th>
                </tr>
              </thead>
              <tbody>
                {mockLedger.map((entry) => (
                  <tr key={entry.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                    <td className="px-4 py-3">
                      <span className="text-sm text-white font-mono">{entry.id}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{entry.timestamp}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400 font-mono">{entry.from}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400 font-mono">{entry.to}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className={cn(
                        'text-sm font-medium',
                        entry.type === 'credit' ? 'text-emerald-400' : 'text-red-400'
                      )}>
                        {entry.type === 'credit' ? '+' : '-'}{entry.amount.toLocaleString()} NC
                      </span>
                    </td>
                    <td className="px-4 py-3">
                      <Badge variant="outline" className={cn(
                        'text-xs',
                        entry.type === 'credit' ? 'border-emerald-500/30 text-emerald-400' : 'border-red-500/30 text-red-400'
                      )}>
                        {entry.type}
                      </Badge>
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge status={entry.status === 'confirmed' ? 'ok' : 'warn'} size="sm" />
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

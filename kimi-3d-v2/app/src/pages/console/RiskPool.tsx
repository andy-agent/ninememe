import { useState } from 'react';
import { 
  Droplets, 
  Plus, 
  Search, 
  TrendingUp,
  Wallet,
  ArrowRightLeft
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { StatusBadge } from '@/components/ui/StatusBadge';

import { cn } from '@/lib/utils';

interface RiskPool {
  id: string;
  name: string;
  type: 'slashing' | 'insurance' | 'liquidity' | 'governance';
  totalStaked: number;
  available: number;
  locked: number;
  apy: number;
  participants: number;
  status: 'active' | 'paused' | 'matured';
  maturityDate?: string;
  minStake: number;
}

interface Claim {
  id: string;
  poolId: string;
  claimant: string;
  amount: number;
  reason: string;
  status: 'pending' | 'approved' | 'rejected' | 'paid';
  submittedAt: string;
  resolvedAt?: string;
}

const mockPools: RiskPool[] = [
  { id: 'pool-001', name: 'Host Slashing Pool', type: 'slashing', totalStaked: 2500000, available: 1800000, locked: 700000, apy: 8.5, participants: 1247, status: 'active', minStake: 1000 },
  { id: 'pool-002', name: 'Network Insurance', type: 'insurance', totalStaked: 5000000, available: 4200000, locked: 800000, apy: 6.2, participants: 892, status: 'active', minStake: 5000 },
  { id: 'pool-003', name: 'Exit Liquidity', type: 'liquidity', totalStaked: 1200000, available: 800000, locked: 400000, apy: 12.5, participants: 456, status: 'active', minStake: 500 },
  { id: 'pool-004', name: 'Governance Reserve', type: 'governance', totalStaked: 8000000, available: 8000000, locked: 0, apy: 4.0, participants: 2341, status: 'active', minStake: 100 },
  { id: 'pool-005', name: 'Q1 2024 Insurance', type: 'insurance', totalStaked: 3000000, available: 500000, locked: 2500000, apy: 0, participants: 567, status: 'matured', maturityDate: '2024-03-31', minStake: 1000 },
];

const mockClaims: Claim[] = [
  { id: 'clm-001', poolId: 'pool-001', claimant: 'host-us-1247', amount: 50000, reason: 'Downtime penalty', status: 'approved', submittedAt: '2024-03-10', resolvedAt: '2024-03-12' },
  { id: 'clm-002', poolId: 'pool-002', claimant: 'user-4521', amount: 10000, reason: 'Service interruption', status: 'pending', submittedAt: '2024-03-14' },
  { id: 'clm-003', poolId: 'pool-001', claimant: 'host-eu-0892', amount: 25000, reason: 'Latency violation', status: 'rejected', submittedAt: '2024-03-08', resolvedAt: '2024-03-10' },
  { id: 'clm-004', poolId: 'pool-002', claimant: 'user-7890', amount: 5000, reason: 'Data loss', status: 'paid', submittedAt: '2024-03-05', resolvedAt: '2024-03-07' },
];

const poolTypes = {
  slashing: { label: 'Slashing', color: 'bg-red-500/10 text-red-400' },
  insurance: { label: 'Insurance', color: 'bg-blue-500/10 text-blue-400' },
  liquidity: { label: 'Liquidity', color: 'bg-emerald-500/10 text-emerald-400' },
  governance: { label: 'Governance', color: 'bg-purple-500/10 text-purple-400' },
};

export function RiskPool() {
  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState<'pools' | 'claims'>('pools');

  const filteredPools = mockPools.filter(pool =>
    pool.name.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const totalStaked = mockPools.reduce((sum, p) => sum + p.totalStaked, 0);
  const totalLocked = mockPools.reduce((sum, p) => sum + p.locked, 0);
  const avgApy = mockPools.filter(p => p.apy > 0).reduce((sum, p) => sum + p.apy, 0) / mockPools.filter(p => p.apy > 0).length;

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Risk Pool</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Staking pools for network security and insurance
          </p>
        </div>
        <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
          <Plus className="w-4 h-4" />
          Stake Tokens
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Staked</span>
            <Wallet className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{totalStaked.toLocaleString()} NC</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Locked</span>
            <Lock className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-bold text-amber-400 mt-2">{totalLocked.toLocaleString()} NC</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Average APY</span>
            <TrendingUp className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{avgApy.toFixed(1)}%</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Active Pools</span>
            <Droplets className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">{mockPools.filter(p => p.status === 'active').length}</div>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-2 border-b border-white/5">
        <button
          onClick={() => setActiveTab('pools')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'pools'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Pools
        </button>
        <button
          onClick={() => setActiveTab('claims')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'claims'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Claims
          <Badge variant="destructive" className="ml-2 text-xs">
            {mockClaims.filter(c => c.status === 'pending').length}
          </Badge>
        </button>
      </div>

      {activeTab === 'pools' ? (
        <>
          {/* Search */}
          <div className="flex items-center gap-4">
            <div className="relative flex-1 max-w-md">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
              <Input
                placeholder="Search pools..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
              />
            </div>
          </div>

          {/* Pools Grid */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {filteredPools.map((pool) => (
              <div
                key={pool.id}
                className="bg-[#111118] rounded-xl border border-white/5 p-5 hover:border-white/10 transition-colors"
              >
                <div className="flex items-start justify-between">
                  <div className="flex items-start gap-3">
                    <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center', poolTypes[pool.type].color)}>
                      <Droplets className="w-5 h-5" />
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className="text-sm font-semibold text-white">{pool.name}</h3>
                        <StatusBadge 
                          status={pool.status === 'active' ? 'ok' : pool.status === 'paused' ? 'warn' : 'neutral'}
                          size="sm"
                        />
                      </div>
                      <Badge variant="outline" className={cn('mt-1 text-xs', poolTypes[pool.type].color)}>
                        {poolTypes[pool.type].label}
                      </Badge>
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="text-lg font-bold text-white">{pool.apy}%</div>
                    <div className="text-xs text-zinc-500">APY</div>
                  </div>
                </div>

                <div className="grid grid-cols-3 gap-4 mt-4 pt-4 border-t border-white/5">
                  <div>
                    <div className="text-xs text-zinc-500">Total Staked</div>
                    <div className="text-sm text-white font-medium">{pool.totalStaked.toLocaleString()} NC</div>
                  </div>
                  <div>
                    <div className="text-xs text-zinc-500">Available</div>
                    <div className="text-sm text-emerald-400 font-medium">{pool.available.toLocaleString()} NC</div>
                  </div>
                  <div>
                    <div className="text-xs text-zinc-500">Locked</div>
                    <div className="text-sm text-amber-400 font-medium">{pool.locked.toLocaleString()} NC</div>
                  </div>
                </div>

                <div className="flex items-center justify-between mt-4 pt-4 border-t border-white/5">
                  <div className="flex items-center gap-4 text-xs text-zinc-500">
                    <span>{pool.participants.toLocaleString()} participants</span>
                    <span>Min: {pool.minStake} NC</span>
                  </div>
                  <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                    <ArrowRightLeft className="w-4 h-4 mr-1" />
                    Stake
                  </Button>
                </div>
              </div>
            ))}
          </div>
        </>
      ) : (
        <>
          {/* Claims Table */}
          <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                    <th className="px-4 py-3 font-medium">Claim ID</th>
                    <th className="px-4 py-3 font-medium">Pool</th>
                    <th className="px-4 py-3 font-medium">Claimant</th>
                    <th className="px-4 py-3 font-medium">Amount</th>
                    <th className="px-4 py-3 font-medium">Reason</th>
                    <th className="px-4 py-3 font-medium">Status</th>
                    <th className="px-4 py-3 font-medium">Submitted</th>
                  </tr>
                </thead>
                <tbody>
                  {mockClaims.map((claim) => (
                    <tr key={claim.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                      <td className="px-4 py-3">
                        <span className="text-sm text-white font-mono">{claim.id}</span>
                      </td>
                      <td className="px-4 py-3">
                        <span className="text-sm text-zinc-400">
                          {mockPools.find(p => p.id === claim.poolId)?.name}
                        </span>
                      </td>
                      <td className="px-4 py-3">
                        <span className="text-sm text-zinc-400 font-mono">{claim.claimant}</span>
                      </td>
                      <td className="px-4 py-3">
                        <span className="text-sm text-white">{claim.amount.toLocaleString()} NC</span>
                      </td>
                      <td className="px-4 py-3">
                        <span className="text-sm text-zinc-400">{claim.reason}</span>
                      </td>
                      <td className="px-4 py-3">
                        <StatusBadge 
                          status={
                            claim.status === 'approved' ? 'ok' :
                            claim.status === 'pending' ? 'warn' :
                            claim.status === 'paid' ? 'ok' : 'error'
                          }
                          size="sm"
                        />
                      </td>
                      <td className="px-4 py-3">
                        <span className="text-sm text-zinc-400">{claim.submittedAt}</span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}
    </div>
  );
}

// Helper component
function Lock({ className }: { className?: string }) {
  return (
    <svg className={className} width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
      <path d="M7 11V7a5 5 0 0 1 10 0v4" />
    </svg>
  );
}

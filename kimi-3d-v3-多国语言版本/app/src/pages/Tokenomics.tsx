import { useState } from 'react';
import { Coins, TrendingUp, Flame, Lock, Handshake } from 'lucide-react';
import { cn } from '@/lib/utils';

const tokenAllocation = [
  { label: 'Node Mining', value: 40, color: 'bg-blue-500' },
  { label: 'Ecosystem Fund', value: 20, color: 'bg-purple-500' },
  { label: 'Team', value: 15, color: 'bg-emerald-500' },
  { label: 'Investors', value: 15, color: 'bg-amber-500' },
  { label: 'Liquidity', value: 10, color: 'bg-pink-500' },
];

const tokenFlow = [
  { from: 'User', to: 'Network', amount: '100%', token: 'NC', desc: 'Payment for services' },
  { from: 'Network', to: 'Host', amount: '80%', token: 'NC', desc: 'Host earnings' },
  { from: 'Network', to: 'Risk Pool', amount: '5%', token: 'NC', desc: 'Insurance fund' },
  { from: 'Network', to: 'Treasury', amount: '15%', token: 'NC', desc: 'Protocol fees' },
  { from: 'Treasury', to: 'Burn', amount: '30%', token: 'NEUT', desc: 'Buyback & burn' },
];

export function Tokenomics() {
  const [activeTab, setActiveTab] = useState<'neut' | 'nc'>('neut');

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <section className="relative py-24 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-purple-500/5 to-transparent" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-purple-500/10 border border-purple-500/20 mb-8">
            <Coins className="w-4 h-4 text-purple-400" />
            <span className="text-sm text-purple-400 font-medium">Tokenomics</span>
          </div>
          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
            Dual Token Economy
          </h1>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            NEUT for governance and staking, NC for settlement and payments. 
            A sustainable economic model powering the NeutralNet protocol.
          </p>
        </div>
      </section>

      {/* Token Cards */}
      <section className="py-12">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {/* NEUT Card */}
            <div 
              onClick={() => setActiveTab('neut')}
              className={cn(
                'relative p-8 rounded-2xl border-2 cursor-pointer transition-all',
                activeTab === 'neut' 
                  ? 'bg-gradient-to-br from-purple-500/20 to-indigo-500/20 border-purple-500/50' 
                  : 'bg-[#111118] border-white/5 hover:border-white/20'
              )}
            >
              <div className="flex items-center gap-4 mb-6">
                <div className="w-14 h-14 rounded-xl bg-purple-500/20 flex items-center justify-center">
                  <Lock className="w-7 h-7 text-purple-400" />
                </div>
                <div>
                  <h3 className="text-2xl font-bold text-white">NEUT</h3>
                  <p className="text-zinc-400">Governance & Staking</p>
                </div>
              </div>
              <ul className="space-y-3">
                {[
                  'Node staking for Host eligibility',
                  'Governance voting rights',
                  'QoS priority & fee discounts',
                  'Value capture from protocol growth',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <span className="w-1.5 h-1.5 rounded-full bg-purple-400" />
                    {item}
                  </li>
                ))}
              </ul>
              <div className="mt-6 pt-6 border-t border-white/10">
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <div className="text-sm text-zinc-500">Price</div>
                    <div className="text-xl font-mono text-white">$0.45</div>
                  </div>
                  <div>
                    <div className="text-sm text-zinc-500">Staked</div>
                    <div className="text-xl font-mono text-white">65%</div>
                  </div>
                </div>
              </div>
            </div>

            {/* NC Card */}
            <div 
              onClick={() => setActiveTab('nc')}
              className={cn(
                'relative p-8 rounded-2xl border-2 cursor-pointer transition-all',
                activeTab === 'nc' 
                  ? 'bg-gradient-to-br from-blue-500/20 to-cyan-500/20 border-blue-500/50' 
                  : 'bg-[#111118] border-white/5 hover:border-white/20'
              )}
            >
              <div className="flex items-center gap-4 mb-6">
                <div className="w-14 h-14 rounded-xl bg-blue-500/20 flex items-center justify-center">
                  <Coins className="w-7 h-7 text-blue-400" />
                </div>
                <div>
                  <h3 className="text-2xl font-bold text-white">NC</h3>
                  <p className="text-zinc-400">Neutral Credits</p>
                </div>
              </div>
              <ul className="space-y-3">
                {[
                  'USD-pegged settlement token',
                  'Non-transferable credits',
                  'Off-chain high-frequency accounting',
                  'Periodic netting & settlement',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <span className="w-1.5 h-1.5 rounded-full bg-blue-400" />
                    {item}
                  </li>
                ))}
              </ul>
              <div className="mt-6 pt-6 border-t border-white/10">
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <div className="text-sm text-zinc-500">Peg</div>
                    <div className="text-xl font-mono text-white">$1.00</div>
                  </div>
                  <div>
                    <div className="text-sm text-zinc-500">Circulating</div>
                    <div className="text-xl font-mono text-white">12.5M</div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Token Flow */}
      <section id="handshake" className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-amber-500/10 border border-amber-500/20 mb-6">
              <Handshake className="w-4 h-4 text-amber-400" />
              <span className="text-sm text-amber-400 font-medium">Economic Handshake</span>
            </div>
            <h2 className="text-3xl font-bold text-white mb-4">Token Flow</h2>
            <p className="text-zinc-400 max-w-2xl mx-auto">
              Complete economic cycle from user payment to Host earnings
            </p>
          </div>

          <div className="space-y-4">
            {tokenFlow.map((flow, index) => (
              <div key={index} className="flex items-center gap-4 p-4 rounded-xl bg-[#1A1A24] border border-white/5">
                <div className="w-24 text-center">
                  <div className="text-sm text-zinc-400">{flow.from}</div>
                </div>
                <div className="text-zinc-600">→</div>
                <div className="w-24 text-center">
                  <div className="text-sm text-zinc-400">{flow.to}</div>
                </div>
                <div className="flex-1 flex items-center justify-between">
                  <div>
                    <span className={cn(
                      'text-sm font-medium px-2 py-1 rounded',
                      flow.token === 'NEUT' ? 'bg-purple-500/20 text-purple-400' : 'bg-blue-500/20 text-blue-400'
                    )}>
                      {flow.amount} {flow.token}
                    </span>
                  </div>
                  <div className="text-sm text-zinc-500">{flow.desc}</div>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Allocation */}
      <section className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <h2 className="text-3xl font-bold text-white mb-6">NEUT Allocation</h2>
              <p className="text-zinc-400 mb-8">
                Total supply: 100M NEUT tokens, distributed across stakeholders 
                with long-term vesting schedules.
              </p>

              <div className="space-y-4">
                {tokenAllocation.map((item) => (
                  <div key={item.label} className="flex items-center gap-4">
                    <div className={cn('w-4 h-4 rounded-full', item.color)} />
                    <span className="text-zinc-300 flex-1">{item.label}</span>
                    <span className="text-white font-mono">{item.value}%</span>
                  </div>
                ))}
              </div>
            </div>

            <div className="flex items-center justify-center">
              <div className="relative w-64 h-64">
                <svg viewBox="0 0 100 100" className="transform -rotate-90">
                  {tokenAllocation.reduce((acc, item, index) => {
                    const prevOffset = index === 0 ? 0 : acc.offset;
                    const newOffset = prevOffset + item.value;
                    
                    const circle = (
                      <circle
                        key={item.label}
                        cx="50"
                        cy="50"
                        r="40"
                        fill="none"
                        strokeWidth="20"
                        strokeDasharray={`${item.value * 2.51} ${251 - item.value * 2.51}`}
                        strokeDashoffset={-prevOffset * 2.51}
                        className={item.color.replace('bg-', 'stroke-')}
                      />
                    );
                    
                    return { elements: [...acc.elements, circle], offset: newOffset };
                  }, { elements: [] as React.ReactNode[], offset: 0 }).elements}
                </svg>
                <div className="absolute inset-0 flex items-center justify-center">
                  <div className="text-center">
                    <div className="text-3xl font-bold text-white">100M</div>
                    <div className="text-sm text-zinc-400">Total Supply</div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Deflation */}
      <section className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div className="order-2 lg:order-1">
              <div className="aspect-video rounded-2xl bg-gradient-to-br from-orange-500/10 to-red-500/10 border border-white/5 p-8 flex items-center justify-center">
                <div className="text-center">
                  <Flame className="w-16 h-16 text-orange-400 mx-auto mb-4" />
                  <div className="text-4xl font-bold text-white mb-2">45,000</div>
                  <div className="text-zinc-400">NEUT Burned (24h)</div>
                </div>
              </div>
            </div>
            <div className="order-1 lg:order-2">
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-orange-500/10 border border-orange-500/20 mb-6">
                <Flame className="w-4 h-4 text-orange-400" />
                <span className="text-sm text-orange-400 font-medium">Deflation Mechanism</span>
              </div>
              <h2 className="text-3xl font-bold text-white mb-6">
                Sustainable Token Economics
              </h2>
              <p className="text-zinc-400 mb-6 leading-relaxed">
                30% of protocol fees are used to buy back and burn NEUT tokens, 
                creating deflationary pressure as network usage grows.
              </p>
              <ul className="space-y-3">
                {[
                  '30% of fees → Buyback & Burn',
                  'Dynamic supply based on network activity',
                  'Staking incentives for long-term holders',
                  'Anti-death-spiral treasury policy',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <TrendingUp className="w-5 h-5 text-orange-400" />
                    {item}
                  </li>
                ))}
              </ul>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}

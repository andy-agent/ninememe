import { useState } from 'react';
import { Shield, Lock, FileCheck, Droplets } from 'lucide-react';
import { cn } from '@/lib/utils';
import { Slider } from '@/components/ui/slider';

const defenseLayers = [
  { 
    name: 'Port Blocking', 
    desc: 'Hard block dangerous ports (SMTP, SSH)',
    icon: '🔒',
    status: 'active'
  },
  { 
    name: 'CleanDNS', 
    desc: 'DNS filtering for malicious domains',
    icon: '🌐',
    status: 'active'
  },
  { 
    name: 'Snort Detection', 
    desc: 'Real-time traffic analysis',
    icon: '📊',
    status: 'active'
  },
  { 
    name: 'Passive Sniff', 
    desc: 'Behavioral pattern detection',
    icon: '👃',
    status: 'active'
  },
  { 
    name: 'Rate Limiting', 
    desc: 'Dynamic throttling per connection',
    icon: '⏱️',
    status: 'active'
  },
];

const circuitBreakers = [
  { level: 1, name: 'Throttle', trigger: 'Rate > 5Mbps', action: 'Limit to 128Kbps + Notify' },
  { level: 2, name: 'Reset', trigger: 'Confirmed malicious', action: 'TCP RST + Freeze stake' },
  { level: 3, name: 'Isolate', trigger: 'Severe crime', action: 'Full isolation + Blacklist' },
];

export function Security() {
  const [deductible, setDeductible] = useState(500);
  const [payoutCap, setPayoutCap] = useState(50000);
  const [lossAmount, setLossAmount] = useState(10000);

  // Calculate payout
  const calculatePayout = () => {
    if (lossAmount <= deductible) return 0;
    const excess = lossAmount - deductible;
    return Math.min(excess, payoutCap);
  };

  const payout = calculatePayout();

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <section className="relative py-24 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-red-500/5 to-transparent" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-red-500/10 border border-red-500/20 mb-8">
            <Shield className="w-4 h-4 text-red-400" />
            <span className="text-sm text-red-400 font-medium">Security</span>
          </div>
          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
            Iron Dome 2.0
          </h1>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            Multi-layer defense system protecting the network from abuse, 
            with automated threat detection and risk pool insurance.
          </p>
        </div>
      </section>

      {/* Defense Layers */}
      <section className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">Five-Dimensional Defense</h2>
            <p className="text-zinc-400">Multiple layers of protection working together</p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
            {defenseLayers.map((layer) => (
              <div 
                key={layer.name}
                className="p-6 rounded-2xl bg-[#111118] border border-white/5 text-center hover:border-red-500/30 transition-colors"
              >
                <div className="text-4xl mb-4">{layer.icon}</div>
                <h3 className="text-lg font-semibold text-white mb-2">{layer.name}</h3>
                <p className="text-sm text-zinc-400">{layer.desc}</p>
                <div className="mt-4 inline-flex items-center gap-1 px-2 py-1 rounded-full bg-emerald-500/10 text-emerald-400 text-xs">
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse" />
                  Active
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Circuit Breakers */}
      <section className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">Three-Level Circuit Breaker</h2>
            <p className="text-zinc-400">Escalating response to threats</p>
          </div>

          <div className="space-y-4">
            {circuitBreakers.map((cb) => (
              <div 
                key={cb.level}
                className={cn(
                  'flex items-center gap-6 p-6 rounded-xl border',
                  cb.level === 1 && 'bg-amber-500/5 border-amber-500/20',
                  cb.level === 2 && 'bg-orange-500/5 border-orange-500/20',
                  cb.level === 3 && 'bg-red-500/5 border-red-500/20',
                )}
              >
                <div className={cn(
                  'w-12 h-12 rounded-full flex items-center justify-center font-bold text-lg',
                  cb.level === 1 && 'bg-amber-500/20 text-amber-400',
                  cb.level === 2 && 'bg-orange-500/20 text-orange-400',
                  cb.level === 3 && 'bg-red-500/20 text-red-400',
                )}>
                  L{cb.level}
                </div>
                <div className="flex-1">
                  <div className="flex items-center gap-4 mb-2">
                    <span className="text-white font-semibold">{cb.name}</span>
                    <span className="text-zinc-500">|</span>
                    <span className="text-zinc-400 text-sm">{cb.trigger}</span>
                  </div>
                  <div className="text-zinc-300">{cb.action}</div>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Evidence Chain */}
      <section className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-blue-500/10 border border-blue-500/20 mb-6">
                <FileCheck className="w-4 h-4 text-blue-400" />
                <span className="text-sm text-blue-400 font-medium">Verifiable Execution</span>
              </div>
              <h2 className="text-3xl font-bold text-white mb-6">
                Auditable Evidence Chain
              </h2>
              <p className="text-zinc-400 mb-6 leading-relaxed">
                Every action is logged, signed, and verifiable. Our evidence chain 
                provides cryptographic proof of network events for dispute resolution.
              </p>
              <ul className="space-y-3">
                {[
                  'Rule set hash commitment',
                  'Configuration signatures',
                  'Random probe verification',
                  'Tamper-proof audit logs',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <Lock className="w-5 h-5 text-blue-400" />
                    {item}
                  </li>
                ))}
              </ul>
            </div>
            <div className="bg-[#111118] rounded-2xl border border-white/5 p-6">
              <div className="space-y-4">
                {[
                  { hash: '0x7f8a9b...2c3d4e', type: 'Config Hash', time: '2 min ago' },
                  { hash: '0x9a8b7c...6d5e4f', type: 'Signature', time: '5 min ago' },
                  { hash: '0x1a2b3c...4d5e6f', type: 'Probe Result', time: '8 min ago' },
                  { hash: '0x7f8a9b...2c3d4e', type: 'Event Log', time: '12 min ago' },
                ].map((item, i) => (
                  <div key={i} className="flex items-center gap-4 p-3 rounded-lg bg-white/5">
                    <div className="w-8 h-8 rounded-full bg-blue-500/20 flex items-center justify-center">
                      <Lock className="w-4 h-4 text-blue-400" />
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="text-sm text-white font-mono truncate">{item.hash}</div>
                      <div className="text-xs text-zinc-500">{item.type}</div>
                    </div>
                    <div className="text-xs text-zinc-500">{item.time}</div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Risk Pool */}
      <section id="riskpool" className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-cyan-500/10 border border-cyan-500/20 mb-6">
              <Droplets className="w-4 h-4 text-cyan-400" />
              <span className="text-sm text-cyan-400 font-medium">Risk Pool</span>
            </div>
            <h2 className="text-3xl font-bold text-white mb-4">Insurance Coverage</h2>
            <p className="text-zinc-400 max-w-2xl mx-auto">
              Decentralized insurance pool protecting Hosts against irreversible losses
            </p>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12">
            {/* Calculator */}
            <div className="space-y-8">
              <div>
                <div className="flex items-center justify-between mb-3">
                  <label className="text-sm text-zinc-400">Deductible</label>
                  <span className="text-white font-mono">${deductible}</span>
                </div>
                <Slider
                  value={[deductible]}
                  onValueChange={(v) => setDeductible(v[0])}
                  min={0}
                  max={5000}
                  step={100}
                />
              </div>

              <div>
                <div className="flex items-center justify-between mb-3">
                  <label className="text-sm text-zinc-400">Payout Cap</label>
                  <span className="text-white font-mono">${payoutCap.toLocaleString()}</span>
                </div>
                <Slider
                  value={[payoutCap]}
                  onValueChange={(v) => setPayoutCap(v[0])}
                  min={10000}
                  max={100000}
                  step={5000}
                />
              </div>

              <div>
                <div className="flex items-center justify-between mb-3">
                  <label className="text-sm text-zinc-400">Loss Amount (Simulation)</label>
                  <span className="text-white font-mono">${lossAmount.toLocaleString()}</span>
                </div>
                <Slider
                  value={[lossAmount]}
                  onValueChange={(v) => setLossAmount(v[0])}
                  min={0}
                  max={100000}
                  step={1000}
                />
              </div>
            </div>

            {/* Result */}
            <div className="flex items-center justify-center">
              <div className="w-full max-w-md p-8 rounded-2xl bg-gradient-to-br from-cyan-500/10 to-blue-500/10 border border-cyan-500/20">
                <div className="text-center mb-8">
                  <div className="text-sm text-zinc-400 mb-2">Estimated Payout</div>
                  <div className="text-5xl font-bold text-white font-mono">
                    ${payout.toLocaleString()}
                  </div>
                </div>

                <div className="space-y-3 text-sm">
                  <div className="flex justify-between">
                    <span className="text-zinc-400">Loss Amount</span>
                    <span className="text-white font-mono">${lossAmount.toLocaleString()}</span>
                  </div>
                  <div className="flex justify-between">
                    <span className="text-zinc-400">Deductible</span>
                    <span className="text-white font-mono">-${deductible}</span>
                  </div>
                  <div className="flex justify-between">
                    <span className="text-zinc-400">Payout Cap</span>
                    <span className="text-white font-mono">${payoutCap.toLocaleString()}</span>
                  </div>
                  <div className="pt-3 border-t border-white/10 flex justify-between">
                    <span className="text-zinc-400">Final Payout</span>
                    <span className="text-cyan-400 font-mono font-semibold">${payout.toLocaleString()}</span>
                  </div>
                </div>
              </div>
            </div>
          </div>

          {/* Pool Stats */}
          <div className="mt-16 grid grid-cols-2 md:grid-cols-4 gap-6">
            {[
              { label: 'Pool Balance', value: '$2.4M' },
              { label: 'Capacity', value: '$5M' },
              { label: 'Utilization', value: '48%' },
              { label: 'Claims (30d)', value: '12' },
            ].map((stat) => (
              <div key={stat.label} className="p-6 rounded-xl bg-[#111118] border border-white/5 text-center">
                <div className="text-2xl font-bold text-white font-mono mb-1">{stat.value}</div>
                <div className="text-sm text-zinc-400">{stat.label}</div>
              </div>
            ))}
          </div>
        </div>
      </section>
    </div>
  );
}

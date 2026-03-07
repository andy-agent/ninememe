import { useState } from 'react';
import { Server, Shield, CheckCircle, Calculator, ArrowRight } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Slider } from '@/components/ui/slider';
import { cn } from '@/lib/utils';

const requirements = [
  { label: 'Upload Speed', value: '≥ 10 Mbps', icon: '↑' },
  { label: 'Download Speed', value: '≥ 50 Mbps', icon: '↓' },
  { label: 'Uptime', value: '≥ 95%', icon: '◐' },
  { label: 'Static IP', value: 'Preferred', icon: '◎' },
];

const earningsBreakdown = [
  { source: 'Bandwidth', percentage: 40, color: 'bg-blue-500' },
  { source: 'Account Hosting', percentage: 35, color: 'bg-purple-500' },
  { source: 'Appeal Service', percentage: 25, color: 'bg-emerald-500' },
];

export function Host() {
  const [bandwidth, setBandwidth] = useState(50);
  const [uptime, setUptime] = useState(95);

  // Simple earnings calculation
  const estimatedEarnings = Math.round(
    (bandwidth * 0.5 + uptime * 2) * 30
  );

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <section className="relative py-24 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-emerald-500/5 to-transparent" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-emerald-500/10 border border-emerald-500/20 mb-6">
                <Server className="w-4 h-4 text-emerald-400" />
                <span className="text-sm text-emerald-400 font-medium">Become a Host</span>
              </div>
              <h1 className="text-4xl sm:text-5xl font-bold text-white mb-6">
                Earn NEUT by Sharing Resources
              </h1>
              <p className="text-lg text-zinc-400 mb-8 leading-relaxed">
                Turn your idle bandwidth and local AI accounts into passive income. 
                Host nodes power the NeutralNet infrastructure and earn rewards.
              </p>
              <div className="flex flex-wrap gap-4">
                <Button size="lg" className="bg-emerald-600 hover:bg-emerald-700">
                  Apply Now
                  <ArrowRight className="ml-2 w-4 h-4" />
                </Button>
                <Button size="lg" variant="outline" className="border-white/20">
                  View Requirements
                </Button>
              </div>
            </div>
            <div className="relative">
              <div className="aspect-video rounded-2xl bg-gradient-to-br from-emerald-500/10 to-blue-500/10 border border-white/5 p-8">
                <div className="grid grid-cols-2 gap-4 h-full">
                  <div className="bg-white/5 rounded-xl p-4 flex flex-col justify-center">
                    <div className="text-3xl font-bold text-white mb-1">$500+</div>
                    <div className="text-sm text-zinc-400">Monthly Earnings</div>
                  </div>
                  <div className="bg-white/5 rounded-xl p-4 flex flex-col justify-center">
                    <div className="text-3xl font-bold text-white mb-1">1,247</div>
                    <div className="text-sm text-zinc-400">Active Hosts</div>
                  </div>
                  <div className="bg-white/5 rounded-xl p-4 flex flex-col justify-center">
                    <div className="text-3xl font-bold text-white mb-1">99.7%</div>
                    <div className="text-sm text-zinc-400">Avg Uptime</div>
                  </div>
                  <div className="bg-white/5 rounded-xl p-4 flex flex-col justify-center">
                    <div className="text-3xl font-bold text-white mb-1">45</div>
                    <div className="text-sm text-zinc-400">Countries</div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* How It Works */}
      <section className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">How It Works</h2>
            <p className="text-zinc-400">Three simple steps to start earning</p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            {[
              { step: 1, title: 'Install', desc: 'Download and install the NeutralNet Host software on your device' },
              { step: 2, title: 'Configure', desc: 'Set up your node parameters and connect your accounts' },
              { step: 3, title: 'Earn', desc: 'Start earning NEUT tokens as your node processes requests' },
            ].map((item) => (
              <div key={item.step} className="relative p-8 rounded-2xl bg-[#111118] border border-white/5 text-center">
                <div className="w-12 h-12 rounded-full bg-emerald-500/20 flex items-center justify-center mx-auto mb-4">
                  <span className="text-emerald-400 font-bold">{item.step}</span>
                </div>
                <h3 className="text-xl font-semibold text-white mb-2">{item.title}</h3>
                <p className="text-zinc-400">{item.desc}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Earnings Calculator */}
      <section className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12">
            <div>
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-blue-500/10 border border-blue-500/20 mb-6">
                <Calculator className="w-4 h-4 text-blue-400" />
                <span className="text-sm text-blue-400 font-medium">Earnings Calculator</span>
              </div>
              <h2 className="text-3xl font-bold text-white mb-6">
                Estimate Your Earnings
              </h2>
              <p className="text-zinc-400 mb-8">
                Adjust the sliders to see your potential monthly earnings based on 
                your bandwidth and uptime commitment.
              </p>

              <div className="space-y-8">
                <div>
                  <div className="flex items-center justify-between mb-3">
                    <label className="text-sm text-zinc-400">Upload Bandwidth</label>
                    <span className="text-white font-mono">{bandwidth} Mbps</span>
                  </div>
                  <Slider
                    value={[bandwidth]}
                    onValueChange={(v) => setBandwidth(v[0])}
                    min={10}
                    max={100}
                    step={5}
                    className="w-full"
                  />
                </div>

                <div>
                  <div className="flex items-center justify-between mb-3">
                    <label className="text-sm text-zinc-400">Uptime Commitment</label>
                    <span className="text-white font-mono">{uptime}%</span>
                  </div>
                  <Slider
                    value={[uptime]}
                    onValueChange={(v) => setUptime(v[0])}
                    min={80}
                    max={99}
                    step={1}
                    className="w-full"
                  />
                </div>
              </div>
            </div>

            <div className="flex items-center justify-center">
              <div className="w-full max-w-md p-8 rounded-2xl bg-gradient-to-br from-emerald-500/10 to-blue-500/10 border border-emerald-500/20">
                <div className="text-center mb-8">
                  <div className="text-sm text-zinc-400 mb-2">Estimated Monthly Earnings</div>
                  <div className="text-5xl font-bold text-white font-mono">
                    ${estimatedEarnings}
                  </div>
                  <div className="text-sm text-emerald-400 mt-2">+ NEUT rewards</div>
                </div>

                <div className="space-y-3">
                  {earningsBreakdown.map((item) => (
                    <div key={item.source} className="flex items-center gap-3">
                      <div className={cn('w-3 h-3 rounded-full', item.color)} />
                      <span className="text-sm text-zinc-400 flex-1">{item.source}</span>
                      <span className="text-sm text-white">{item.percentage}%</span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Requirements */}
      <section className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">Host Requirements</h2>
            <p className="text-zinc-400">Minimum specs to run a NeutralNet node</p>
          </div>

          <div className="grid grid-cols-2 md:grid-cols-4 gap-6">
            {requirements.map((req) => (
              <div key={req.label} className="p-6 rounded-2xl bg-[#111118] border border-white/5 text-center">
                <div className="text-3xl mb-3">{req.icon}</div>
                <div className="text-sm text-zinc-400 mb-1">{req.label}</div>
                <div className="text-lg font-semibold text-white">{req.value}</div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Protection */}
      <section className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-red-500/10 border border-red-500/20 mb-6">
                <Shield className="w-4 h-4 text-red-400" />
                <span className="text-sm text-red-400 font-medium">Risk Protection</span>
              </div>
              <h2 className="text-3xl font-bold text-white mb-6">
                Protected by Iron Dome 2.0
              </h2>
              <p className="text-zinc-400 mb-6 leading-relaxed">
                Your node is protected by our multi-layer defense system. We filter malicious 
                traffic, manage IP reputation, and provide insurance coverage through the risk pool.
              </p>
              <ul className="space-y-3">
                {[
                  'Automatic threat detection & blocking',
                  'IP reputation management',
                  'Legal liability protection',
                  'Risk pool insurance coverage',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <CheckCircle className="w-5 h-5 text-emerald-400" />
                    {item}
                  </li>
                ))}
              </ul>
            </div>
            <div className="relative">
              <div className="aspect-square rounded-2xl bg-gradient-to-br from-red-500/10 to-orange-500/10 border border-white/5 p-8 flex items-center justify-center">
                <div className="relative">
                  <div className="w-32 h-32 rounded-full border-4 border-red-500/30 flex items-center justify-center">
                    <div className="w-24 h-24 rounded-full border-4 border-amber-500/30 flex items-center justify-center">
                      <div className="w-16 h-16 rounded-full bg-emerald-500/20 flex items-center justify-center">
                        <Shield className="w-8 h-8 text-emerald-400" />
                      </div>
                    </div>
                  </div>
                  <div className="absolute -top-2 -right-2 w-4 h-4 rounded-full bg-red-500 animate-pulse" />
                  <div className="absolute -bottom-2 -left-2 w-4 h-4 rounded-full bg-amber-500 animate-pulse" />
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="py-24">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h2 className="text-3xl font-bold text-white mb-4">
            Ready to Become a Host?
          </h2>
          <p className="text-zinc-400 mb-8">
            Join 1,247+ hosts earning NEUT by powering the cross-sovereign AI infrastructure.
          </p>
          <Button size="lg" className="bg-emerald-600 hover:bg-emerald-700 px-8">
            Apply to Become a Host
            <ArrowRight className="ml-2 w-4 h-4" />
          </Button>
        </div>
      </section>
    </div>
  );
}

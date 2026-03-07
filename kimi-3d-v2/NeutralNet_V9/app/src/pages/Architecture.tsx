import { useState, useEffect } from 'react';
import { Layers, ArrowRight, Server, Home, UserCircle } from 'lucide-react';
import { cn } from '@/lib/utils';

const layers = [
  {
    id: 'L0',
    name: 'Relay Layer',
    icon: Server,
    color: 'from-blue-500/20 to-cyan-500/20',
    borderColor: 'border-blue-500/30',
    features: [
      'High-bandwidth datacenter nodes',
      'DPI-resistant transport',
      'Connection multiplexing',
      'Rate limiting & DDoS protection',
    ],
    specs: {
      nodes: '156',
      avgLatency: '45ms',
      throughput: '10Gbps',
    },
  },
  {
    id: 'L1',
    name: 'Exit Layer',
    icon: Home,
    color: 'from-emerald-500/20 to-teal-500/20',
    borderColor: 'border-emerald-500/30',
    features: [
      'Residential IP egress pool',
      'Shared exit nodes',
      'IP reputation management',
      'Cooling pool mechanism',
    ],
    specs: {
      nodes: '2,341',
      avgLatency: '120ms',
      coverage: '45 countries',
    },
  },
  {
    id: 'L2',
    name: 'SHA Layer',
    icon: UserCircle,
    color: 'from-purple-500/20 to-violet-500/20',
    borderColor: 'border-purple-500/30',
    features: [
      'Dedicated residential exit',
      'Human Host agent',
      'Account management & appeals',
      'SLA-backed service',
    ],
    specs: {
      nodes: '487',
      avgLatency: '280ms',
      slaUptime: '99.5%',
    },
  },
];

const dataFlow = [
  { step: 1, title: 'Discovery', desc: 'Query available endpoints', icon: '🔍' },
  { step: 2, title: 'Handshake', desc: 'Budget signature & stake', icon: '🤝' },
  { step: 3, title: 'Routing', desc: 'Select optimal path', icon: '📍' },
  { step: 4, title: 'Execution', desc: 'Process request via SHA', icon: '⚡' },
  { step: 5, title: 'Settlement', desc: 'NC transfer & receipt', icon: '✓' },
];

export function Architecture() {
  const [activeLayer, setActiveLayer] = useState('L1');

  useEffect(() => {
    // Scroll to top on mount
    window.scrollTo(0, 0);
  }, []);

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <section className="relative py-24 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-blue-500/5 to-transparent" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-blue-500/10 border border-blue-500/20 mb-8">
            <Layers className="w-4 h-4 text-blue-400" />
            <span className="text-sm text-blue-400 font-medium">Architecture</span>
          </div>
          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
            Relay-Exit Layered Architecture
          </h1>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            Three-layer routing system designed for scalability, security, and sovereignty.
            From high-speed relays to dedicated Host agents.
          </p>
        </div>
      </section>

      {/* Layer Visualization */}
      <section id="layers" className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            {/* Layer Stack */}
            <div className="space-y-4">
              {layers.map((layer) => {
                const Icon = layer.icon;
                const isActive = activeLayer === layer.id;
                return (
                  <div
                    key={layer.id}
                    onClick={() => setActiveLayer(layer.id)}
                    className={cn(
                      'relative p-6 rounded-2xl border-2 cursor-pointer transition-all',
                      'bg-gradient-to-br',
                      layer.color,
                      isActive ? layer.borderColor : 'border-transparent',
                      isActive ? 'scale-105' : 'hover:scale-[1.02]',
                      'hover:border-white/10'
                    )}
                  >
                    <div className="flex items-center gap-4">
                      <div className="w-12 h-12 rounded-xl bg-white/10 flex items-center justify-center">
                        <Icon className="w-6 h-6 text-white" />
                      </div>
                      <div>
                        <div className="flex items-center gap-2">
                          <span className="text-sm font-mono text-white/60">{layer.id}</span>
                          <h3 className="text-xl font-semibold text-white">{layer.name}</h3>
                        </div>
                        <p className="text-sm text-zinc-400 mt-1">
                          {layer.features[0]}
                        </p>
                      </div>
                      <ArrowRight className={cn(
                        'w-5 h-5 ml-auto transition-transform',
                        isActive ? 'text-white translate-x-1' : 'text-zinc-600'
                      )} />
                    </div>
                  </div>
                );
              })}
            </div>

            {/* Layer Details */}
            <div className="bg-[#111118] rounded-2xl border border-white/5 p-8">
              {layers.map((layer) => {
                if (layer.id !== activeLayer) return null;
                const Icon = layer.icon;
                return (
                  <div key={layer.id} className="animate-in fade-in slide-in-from-right-4 duration-300">
                    <div className="flex items-center gap-3 mb-6">
                      <div className="w-10 h-10 rounded-lg bg-white/10 flex items-center justify-center">
                        <Icon className="w-5 h-5 text-white" />
                      </div>
                      <div>
                        <span className="text-sm font-mono text-zinc-500">{layer.id}</span>
                        <h3 className="text-2xl font-bold text-white">{layer.name}</h3>
                      </div>
                    </div>

                    <div className="space-y-6">
                      <div>
                        <h4 className="text-sm font-medium text-zinc-400 mb-3">Features</h4>
                        <ul className="space-y-2">
                          {layer.features.map((feature, i) => (
                            <li key={i} className="flex items-center gap-2 text-zinc-300">
                              <span className="w-1.5 h-1.5 rounded-full bg-blue-400" />
                              {feature}
                            </li>
                          ))}
                        </ul>
                      </div>

                      <div>
                        <h4 className="text-sm font-medium text-zinc-400 mb-3">Specs</h4>
                        <div className="grid grid-cols-3 gap-4">
                          {Object.entries(layer.specs).map(([key, value]) => (
                            <div key={key} className="p-3 rounded-lg bg-white/5">
                              <div className="text-xs text-zinc-500 mb-1">{key}</div>
                              <div className="text-lg font-mono text-white">{value}</div>
                            </div>
                          ))}
                        </div>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      </section>

      {/* Data Flow */}
      <section id="flow" className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">Request Lifecycle</h2>
            <p className="text-zinc-400">From discovery to settlement — the complete flow</p>
          </div>

          <div className="flex flex-wrap justify-center gap-4">
            {dataFlow.map((step, index) => (
              <div key={step.step} className="flex items-center">
                <div className="w-40 p-4 rounded-xl bg-[#1A1A24] border border-white/5 text-center">
                  <div className="text-2xl mb-2">{step.icon}</div>
                  <div className="text-sm font-mono text-zinc-500 mb-1">
                    Step {step.step}
                  </div>
                  <div className="text-white font-medium mb-1">{step.title}</div>
                  <div className="text-xs text-zinc-400">{step.desc}</div>
                </div>
                {index < dataFlow.length - 1 && (
                  <ArrowRight className="w-6 h-6 text-zinc-600 mx-2" />
                )}
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* SHA Section */}
      <section id="sha" className="py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-purple-500/10 border border-purple-500/20 mb-6">
                <UserCircle className="w-4 h-4 text-purple-400" />
                <span className="text-sm text-purple-400 font-medium">Sovereign Host Agent</span>
              </div>
              <h2 className="text-3xl sm:text-4xl font-bold text-white mb-6">
                Human-Hosted AI Execution
              </h2>
              <p className="text-zinc-400 mb-6 leading-relaxed">
                SHA (Sovereign Host Agent) is the core innovation of NeutralNet. Human Hosts 
                provide the physical-world identity that AI Agents lack — local phone numbers, 
                bank accounts, and residential IP addresses.
              </p>
              <ul className="space-y-3">
                {[
                  'Local AI account management',
                  'Payment processing & top-ups',
                  'Appeal & recovery services',
                  'SLA-backed availability guarantee',
                ].map((item, i) => (
                  <li key={i} className="flex items-center gap-3 text-zinc-300">
                    <span className="w-6 h-6 rounded-full bg-purple-500/20 flex items-center justify-center">
                      <span className="text-purple-400 text-xs">✓</span>
                    </span>
                    {item}
                  </li>
                ))}
              </ul>
            </div>
            <div className="relative">
              <div className="aspect-square rounded-2xl bg-gradient-to-br from-purple-500/10 to-blue-500/10 border border-white/5 p-8 flex items-center justify-center">
                <div className="text-center">
                  <div className="w-24 h-24 rounded-full bg-purple-500/20 flex items-center justify-center mx-auto mb-6">
                    <UserCircle className="w-12 h-12 text-purple-400" />
                  </div>
                  <div className="text-white font-semibold text-lg mb-2">Host Node</div>
                  <div className="text-zinc-400 text-sm">Residential IP + Local Account</div>
                  <div className="mt-6 flex justify-center gap-4">
                    <div className="px-3 py-1 rounded-full bg-blue-500/10 text-blue-400 text-xs">GPT-4</div>
                    <div className="px-3 py-1 rounded-full bg-emerald-500/10 text-emerald-400 text-xs">Claude</div>
                    <div className="px-3 py-1 rounded-full bg-amber-500/10 text-amber-400 text-xs">Kimi</div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Routing Section */}
      <section id="routing" className="py-24 bg-[#111118]/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="text-center mb-16">
            <h2 className="text-3xl font-bold text-white mb-4">Explicit Tier Routing</h2>
            <p className="text-zinc-400 max-w-2xl mx-auto">
              SDK explicitly declares routing requirements — no SNI sniffing, no guesswork.
              Fully auditable and ECH-compatible.
            </p>
          </div>

          <div className="bg-[#1A1A24] rounded-2xl border border-white/5 p-8 overflow-x-auto">
            <pre className="text-sm font-mono">
              <code className="text-zinc-300">
                <span className="text-purple-400">const</span>{' '}
                <span className="text-blue-400">session</span>{' '}
                <span className="text-zinc-500">=</span>{' '}
                <span className="text-purple-400">await</span>{' '}
                <span className="text-yellow-400">neutralnet</span>
                <span className="text-zinc-500">.</span>
                <span className="text-blue-400">createSession</span>
                <span className="text-zinc-500">({'{'}</span>{'\n'}
                {'  '}<span className="text-emerald-400">tier</span>
                <span className="text-zinc-500">:</span>{' '}
                <span className="text-orange-400">'L2'</span>
                <span className="text-zinc-500">,</span>{' '}
                <span className="text-zinc-500">// L0 | L1 | L2</span>{'\n'}
                {'  '}<span className="text-emerald-400">region</span>
                <span className="text-zinc-500">:</span>{' '}
                <span className="text-orange-400">'US'</span>
                <span className="text-zinc-500">,</span>{'\n'}
                {'  '}<span className="text-emerald-400">budget</span>
                <span className="text-zinc-500">:</span>{' '}
                <span className="text-orange-400">1000</span>
                <span className="text-zinc-500">,</span>{' '}
                <span className="text-zinc-500">// NC</span>{'\n'}
                {'  '}<span className="text-emerald-400">needsSHA</span>
                <span className="text-zinc-500">:</span>{' '}
                <span className="text-purple-400">true</span>
                <span className="text-zinc-500">,</span>{'\n'}
                <span className="text-zinc-500">{'}'});</span>
              </code>
            </pre>
          </div>
        </div>
      </section>
    </div>
  );
}

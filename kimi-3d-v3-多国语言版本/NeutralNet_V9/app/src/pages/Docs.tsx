import { useState } from 'react';
import { Book, Code, Terminal, FileText, ArrowRight, Copy, Check } from 'lucide-react';
import { cn } from '@/lib/utils';
import { Button } from '@/components/ui/button';

const docSections = [
  { id: 'quickstart', name: 'Quick Start', icon: Terminal },
  { id: 'installation', name: 'Installation', icon: Code },
  { id: 'authentication', name: 'Authentication', icon: Lock },
  { id: 'sessions', name: 'Sessions', icon: Activity },
  { id: 'routing', name: 'Routing', icon: Route },
  { id: 'errors', name: 'Error Handling', icon: AlertCircle },
];

import { Lock, Activity, Route, AlertCircle } from 'lucide-react';

const codeExamples = {
  javascript: `import { NeutralNet } from '@neutralnet/sdk';

const client = new NeutralNet({
  apiKey: 'your-api-key',
  environment: 'production'
});

// Create a session
const session = await client.sessions.create({
  tier: 'L2',
  region: 'US',
  budget: 1000, // NC
  needsSHA: true
});

// Make a request
const response = await session.call({
  model: 'gpt-4',
  messages: [{ role: 'user', content: 'Hello' }]
});

console.log(response.choices[0].message.content);`,

  python: `from neutralnet import Client

client = Client(api_key='your-api-key')

# Create a session
session = client.sessions.create(
    tier='L2',
    region='US',
    budget=1000,  # NC
    needs_sha=True
)

# Make a request
response = session.call(
    model='gpt-4',
    messages=[{'role': 'user', 'content': 'Hello'}]
)

print(response.choices[0].message.content)`,

  curl: `curl -X POST https://api.neutralnet.io/v1/sessions \\
  -H "Authorization: Bearer your-api-key" \\
  -H "Content-Type: application/json" \\
  -d '{
    "tier": "L2",
    "region": "US",
    "budget": 1000,
    "needsSHA": true
  }'

# Use session ID for subsequent calls
curl -X POST https://api.neutralnet.io/v1/sessions/{id}/call \\
  -H "Authorization: Bearer your-api-key" \\
  -d '{
    "model": "gpt-4",
    "messages": [{"role": "user", "content": "Hello"}]
  }'`,
};

export function Docs() {
  const [activeLanguage, setActiveLanguage] = useState<'javascript' | 'python' | 'curl'>('javascript');
  const [copied, setCopied] = useState(false);

  const copyCode = () => {
    navigator.clipboard.writeText(codeExamples[activeLanguage]);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <section className="relative py-24 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-blue-500/5 to-transparent" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-blue-500/10 border border-blue-500/20 mb-8">
            <Book className="w-4 h-4 text-blue-400" />
            <span className="text-sm text-blue-400 font-medium">Documentation</span>
          </div>
          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
            NeutralNet Docs
          </h1>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            Everything you need to integrate NeutralNet into your applications.
            SDKs, API references, and examples.
          </p>
        </div>
      </section>

      {/* Main Content */}
      <section className="py-12">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-4 gap-8">
            {/* Sidebar */}
            <div className="hidden lg:block">
              <div className="sticky top-24 space-y-1">
                <div className="text-sm font-semibold text-zinc-500 uppercase tracking-wider mb-4">
                  Getting Started
                </div>
                {docSections.map((section) => {
                  const Icon = section.icon;
                  return (
                    <button
                      key={section.id}
                      className="w-full flex items-center gap-3 px-4 py-2.5 rounded-lg text-sm font-medium text-zinc-400 hover:text-white hover:bg-white/5 transition-colors text-left"
                    >
                      <Icon className="w-4 h-4" />
                      {section.name}
                    </button>
                  );
                })}

                <div className="text-sm font-semibold text-zinc-500 uppercase tracking-wider mt-8 mb-4">
                  API Reference
                </div>
                {['Sessions', 'Endpoints', 'Settlements', 'Webhooks'].map((item) => (
                  <button
                    key={item}
                    className="w-full flex items-center gap-3 px-4 py-2.5 rounded-lg text-sm font-medium text-zinc-400 hover:text-white hover:bg-white/5 transition-colors text-left"
                  >
                    <FileText className="w-4 h-4" />
                    {item}
                  </button>
                ))}
              </div>
            </div>

            {/* Content */}
            <div className="lg:col-span-3">
              {/* Quick Start */}
              <div className="space-y-8">
                <div>
                  <h2 className="text-3xl font-bold text-white mb-4">Quick Start</h2>
                  <p className="text-zinc-400 leading-relaxed">
                    Get up and running with NeutralNet in minutes. This guide will walk you 
                    through creating your first session and making your first API call.
                  </p>
                </div>

                {/* Installation */}
                <div className="space-y-4">
                  <h3 className="text-xl font-semibold text-white">Installation</h3>
                  <p className="text-zinc-400">
                    Install the NeutralNet SDK using your preferred package manager:
                  </p>
                  
                  <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
                    <div className="flex items-center gap-2 px-4 py-2 border-b border-white/5">
                      <Terminal className="w-4 h-4 text-zinc-500" />
                      <span className="text-sm text-zinc-400">Terminal</span>
                    </div>
                    <div className="p-4">
                      <code className="text-sm font-mono text-zinc-300">
                        <span className="text-purple-400">npm</span>{' '}
                        <span className="text-blue-400">install</span>{' '}
                        <span className="text-orange-400">@neutralnet/sdk</span>
                      </code>
                    </div>
                  </div>
                </div>

                {/* Code Example */}
                <div className="space-y-4">
                  <h3 className="text-xl font-semibold text-white">Making Your First Call</h3>
                  <p className="text-zinc-400">
                    Create a session and make your first API call:
                  </p>

                  <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
                    {/* Language Tabs */}
                    <div className="flex items-center justify-between px-4 py-2 border-b border-white/5">
                      <div className="flex items-center gap-1">
                        {(['javascript', 'python', 'curl'] as const).map((lang) => (
                          <button
                            key={lang}
                            onClick={() => setActiveLanguage(lang)}
                            className={cn(
                              'px-3 py-1.5 rounded-lg text-sm font-medium transition-colors capitalize',
                              activeLanguage === lang
                                ? 'bg-white/10 text-white'
                                : 'text-zinc-400 hover:text-white'
                            )}
                          >
                            {lang}
                          </button>
                        ))}
                      </div>
                      <button
                        onClick={copyCode}
                        className="flex items-center gap-2 px-3 py-1.5 rounded-lg text-sm text-zinc-400 hover:text-white hover:bg-white/5 transition-colors"
                      >
                        {copied ? (
                          <>
                            <Check className="w-4 h-4" />
                            Copied
                          </>
                        ) : (
                          <>
                            <Copy className="w-4 h-4" />
                            Copy
                          </>
                        )}
                      </button>
                    </div>

                    {/* Code */}
                    <div className="p-4 overflow-x-auto">
                      <pre className="text-sm font-mono text-zinc-300">
                        <code>{codeExamples[activeLanguage]}</code>
                      </pre>
                    </div>
                  </div>
                </div>

                {/* Next Steps */}
                <div className="p-6 rounded-xl bg-gradient-to-br from-blue-500/10 to-purple-500/10 border border-blue-500/20">
                  <h3 className="text-lg font-semibold text-white mb-3">Next Steps</h3>
                  <ul className="space-y-2">
                    {[
                      'Learn about session lifecycle and management',
                      'Explore routing options and tier selection',
                      'Set up webhooks for real-time updates',
                      'Integrate error handling and retry logic',
                    ].map((step, i) => (
                      <li key={i} className="flex items-center gap-3 text-zinc-300">
                        <ArrowRight className="w-4 h-4 text-blue-400" />
                        {step}
                      </li>
                    ))}
                  </ul>
                </div>

                {/* API Endpoints */}
                <div className="space-y-4">
                  <h3 className="text-xl font-semibold text-white">API Endpoints</h3>
                  
                  <div className="space-y-3">
                    {[
                      { method: 'POST', path: '/v1/sessions', desc: 'Create a new session' },
                      { method: 'GET', path: '/v1/sessions/{id}', desc: 'Get session details' },
                      { method: 'POST', path: '/v1/sessions/{id}/handshake', desc: 'Complete handshake' },
                      { method: 'POST', path: '/v1/sessions/{id}/call', desc: 'Make an API call' },
                      { method: 'POST', path: '/v1/sessions/{id}/close', desc: 'Close session' },
                    ].map((endpoint) => (
                      <div 
                        key={endpoint.path}
                        className="flex items-center gap-4 p-4 rounded-lg bg-[#111118] border border-white/5 hover:border-white/10 transition-colors"
                      >
                        <span className={cn(
                          'px-2 py-1 rounded text-xs font-mono font-medium',
                          endpoint.method === 'GET' && 'bg-blue-500/20 text-blue-400',
                          endpoint.method === 'POST' && 'bg-emerald-500/20 text-emerald-400',
                        )}>
                          {endpoint.method}
                        </span>
                        <code className="text-sm font-mono text-zinc-300">{endpoint.path}</code>
                        <span className="text-sm text-zinc-500 ml-auto">{endpoint.desc}</span>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Support */}
                <div className="text-center p-8 rounded-xl bg-[#111118] border border-white/5">
                  <Code className="w-12 h-12 text-zinc-500 mx-auto mb-4" />
                  <h3 className="text-lg font-semibold text-white mb-2">Need Help?</h3>
                  <p className="text-zinc-400 mb-4">
                    Join our developer community or reach out to support
                  </p>
                  <div className="flex items-center justify-center gap-4">
                    <Button variant="outline" className="border-white/20">
                      Join Discord
                    </Button>
                    <Button className="bg-blue-600 hover:bg-blue-700">
                      Contact Support
                    </Button>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}

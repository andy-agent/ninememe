import { useState } from 'react';
import { 
  Search, 
  Book, 
  MessageCircle, 
  Video,
  FileText,
  ArrowRight,
  ExternalLink,
  ChevronRight,
  Mail,
  Clock
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { cn } from '@/lib/utils';

const categories = [
  { 
    id: 'getting-started', 
    name: 'Getting Started', 
    icon: Book,
    description: 'Learn the basics of NeutralNet',
    articles: 12 
  },
  { 
    id: 'api', 
    name: 'API Reference', 
    icon: FileText,
    description: 'Complete API documentation',
    articles: 24 
  },
  { 
    id: 'guides', 
    name: 'Guides & Tutorials', 
    icon: Video,
    description: 'Step-by-step walkthroughs',
    articles: 18 
  },
  { 
    id: 'troubleshooting', 
    name: 'Troubleshooting', 
    icon: MessageCircle,
    description: 'Common issues and solutions',
    articles: 15 
  },
];

const popularArticles = [
  { title: 'Quick Start Guide', category: 'Getting Started', views: '12.5K' },
  { title: 'Authentication with API Keys', category: 'API Reference', views: '8.2K' },
  { title: 'Deploying Your First Endpoint', category: 'Guides', views: '6.8K' },
  { title: 'Understanding Rate Limits', category: 'API Reference', views: '5.4K' },
  { title: 'Setting up Webhooks', category: 'Guides', views: '4.9K' },
];

const faqs = [
  { q: 'How do I get started with NeutralNet?', a: 'Sign up for a free account, create your first project, and follow our quick start guide to deploy your endpoint.' },
  { q: 'What are the rate limits?', a: 'Rate limits depend on your plan. Starter: 1,000 calls/month, Pro: 100,000 calls/month, Enterprise: Unlimited.' },
  { q: 'How do I contact support?', a: 'You can reach us via email at support@neutralnet.io or through the chat widget in your dashboard.' },
  { q: 'Can I upgrade or downgrade my plan?', a: 'Yes, you can change your plan at any time from your billing settings.' },
];

export function Help() {
  const [searchQuery, setSearchQuery] = useState('');
  const [openFaq, setOpenFaq] = useState<number | null>(null);

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <div className="pt-32 pb-16 px-4 sm:px-6 lg:px-8">
        <div className="max-w-4xl mx-auto text-center">
          <h1 className="text-4xl sm:text-5xl font-bold text-white mb-4">
            How can we help?
          </h1>
          <p className="text-xl text-zinc-400 mb-8">
            Search our documentation, guides, and FAQs
          </p>
          
          {/* Search */}
          <div className="relative max-w-2xl mx-auto">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-zinc-500" />
            <Input
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search documentation..."
              className="pl-12 pr-4 py-6 bg-white/5 border-white/10 text-white text-lg placeholder:text-zinc-500"
            />
          </div>
        </div>
      </div>

      {/* Categories */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-24">
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
          {categories.map((category) => {
            const Icon = category.icon;
            return (
              <div
                key={category.id}
                className="group bg-[#111118] rounded-xl border border-white/5 p-6 hover:border-white/10 transition-all cursor-pointer"
              >
                <div className="w-12 h-12 rounded-xl bg-blue-500/10 flex items-center justify-center mb-4 group-hover:bg-blue-500/20 transition-colors">
                  <Icon className="w-6 h-6 text-blue-400" />
                </div>
                <h3 className="text-lg font-semibold text-white mb-2">{category.name}</h3>
                <p className="text-sm text-zinc-400 mb-4">{category.description}</p>
                <div className="flex items-center justify-between">
                  <span className="text-xs text-zinc-500">{category.articles} articles</span>
                  <ArrowRight className="w-4 h-4 text-zinc-500 group-hover:text-white transition-colors" />
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Popular Articles */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12">
            {/* Popular */}
            <div>
              <h2 className="text-2xl font-bold text-white mb-6">Popular Articles</h2>
              <div className="space-y-3">
                {popularArticles.map((article, i) => (
                  <div
                    key={i}
                    className="flex items-center justify-between p-4 bg-[#111118] rounded-xl border border-white/5 hover:border-white/10 transition-colors cursor-pointer"
                  >
                    <div>
                      <h3 className="text-sm font-medium text-white">{article.title}</h3>
                      <span className="text-xs text-zinc-500">{article.category}</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <span className="text-xs text-zinc-600">{article.views} views</span>
                      <ExternalLink className="w-4 h-4 text-zinc-500" />
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* FAQ */}
            <div>
              <h2 className="text-2xl font-bold text-white mb-6">Frequently Asked</h2>
              <div className="space-y-3">
                {faqs.map((faq, i) => (
                  <div
                    key={i}
                    className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden"
                  >
                    <button
                      onClick={() => setOpenFaq(openFaq === i ? null : i)}
                      className="w-full flex items-center justify-between p-4 text-left"
                    >
                      <span className="text-white text-sm font-medium">{faq.q}</span>
                      <ChevronRight className={cn('w-4 h-4 text-zinc-500 transition-transform', openFaq === i && 'rotate-90')} />
                    </button>
                    {openFaq === i && (
                      <div className="px-4 pb-4">
                        <p className="text-sm text-zinc-400">{faq.a}</p>
                      </div>
                    )}
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Contact */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div className="bg-[#111118] rounded-xl border border-white/5 p-6 text-center">
              <div className="w-12 h-12 rounded-xl bg-blue-500/10 flex items-center justify-center mx-auto mb-4">
                <Mail className="w-6 h-6 text-blue-400" />
              </div>
              <h3 className="text-lg font-semibold text-white mb-2">Email Support</h3>
              <p className="text-sm text-zinc-400 mb-4">Get help via email</p>
              <a href="mailto:support@neutralnet.io" className="text-blue-400 hover:text-blue-300 text-sm">
                support@neutralnet.io
              </a>
            </div>
            <div className="bg-[#111118] rounded-xl border border-white/5 p-6 text-center">
              <div className="w-12 h-12 rounded-xl bg-emerald-500/10 flex items-center justify-center mx-auto mb-4">
                <MessageCircle className="w-6 h-6 text-emerald-400" />
              </div>
              <h3 className="text-lg font-semibold text-white mb-2">Live Chat</h3>
              <p className="text-sm text-zinc-400 mb-4">Chat with our team</p>
              <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                Start Chat
              </Button>
            </div>
            <div className="bg-[#111118] rounded-xl border border-white/5 p-6 text-center">
              <div className="w-12 h-12 rounded-xl bg-purple-500/10 flex items-center justify-center mx-auto mb-4">
                <Clock className="w-6 h-6 text-purple-400" />
              </div>
              <h3 className="text-lg font-semibold text-white mb-2">Response Time</h3>
              <p className="text-sm text-zinc-400 mb-4">Typical response</p>
              <span className="text-white text-sm">&lt; 4 hours</span>
            </div>
          </div>
        </div>
      </div>

      {/* CTA */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h2 className="text-3xl font-bold text-white mb-4">
            Still need help?
          </h2>
          <p className="text-zinc-400 mb-8">
            Our support team is available 24/7 to assist you.
          </p>
          <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
            Contact Support
            <ArrowRight className="w-4 h-4" />
          </Button>
        </div>
      </div>
    </div>
  );
}

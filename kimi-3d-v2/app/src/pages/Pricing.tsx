import { useState } from 'react';
import { 
  Check, 
  X, 
  ArrowRight,
  HelpCircle
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Switch } from '@/components/ui/switch';
import { cn } from '@/lib/utils';

const plans = [
  {
    id: 'starter',
    name: 'Starter',
    description: 'Perfect for individuals and small projects',
    monthlyPrice: 0,
    yearlyPrice: 0,
    features: [
      { text: '1,000 API calls/month', included: true },
      { text: '3 endpoints', included: true },
      { text: 'Community support', included: true },
      { text: 'Basic analytics', included: true },
      { text: 'Custom domains', included: false },
      { text: 'Priority support', included: false },
      { text: 'SLA guarantee', included: false },
      { text: 'Dedicated infrastructure', included: false },
    ],
    cta: 'Get started',
    popular: false,
  },
  {
    id: 'pro',
    name: 'Pro',
    description: 'For growing teams and businesses',
    monthlyPrice: 49,
    yearlyPrice: 39,
    features: [
      { text: '100,000 API calls/month', included: true },
      { text: 'Unlimited endpoints', included: true },
      { text: 'Email support', included: true },
      { text: 'Advanced analytics', included: true },
      { text: 'Custom domains', included: true },
      { text: 'Priority support', included: false },
      { text: 'SLA guarantee', included: false },
      { text: 'Dedicated infrastructure', included: false },
    ],
    cta: 'Start free trial',
    popular: true,
  },
  {
    id: 'enterprise',
    name: 'Enterprise',
    description: 'For large-scale deployments',
    monthlyPrice: 199,
    yearlyPrice: 159,
    features: [
      { text: 'Unlimited API calls', included: true },
      { text: 'Unlimited endpoints', included: true },
      { text: '24/7 phone support', included: true },
      { text: 'Custom analytics', included: true },
      { text: 'Custom domains', included: true },
      { text: 'Priority support', included: true },
      { text: '99.99% SLA', included: true },
      { text: 'Dedicated infrastructure', included: true },
    ],
    cta: 'Contact sales',
    popular: false,
  },
];

const faqs = [
  { q: 'What happens if I exceed my API call limit?', a: 'You will receive notifications at 80% and 95% of your limit. Additional calls will be charged at $0.001 per call or you can upgrade your plan.' },
  { q: 'Can I change my plan at any time?', a: 'Yes, you can upgrade or downgrade your plan at any time. Changes take effect immediately.' },
  { q: 'Do you offer refunds?', a: 'We offer a 30-day money-back guarantee for all paid plans. No questions asked.' },
  { q: 'What payment methods do you accept?', a: 'We accept all major credit cards, PayPal, and wire transfers for Enterprise plans.' },
];

export function Pricing() {
  const [isYearly, setIsYearly] = useState(true);
  const [openFaq, setOpenFaq] = useState<number | null>(null);

  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      {/* Hero */}
      <div className="pt-32 pb-16 px-4 sm:px-6 lg:px-8">
        <div className="max-w-4xl mx-auto text-center">
          <h1 className="text-4xl sm:text-5xl font-bold text-white mb-4">
            Simple, transparent pricing
          </h1>
          <p className="text-xl text-zinc-400 mb-8">
            Start free, upgrade when you need more power
          </p>
          
          {/* Toggle */}
          <div className="flex items-center justify-center gap-3">
            <span className={cn('text-sm', !isYearly ? 'text-white' : 'text-zinc-500')}>Monthly</span>
            <Switch
              checked={isYearly}
              onCheckedChange={setIsYearly}
              className="data-[state=checked]:bg-blue-600"
            />
            <span className={cn('text-sm', isYearly ? 'text-white' : 'text-zinc-500')}>
              Yearly
              <span className="ml-1 text-xs text-emerald-400">Save 20%</span>
            </span>
          </div>
        </div>
      </div>

      {/* Plans */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-24">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
          {plans.map((plan) => (
            <div
              key={plan.id}
              className={cn(
                'relative rounded-2xl border p-8',
                plan.popular 
                  ? 'bg-gradient-to-b from-blue-500/10 to-transparent border-blue-500/30' 
                  : 'bg-[#111118] border-white/5'
              )}
            >
              {plan.popular && (
                <div className="absolute -top-4 left-1/2 -translate-x-1/2">
                  <span className="px-4 py-1 bg-blue-600 text-white text-sm font-medium rounded-full">
                    Most Popular
                  </span>
                </div>
              )}
              
              <div className="mb-6">
                <h3 className="text-xl font-bold text-white mb-2">{plan.name}</h3>
                <p className="text-sm text-zinc-400">{plan.description}</p>
              </div>

              <div className="mb-6">
                <div className="flex items-baseline gap-1">
                  <span className="text-4xl font-bold text-white">
                    ${isYearly ? plan.yearlyPrice : plan.monthlyPrice}
                  </span>
                  <span className="text-zinc-500">/month</span>
                </div>
                {isYearly && plan.yearlyPrice > 0 && (
                  <p className="text-sm text-zinc-500 mt-1">
                    Billed annually (${plan.yearlyPrice * 12}/year)
                  </p>
                )}
              </div>

              <Button 
                className={cn(
                  'w-full mb-6',
                  plan.popular 
                    ? 'bg-blue-600 hover:bg-blue-700' 
                    : 'bg-white/10 hover:bg-white/20 text-white'
                )}
              >
                {plan.cta}
              </Button>

              <div className="space-y-3">
                {plan.features.map((feature, i) => (
                  <div key={i} className="flex items-center gap-3">
                    {feature.included ? (
                      <Check className="w-5 h-5 text-emerald-400 flex-shrink-0" />
                    ) : (
                      <X className="w-5 h-5 text-zinc-600 flex-shrink-0" />
                    )}
                    <span className={cn('text-sm', feature.included ? 'text-zinc-300' : 'text-zinc-600')}>
                      {feature.text}
                    </span>
                  </div>
                ))}
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Features Comparison */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold text-white text-center mb-12">
            Compare all features
          </h2>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="border-b border-white/10">
                  <th className="text-left py-4 px-4 text-zinc-400 font-medium">Feature</th>
                  <th className="text-center py-4 px-4 text-white font-medium">Starter</th>
                  <th className="text-center py-4 px-4 text-white font-medium">Pro</th>
                  <th className="text-center py-4 px-4 text-white font-medium">Enterprise</th>
                </tr>
              </thead>
              <tbody>
                {[
                  { feature: 'API Calls', starter: '1,000/mo', pro: '100,000/mo', enterprise: 'Unlimited' },
                  { feature: 'Endpoints', starter: '3', pro: 'Unlimited', enterprise: 'Unlimited' },
                  { feature: 'Team Members', starter: '1', pro: '10', enterprise: 'Unlimited' },
                  { feature: 'Support', starter: 'Community', pro: 'Email', enterprise: '24/7 Phone' },
                  { feature: 'Uptime SLA', starter: '99%', pro: '99.9%', enterprise: '99.99%' },
                  { feature: 'Custom Domains', starter: '-', pro: '5', enterprise: 'Unlimited' },
                  { feature: 'Audit Logs', starter: '7 days', pro: '30 days', enterprise: '1 year' },
                  { feature: 'SSO/SAML', starter: '-', pro: '-', enterprise: 'Yes' },
                ].map((row, i) => (
                  <tr key={i} className="border-b border-white/5">
                    <td className="py-4 px-4 text-zinc-300">{row.feature}</td>
                    <td className="py-4 px-4 text-center text-zinc-400">{row.starter}</td>
                    <td className="py-4 px-4 text-center text-zinc-400">{row.pro}</td>
                    <td className="py-4 px-4 text-center text-zinc-400">{row.enterprise}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>

      {/* FAQ */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold text-white text-center mb-12">
            Frequently asked questions
          </h2>
          <div className="space-y-4">
            {faqs.map((faq, i) => (
              <div
                key={i}
                className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden"
              >
                <button
                  onClick={() => setOpenFaq(openFaq === i ? null : i)}
                  className="w-full flex items-center justify-between p-4 text-left"
                >
                  <span className="text-white font-medium">{faq.q}</span>
                  <HelpCircle className={cn('w-5 h-5 text-zinc-500 transition-transform', openFaq === i && 'rotate-180')} />
                </button>
                {openFaq === i && (
                  <div className="px-4 pb-4">
                    <p className="text-zinc-400">{faq.a}</p>
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* CTA */}
      <div className="border-t border-white/5 py-24">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h2 className="text-3xl font-bold text-white mb-4">
            Need a custom plan?
          </h2>
          <p className="text-zinc-400 mb-8">
            Contact us for custom pricing tailored to your specific needs.
          </p>
          <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
            Contact Sales
            <ArrowRight className="w-4 h-4" />
          </Button>
        </div>
      </div>
    </div>
  );
}

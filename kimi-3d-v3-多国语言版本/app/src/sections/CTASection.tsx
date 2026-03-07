import { useTranslation } from 'react-i18next';
import { Link } from 'react-router-dom';
import { Server, Code, Building2, ArrowRight } from 'lucide-react';
import { Button } from '@/components/ui/button';

export function CTASection() {
  const { t } = useTranslation('landing');

  const ctas = [
    {
      key: 'host',
      icon: Server,
      href: '/host',
      color: 'from-emerald-500/20 to-teal-500/20',
      iconBg: 'bg-emerald-500/10',
      iconColor: 'text-emerald-400',
    },
    {
      key: 'dev',
      icon: Code,
      href: '/docs',
      color: 'from-blue-500/20 to-cyan-500/20',
      iconBg: 'bg-blue-500/10',
      iconColor: 'text-blue-400',
    },
    {
      key: 'enterprise',
      icon: Building2,
      href: '/contact',
      color: 'from-purple-500/20 to-violet-500/20',
      iconBg: 'bg-purple-500/10',
      iconColor: 'text-purple-400',
    },
  ];

  return (
    <section className="relative py-24 bg-[#0A0A0F]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Section Header */}
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-white mb-4">
            Get Started with NeutralNet
          </h2>
          <p className="text-lg text-zinc-400 max-w-2xl mx-auto">
            Choose your path and join the cross-sovereign AI infrastructure network
          </p>
        </div>

        {/* CTA Cards */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {ctas.map((cta) => {
            const Icon = cta.icon;
            return (
              <div
                key={cta.key}
                className={`group relative p-8 rounded-2xl bg-gradient-to-br ${cta.color} border border-white/5 hover:border-white/20 transition-all hover:-translate-y-1`}
              >
                {/* Icon */}
                <div className={`w-14 h-14 rounded-xl ${cta.iconBg} flex items-center justify-center mb-6`}>
                  <Icon className={`w-7 h-7 ${cta.iconColor}`} />
                </div>

                {/* Content */}
                <h3 className="text-xl font-semibold text-white mb-2">
                  {t(`cta.${cta.key}.title`)}
                </h3>
                <p className="text-zinc-400 mb-6">
                  {t(`cta.${cta.key}.desc`)}
                </p>

                {/* Button */}
                <Link to={cta.href}>
                  <Button
                    variant="outline"
                    className="w-full border-white/20 text-white hover:bg-white/10 group-hover:border-white/40"
                  >
                    {t(`cta.${cta.key}.button`)}
                    <ArrowRight className="ml-2 w-4 h-4 group-hover:translate-x-1 transition-transform" />
                  </Button>
                </Link>
              </div>
            );
          })}
        </div>

        {/* Bottom CTA */}
        <div className="mt-16 text-center">
          <p className="text-zinc-400 mb-4">
            Ready to explore the full architecture?
          </p>
          <Link to="/architecture">
            <Button
              size="lg"
              className="bg-white text-black hover:bg-zinc-200 px-8"
            >
              Explore the Architecture
              <ArrowRight className="ml-2 w-5 h-5" />
            </Button>
          </Link>
        </div>
      </div>
    </section>
  );
}

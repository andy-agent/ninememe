import { useTranslation } from 'react-i18next';
import { Globe, CreditCard, Wifi, ShieldAlert } from 'lucide-react';

const barrierIcons = {
  registration: Globe,
  payment: CreditCard,
  network: Wifi,
  risk: ShieldAlert,
};

export function ProblemSection() {
  const { t } = useTranslation('landing');

  const barriers = [
    { key: 'registration', icon: barrierIcons.registration },
    { key: 'payment', icon: barrierIcons.payment },
    { key: 'network', icon: barrierIcons.network },
    { key: 'risk', icon: barrierIcons.risk },
  ];

  return (
    <section className="relative py-24 bg-[#0A0A0F]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Section Header */}
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-white mb-4">
            {t('problem.title')}
          </h2>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            {t('problem.subtitle')}
          </p>
        </div>

        {/* Barriers Grid */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
          {barriers.map((barrier) => {
            const Icon = barrier.icon;
            return (
              <div
                key={barrier.key}
                className="group relative p-6 rounded-2xl bg-[#111118] border border-white/5 hover:border-white/10 transition-all hover:-translate-y-1"
              >
                {/* Icon */}
                <div className="w-12 h-12 rounded-xl bg-red-500/10 flex items-center justify-center mb-4 group-hover:bg-red-500/20 transition-colors">
                  <Icon className="w-6 h-6 text-red-400" />
                </div>

                {/* Content */}
                <h3 className="text-lg font-semibold text-white mb-2">
                  {t(`problem.barriers.${barrier.key}.title`)}
                </h3>
                <p className="text-sm text-zinc-400 leading-relaxed">
                  {t(`problem.barriers.${barrier.key}.desc`)}
                </p>

                {/* Decorative line */}
                <div className="absolute bottom-0 left-6 right-6 h-px bg-gradient-to-r from-transparent via-red-500/30 to-transparent opacity-0 group-hover:opacity-100 transition-opacity" />
              </div>
            );
          })}
        </div>

        {/* Impact Stats */}
        <div className="mt-16 p-8 rounded-2xl bg-gradient-to-r from-red-500/5 to-orange-500/5 border border-red-500/10">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8 text-center">
            <div>
              <div className="text-4xl font-bold text-white font-mono mb-2">
                2.3M+
              </div>
              <div className="text-sm text-zinc-400">AI Agents Affected</div>
            </div>
            <div>
              <div className="text-4xl font-bold text-white font-mono mb-2">
                47
              </div>
              <div className="text-sm text-zinc-400">Services Blocked</div>
            </div>
            <div>
              <div className="text-4xl font-bold text-white font-mono mb-2">
                78%
              </div>
              <div className="text-sm text-zinc-400">Fragmentation Index</div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}

import { useTranslation } from 'react-i18next';
import { Link } from 'react-router-dom';
import { 
  Globe, 
  UserCircle, 
  Layers, 
  Shield, 
  Handshake, 
  Coins, 
  Droplets, 
  Network 
} from 'lucide-react';

const chapterIcons = {
  ch1: Globe,
  ch2: UserCircle,
  ch3: Layers,
  ch4: Shield,
  ch5: Handshake,
  ch6: Coins,
  ch7: Droplets,
  ch8: Network,
};

const chapterColors = {
  ch1: 'from-blue-500/20 to-cyan-500/20',
  ch2: 'from-purple-500/20 to-pink-500/20',
  ch3: 'from-emerald-500/20 to-teal-500/20',
  ch4: 'from-red-500/20 to-orange-500/20',
  ch5: 'from-amber-500/20 to-yellow-500/20',
  ch6: 'from-indigo-500/20 to-violet-500/20',
  ch7: 'from-cyan-500/20 to-blue-500/20',
  ch8: 'from-green-500/20 to-emerald-500/20',
};

export function SolutionSection() {
  const { t } = useTranslation('landing');

  const chapters = [
    { key: 'ch1', href: '/architecture' },
    { key: 'ch2', href: '/architecture#sha' },
    { key: 'ch3', href: '/architecture#routing' },
    { key: 'ch4', href: '/security' },
    { key: 'ch5', href: '/tokenomics#handshake' },
    { key: 'ch6', href: '/tokenomics' },
    { key: 'ch7', href: '/security#riskpool' },
    { key: 'ch8', href: '/dashboard/agents' },
  ];

  return (
    <section className="relative py-24 bg-[#0A0A0F]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Section Header */}
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-white mb-4">
            {t('solution.title')}
          </h2>
          <p className="text-lg text-zinc-400 max-w-3xl mx-auto">
            8 core innovations powering the NeutralNet protocol
          </p>
        </div>

        {/* Chapters Grid */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {chapters.map((chapter, index) => {
            const Icon = chapterIcons[chapter.key as keyof typeof chapterIcons];
            const colorClass = chapterColors[chapter.key as keyof typeof chapterColors];
            
            return (
              <Link
                key={chapter.key}
                to={chapter.href}
                className="group relative p-6 rounded-2xl bg-[#111118] border border-white/5 hover:border-white/20 transition-all hover:-translate-y-1 overflow-hidden"
              >
                {/* Background gradient */}
                <div className={`absolute inset-0 bg-gradient-to-br ${colorClass} opacity-0 group-hover:opacity-100 transition-opacity`} />
                
                {/* Content */}
                <div className="relative z-10">
                  {/* Number */}
                  <div className="absolute top-4 right-4 text-4xl font-bold text-white/5 group-hover:text-white/10 transition-colors">
                    {String(index + 1).padStart(2, '0')}
                  </div>

                  {/* Icon */}
                  <div className="w-10 h-10 rounded-lg bg-white/5 flex items-center justify-center mb-4 group-hover:bg-white/10 transition-colors">
                    <Icon className="w-5 h-5 text-zinc-400 group-hover:text-white transition-colors" />
                  </div>

                  {/* Title */}
                  <h3 className="text-base font-semibold text-white mb-2">
                    {t(`solution.chapters.${chapter.key}.title`)}
                  </h3>

                  {/* Description */}
                  <p className="text-sm text-zinc-500 group-hover:text-zinc-400 transition-colors">
                    {t(`solution.chapters.${chapter.key}.desc`)}
                  </p>
                </div>
              </Link>
            );
          })}
        </div>

        {/* Connection Line */}
        <div className="hidden lg:block relative mt-8">
          <div className="absolute top-0 left-[12.5%] right-[12.5%] h-px bg-gradient-to-r from-transparent via-white/10 to-transparent" />
          <div className="flex justify-between px-[12.5%]">
            {[...Array(8)].map((_, i) => (
              <div
                key={i}
                className="w-2 h-2 rounded-full bg-white/20 -mt-1"
              />
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}

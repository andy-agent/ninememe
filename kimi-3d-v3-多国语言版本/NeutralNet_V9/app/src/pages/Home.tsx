import { HeroSection } from '@/sections/HeroSection';
import { ProblemSection } from '@/sections/ProblemSection';
import { SolutionSection } from '@/sections/SolutionSection';
import { MetricsSection } from '@/sections/MetricsSection';
import { CTASection } from '@/sections/CTASection';

export function Home() {
  return (
    <div className="bg-[#0A0A0F]">
      <HeroSection />
      <ProblemSection />
      <SolutionSection />
      <MetricsSection />
      <CTASection />
    </div>
  );
}

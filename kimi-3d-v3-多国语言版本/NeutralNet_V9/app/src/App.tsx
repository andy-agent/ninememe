import { Suspense, lazy } from 'react';
import { BrowserRouter, Routes, Route } from 'react-router-dom';
import { Navigation } from '@/components/Navigation';
import { Footer } from '@/components/Footer';
import { ConsoleLayout } from '@/components/ConsoleLayout';

// Lazy load pages
const Home = lazy(() => import('@/pages/Home').then(m => ({ default: m.Home })));
const Architecture = lazy(() => import('@/pages/Architecture').then(m => ({ default: m.Architecture })));
const Host = lazy(() => import('@/pages/Host').then(m => ({ default: m.Host })));
const Tokenomics = lazy(() => import('@/pages/Tokenomics').then(m => ({ default: m.Tokenomics })));
const Security = lazy(() => import('@/pages/Security').then(m => ({ default: m.Security })));
const Docs = lazy(() => import('@/pages/Docs').then(m => ({ default: m.Docs })));
const Overview = lazy(() => import('@/pages/console/Overview').then(m => ({ default: m.Overview })));

// Loading fallback
function PageLoader() {
  return (
    <div className="min-h-screen bg-[#0A0A0F] flex items-center justify-center">
      <div className="flex flex-col items-center gap-4">
        <div className="w-12 h-12 border-4 border-blue-500/20 border-t-blue-500 rounded-full animate-spin" />
        <span className="text-zinc-400 text-sm">Loading...</span>
      </div>
    </div>
  );
}

// Landing page layout
function LandingLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className="min-h-screen bg-[#0A0A0F]">
      <Navigation />
      <main className="pt-16">
        {children}
      </main>
      <Footer />
    </div>
  );
}

function App() {
  return (
    <BrowserRouter>
      <Suspense fallback={<PageLoader />}>
        <Routes>
          {/* Landing Pages */}
          <Route path="/" element={<LandingLayout><Home /></LandingLayout>} />
          <Route path="/architecture" element={<LandingLayout><Architecture /></LandingLayout>} />
          <Route path="/host" element={<LandingLayout><Host /></LandingLayout>} />
          <Route path="/tokenomics" element={<LandingLayout><Tokenomics /></LandingLayout>} />
          <Route path="/security" element={<LandingLayout><Security /></LandingLayout>} />
          <Route path="/docs" element={<LandingLayout><Docs /></LandingLayout>} />

          {/* Console Pages */}
          <Route path="/dashboard" element={<ConsoleLayout />}>
            <Route index element={<Overview />} />
            <Route path="projects" element={<Overview />} />
            <Route path="endpoints" element={<Overview />} />
            <Route path="sessions" element={<Overview />} />
            <Route path="policy-studio" element={<Overview />} />
            <Route path="evidence-vault" element={<Overview />} />
            <Route path="incidents" element={<Overview />} />
            <Route path="risk-pool" element={<Overview />} />
            <Route path="settlements" element={<Overview />} />
            <Route path="billing" element={<Overview />} />
            <Route path="agents" element={<Overview />} />
            <Route path="hosts" element={<Overview />} />
            <Route path="rbac" element={<Overview />} />
            <Route path="audit-logs" element={<Overview />} />
          </Route>
        </Routes>
      </Suspense>
    </BrowserRouter>
  );
}

export default App;

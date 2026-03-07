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
const Pricing = lazy(() => import('@/pages/Pricing').then(m => ({ default: m.Pricing })));
const Help = lazy(() => import('@/pages/Help').then(m => ({ default: m.Help })));
const NotFound = lazy(() => import('@/pages/NotFound').then(m => ({ default: m.NotFound })));

// Auth pages
const Login = lazy(() => import('@/pages/auth/Login').then(m => ({ default: m.Login })));
const Register = lazy(() => import('@/pages/auth/Register').then(m => ({ default: m.Register })));
const ForgotPassword = lazy(() => import('@/pages/auth/ForgotPassword').then(m => ({ default: m.ForgotPassword })));

// Console pages
const Overview = lazy(() => import('@/pages/console/Overview').then(m => ({ default: m.Overview })));
const Projects = lazy(() => import('@/pages/console/Projects').then(m => ({ default: m.Projects })));
const Endpoints = lazy(() => import('@/pages/console/Endpoints').then(m => ({ default: m.Endpoints })));
const Sessions = lazy(() => import('@/pages/console/Sessions').then(m => ({ default: m.Sessions })));
const PolicyStudio = lazy(() => import('@/pages/console/PolicyStudio').then(m => ({ default: m.PolicyStudio })));
const EvidenceVault = lazy(() => import('@/pages/console/EvidenceVault').then(m => ({ default: m.EvidenceVault })));
const Incidents = lazy(() => import('@/pages/console/Incidents').then(m => ({ default: m.Incidents })));
const RiskPool = lazy(() => import('@/pages/console/RiskPool').then(m => ({ default: m.RiskPool })));
const Settlements = lazy(() => import('@/pages/console/Settlements').then(m => ({ default: m.Settlements })));
const Billing = lazy(() => import('@/pages/console/Billing').then(m => ({ default: m.Billing })));
const Agents = lazy(() => import('@/pages/console/Agents').then(m => ({ default: m.Agents })));
const Hosts = lazy(() => import('@/pages/console/Hosts').then(m => ({ default: m.Hosts })));
const RBAC = lazy(() => import('@/pages/console/RBAC').then(m => ({ default: m.RBAC })));
const AuditLogs = lazy(() => import('@/pages/console/AuditLogs').then(m => ({ default: m.AuditLogs })));
const Settings = lazy(() => import('@/pages/console/Settings').then(m => ({ default: m.Settings })));
const APIKeys = lazy(() => import('@/pages/console/APIKeys').then(m => ({ default: m.APIKeys })));
const Notifications = lazy(() => import('@/pages/console/Notifications').then(m => ({ default: m.Notifications })));
const Integrations = lazy(() => import('@/pages/console/Integrations').then(m => ({ default: m.Integrations })));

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
          <Route path="/pricing" element={<LandingLayout><Pricing /></LandingLayout>} />
          <Route path="/help" element={<LandingLayout><Help /></LandingLayout>} />

          {/* Auth Pages */}
          <Route path="/login" element={<Login />} />
          <Route path="/register" element={<Register />} />
          <Route path="/forgot-password" element={<ForgotPassword />} />

          {/* Console Pages */}
          <Route path="/dashboard" element={<ConsoleLayout />}>
            <Route index element={<Overview />} />
            <Route path="projects" element={<Projects />} />
            <Route path="endpoints" element={<Endpoints />} />
            <Route path="sessions" element={<Sessions />} />
            <Route path="policy-studio" element={<PolicyStudio />} />
            <Route path="evidence-vault" element={<EvidenceVault />} />
            <Route path="incidents" element={<Incidents />} />
            <Route path="risk-pool" element={<RiskPool />} />
            <Route path="settlements" element={<Settlements />} />
            <Route path="billing" element={<Billing />} />
            <Route path="agents" element={<Agents />} />
            <Route path="hosts" element={<Hosts />} />
            <Route path="rbac" element={<RBAC />} />
            <Route path="audit-logs" element={<AuditLogs />} />
            <Route path="settings" element={<Settings />} />
            <Route path="api-keys" element={<APIKeys />} />
            <Route path="notifications" element={<Notifications />} />
            <Route path="integrations" element={<Integrations />} />
          </Route>

          {/* 404 */}
          <Route path="*" element={<NotFound />} />
        </Routes>
      </Suspense>
    </BrowserRouter>
  );
}

export default App;

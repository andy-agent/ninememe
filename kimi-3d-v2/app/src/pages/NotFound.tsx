import { Link } from 'react-router-dom';
import { 
  AlertTriangle, 
  Home, 
  ArrowLeft,
  Search
} from 'lucide-react';
import { Button } from '@/components/ui/button';

export function NotFound() {
  return (
    <div className="min-h-screen bg-[#0A0A0F] flex items-center justify-center px-4">
      <div className="max-w-md w-full text-center">
        {/* 404 */}
        <div className="mb-8">
          <div className="text-8xl font-bold text-transparent bg-clip-text bg-gradient-to-r from-blue-500 to-purple-600 mb-4">
            404
          </div>
          <div className="w-20 h-20 rounded-full bg-red-500/10 flex items-center justify-center mx-auto mb-6">
            <AlertTriangle className="w-10 h-10 text-red-400" />
          </div>
          <h1 className="text-2xl font-bold text-white mb-2">
            Page not found
          </h1>
          <p className="text-zinc-400">
            The page you're looking for doesn't exist or has been moved.
          </p>
        </div>

        {/* Suggestions */}
        <div className="bg-[#111118] rounded-xl border border-white/5 p-6 mb-8">
          <h3 className="text-sm font-medium text-white mb-4">You might be looking for:</h3>
          <div className="space-y-2">
            <Link 
              to="/" 
              className="flex items-center gap-3 p-3 rounded-lg bg-white/5 hover:bg-white/10 transition-colors text-left"
            >
              <Home className="w-5 h-5 text-zinc-500" />
              <div>
                <span className="text-sm text-white block">Homepage</span>
                <span className="text-xs text-zinc-500">Return to the main page</span>
              </div>
            </Link>
            <Link 
              to="/dashboard" 
              className="flex items-center gap-3 p-3 rounded-lg bg-white/5 hover:bg-white/10 transition-colors text-left"
            >
              <Search className="w-5 h-5 text-zinc-500" />
              <div>
                <span className="text-sm text-white block">Dashboard</span>
                <span className="text-xs text-zinc-500">Access your console</span>
              </div>
            </Link>
            <Link 
              to="/docs" 
              className="flex items-center gap-3 p-3 rounded-lg bg-white/5 hover:bg-white/10 transition-colors text-left"
            >
              <Search className="w-5 h-5 text-zinc-500" />
              <div>
                <span className="text-sm text-white block">Documentation</span>
                <span className="text-xs text-zinc-500">Browse our docs</span>
              </div>
            </Link>
          </div>
        </div>

        {/* Actions */}
        <div className="flex items-center justify-center gap-4">
          <Button 
            variant="outline" 
            onClick={() => window.history.back()}
            className="border-white/10 text-zinc-300 gap-2"
          >
            <ArrowLeft className="w-4 h-4" />
            Go Back
          </Button>
          <Link to="/">
            <Button className="bg-blue-600 hover:bg-blue-700 gap-2">
              <Home className="w-4 h-4" />
              Go Home
            </Button>
          </Link>
        </div>

        {/* Error Code */}
        <p className="mt-8 text-xs text-zinc-600">
          Error Code: 404 | Request ID: {Math.random().toString(36).substring(2, 15)}
        </p>
      </div>
    </div>
  );
}

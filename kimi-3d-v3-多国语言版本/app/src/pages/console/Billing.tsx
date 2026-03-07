import { useState } from 'react';
import { 
  CreditCard, 
  Search, 
  Download,
  FileText,
  TrendingUp,
  DollarSign,
  Calendar,
  ChevronRight
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { cn } from '@/lib/utils';

interface Invoice {
  id: string;
  period: string;
  amount: number;
  status: 'paid' | 'pending' | 'overdue' | 'draft';
  issuedAt: string;
  dueDate: string;
  paidAt?: string;
  items: InvoiceItem[];
  pdfUrl?: string;
}

interface InvoiceItem {
  description: string;
  quantity: number;
  unitPrice: number;
  total: number;
}

interface UsageRecord {
  date: string;
  service: string;
  usage: string;
  cost: number;
}

const mockInvoices: Invoice[] = [
  {
    id: 'INV-2024-003',
    period: 'March 2024',
    amount: 2450.00,
    status: 'pending',
    issuedAt: '2024-03-01',
    dueDate: '2024-03-15',
    items: [
      { description: 'Host Compute (1,247 hours)', quantity: 1247, unitPrice: 0.50, total: 623.50 },
      { description: 'Network Transfer (4.5 TB)', quantity: 4.5, unitPrice: 100.00, total: 450.00 },
      { description: 'Storage (2.1 TB)', quantity: 2.1, unitPrice: 50.00, total: 105.00 },
      { description: 'Premium Support', quantity: 1, unitPrice: 500.00, total: 500.00 },
      { description: 'API Requests (45M)', quantity: 45, unitPrice: 20.00, total: 900.00 },
    ],
  },
  {
    id: 'INV-2024-002',
    period: 'February 2024',
    amount: 1890.00,
    status: 'paid',
    issuedAt: '2024-02-01',
    dueDate: '2024-02-15',
    paidAt: '2024-02-10',
    items: [
      { description: 'Host Compute (1,100 hours)', quantity: 1100, unitPrice: 0.50, total: 550.00 },
      { description: 'Network Transfer (3.2 TB)', quantity: 3.2, unitPrice: 100.00, total: 320.00 },
      { description: 'Storage (1.8 TB)', quantity: 1.8, unitPrice: 50.00, total: 90.00 },
      { description: 'Premium Support', quantity: 1, unitPrice: 500.00, total: 500.00 },
      { description: 'API Requests (38M)', quantity: 38, unitPrice: 20.00, total: 760.00 },
    ],
  },
  {
    id: 'INV-2024-001',
    period: 'January 2024',
    amount: 2100.00,
    status: 'paid',
    issuedAt: '2024-01-01',
    dueDate: '2024-01-15',
    paidAt: '2024-01-12',
    items: [
      { description: 'Host Compute (1,200 hours)', quantity: 1200, unitPrice: 0.50, total: 600.00 },
      { description: 'Network Transfer (4.0 TB)', quantity: 4.0, unitPrice: 100.00, total: 400.00 },
      { description: 'Storage (2.0 TB)', quantity: 2.0, unitPrice: 50.00, total: 100.00 },
      { description: 'Premium Support', quantity: 1, unitPrice: 500.00, total: 500.00 },
      { description: 'API Requests (42M)', quantity: 42, unitPrice: 20.00, total: 840.00 },
    ],
  },
];

const mockUsage: UsageRecord[] = [
  { date: '2024-03-15', service: 'Host Compute', usage: '42 hours', cost: 21.00 },
  { date: '2024-03-15', service: 'Network Transfer', usage: '156 GB', cost: 15.60 },
  { date: '2024-03-14', service: 'Host Compute', usage: '38 hours', cost: 19.00 },
  { date: '2024-03-14', service: 'API Requests', usage: '1.2M', cost: 24.00 },
  { date: '2024-03-13', service: 'Host Compute', usage: '45 hours', cost: 22.50 },
];

export function Billing() {
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedInvoice, setSelectedInvoice] = useState<Invoice | null>(null);

  const filteredInvoices = mockInvoices.filter(inv =>
    inv.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
    inv.period.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const totalPaid = mockInvoices.filter(i => i.status === 'paid').reduce((sum, i) => sum + i.amount, 0);
  const totalPending = mockInvoices.filter(i => i.status === 'pending').reduce((sum, i) => sum + i.amount, 0);

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Billing & Invoices</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage your billing and payment history
          </p>
        </div>
        <Button variant="outline" className="border-white/10 text-zinc-300 gap-2">
          <Download className="w-4 h-4" />
          Export History
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Current Balance</span>
            <DollarSign className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">${totalPending.toFixed(2)}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">YTD Spend</span>
            <TrendingUp className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">${totalPaid.toFixed(2)}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Next Invoice</span>
            <Calendar className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">Apr 1</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Payment Method</span>
            <CreditCard className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-sm text-white mt-2">•••• 4242</div>
        </div>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder="Search invoices..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
      </div>

      {/* Invoices List */}
      <div className="space-y-4">
        {filteredInvoices.map((invoice) => (
          <div
            key={invoice.id}
            className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden"
          >
            <div 
              className="p-5 cursor-pointer hover:bg-white/5 transition-colors"
              onClick={() => setSelectedInvoice(selectedInvoice?.id === invoice.id ? null : invoice)}
            >
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-4">
                  <div className="w-10 h-10 rounded-lg bg-blue-500/10 flex items-center justify-center">
                    <FileText className="w-5 h-5 text-blue-400" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-sm font-mono text-zinc-400">{invoice.id}</span>
                      <StatusBadge 
                        status={
                          invoice.status === 'paid' ? 'ok' :
                          invoice.status === 'pending' ? 'warn' :
                          invoice.status === 'overdue' ? 'error' : 'neutral'
                        }
                        size="sm"
                      />
                    </div>
                    <h3 className="text-lg font-semibold text-white">{invoice.period}</h3>
                  </div>
                </div>
                <div className="flex items-center gap-6">
                  <div className="text-right">
                    <div className="text-xl font-bold text-white">${invoice.amount.toFixed(2)}</div>
                    <div className="text-xs text-zinc-500">
                      {invoice.status === 'paid' ? `Paid ${invoice.paidAt}` : `Due ${invoice.dueDate}`}
                    </div>
                  </div>
                  <ChevronRight className={cn(
                    'w-5 h-5 text-zinc-500 transition-transform',
                    selectedInvoice?.id === invoice.id && 'rotate-90'
                  )} />
                </div>
              </div>
            </div>

            {/* Invoice Details */}
            {selectedInvoice?.id === invoice.id && (
              <div className="border-t border-white/5 p-5 bg-white/5">
                <h4 className="text-sm font-medium text-zinc-400 mb-4">Invoice Items</h4>
                <div className="space-y-2">
                  {invoice.items.map((item, idx) => (
                    <div key={idx} className="flex items-center justify-between py-2">
                      <div>
                        <span className="text-sm text-white">{item.description}</span>
                        <span className="text-xs text-zinc-500 ml-2">
                          {item.quantity} × ${item.unitPrice.toFixed(2)}
                        </span>
                      </div>
                      <span className="text-sm text-white">${item.total.toFixed(2)}</span>
                    </div>
                  ))}
                </div>
                <div className="flex items-center justify-between pt-4 mt-4 border-t border-white/10">
                  <span className="text-sm font-medium text-white">Total</span>
                  <span className="text-lg font-bold text-white">${invoice.amount.toFixed(2)}</span>
                </div>
                <div className="flex justify-end gap-2 mt-4">
                  <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                    <Download className="w-4 h-4 mr-1" />
                    PDF
                  </Button>
                  {invoice.status === 'pending' && (
                    <Button size="sm" className="bg-blue-600 hover:bg-blue-700">
                      <CreditCard className="w-4 h-4 mr-1" />
                      Pay Now
                    </Button>
                  )}
                </div>
              </div>
            )}
          </div>
        ))}
      </div>

      {/* Recent Usage */}
      <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
        <h3 className="text-lg font-semibold text-white mb-4">Recent Usage</h3>
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                <th className="px-4 py-3 font-medium">Date</th>
                <th className="px-4 py-3 font-medium">Service</th>
                <th className="px-4 py-3 font-medium">Usage</th>
                <th className="px-4 py-3 font-medium text-right">Cost</th>
              </tr>
            </thead>
            <tbody>
              {mockUsage.map((record, idx) => (
                <tr key={idx} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{record.date}</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-white">{record.service}</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="text-sm text-zinc-400">{record.usage}</span>
                  </td>
                  <td className="px-4 py-3 text-right">
                    <span className="text-sm text-white">${record.cost.toFixed(2)}</span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

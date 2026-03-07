import { useState } from 'react';
import { 
  Users, 
  Plus, 
  Search, 
  Shield,
  Key,
  MoreVertical,
  Edit,
  Trash2,
  CheckCircle2,
  XCircle,
  Lock
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { cn } from '@/lib/utils';

interface Role {
  id: string;
  name: string;
  description: string;
  permissions: string[];
  users: number;
  isDefault: boolean;
}

interface UserAccount {
  id: string;
  email: string;
  name: string;
  role: string;
  status: 'active' | 'inactive' | 'suspended';
  lastLogin: string;
  mfaEnabled: boolean;
  createdAt: string;
}

const mockRoles: Role[] = [
  { id: 'role-001', name: 'Super Admin', description: 'Full system access', permissions: ['*'], users: 3, isDefault: false },
  { id: 'role-002', name: 'Admin', description: 'Administrative access without billing', permissions: ['read:*', 'write:*', 'delete:resources'], users: 12, isDefault: false },
  { id: 'role-003', name: 'Operator', description: 'Day-to-day operations', permissions: ['read:*', 'write:sessions', 'write:endpoints'], users: 28, isDefault: true },
  { id: 'role-004', name: 'Viewer', description: 'Read-only access', permissions: ['read:*'], users: 45, isDefault: false },
  { id: 'role-005', name: 'Billing Manager', description: 'Billing and invoice management', permissions: ['read:billing', 'write:billing', 'read:invoices'], users: 5, isDefault: false },
];

const mockUsers: UserAccount[] = [
  { id: 'usr-001', email: 'admin@example.com', name: 'System Admin', role: 'Super Admin', status: 'active', lastLogin: '2 min ago', mfaEnabled: true, createdAt: '2023-01-15' },
  { id: 'usr-002', email: 'john.doe@example.com', name: 'John Doe', role: 'Admin', status: 'active', lastLogin: '1 hour ago', mfaEnabled: true, createdAt: '2023-03-20' },
  { id: 'usr-003', email: 'jane.smith@example.com', name: 'Jane Smith', role: 'Operator', status: 'active', lastLogin: '5 min ago', mfaEnabled: false, createdAt: '2023-06-10' },
  { id: 'usr-004', email: 'bob.wilson@example.com', name: 'Bob Wilson', role: 'Viewer', status: 'inactive', lastLogin: '2 weeks ago', mfaEnabled: false, createdAt: '2023-08-05' },
  { id: 'usr-005', email: 'alice.brown@example.com', name: 'Alice Brown', role: 'Billing Manager', status: 'active', lastLogin: '3 hours ago', mfaEnabled: true, createdAt: '2023-09-12' },
  { id: 'usr-006', email: 'charlie.davis@example.com', name: 'Charlie Davis', role: 'Operator', status: 'suspended', lastLogin: '1 month ago', mfaEnabled: false, createdAt: '2023-11-01' },
];

const permissionLabels: Record<string, string> = {
  '*': 'All Permissions',
  'read:*': 'Read All',
  'write:*': 'Write All',
  'delete:resources': 'Delete Resources',
  'read:billing': 'Read Billing',
  'write:billing': 'Write Billing',
  'read:invoices': 'Read Invoices',
  'write:sessions': 'Manage Sessions',
  'write:endpoints': 'Manage Endpoints',
};

export function RBAC() {
  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState<'users' | 'roles'>('users');

  const filteredUsers = mockUsers.filter(u =>
    u.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    u.email.toLowerCase().includes(searchQuery.toLowerCase()) ||
    u.role.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const filteredRoles = mockRoles.filter(r =>
    r.name.toLowerCase().includes(searchQuery.toLowerCase())
  );

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">RBAC</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage users, roles, and permissions
          </p>
        </div>
        <Button className="gap-2 bg-blue-600 hover:bg-blue-700">
          <Plus className="w-4 h-4" />
          {activeTab === 'users' ? 'Add User' : 'Create Role'}
        </Button>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-4 gap-4">
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Total Users</span>
            <Users className="w-4 h-4 text-zinc-500" />
          </div>
          <div className="text-2xl font-bold text-white mt-2">{mockUsers.length}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Active</span>
            <div className="w-2 h-2 rounded-full bg-emerald-400" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{mockUsers.filter(u => u.status === 'active').length}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">Roles</span>
            <Shield className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-bold text-blue-400 mt-2">{mockRoles.length}</div>
        </div>
        <div className="bg-[#111118] rounded-xl border border-white/5 p-4">
          <div className="flex items-center justify-between">
            <span className="text-sm text-zinc-400">MFA Enabled</span>
            <Lock className="w-4 h-4 text-emerald-500" />
          </div>
          <div className="text-2xl font-bold text-emerald-400 mt-2">{mockUsers.filter(u => u.mfaEnabled).length}</div>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-2 border-b border-white/5">
        <button
          onClick={() => setActiveTab('users')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'users'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Users
        </button>
        <button
          onClick={() => setActiveTab('roles')}
          className={cn(
            'px-4 py-3 text-sm font-medium border-b-2 transition-colors',
            activeTab === 'roles'
              ? 'border-blue-500 text-blue-400'
              : 'border-transparent text-zinc-400 hover:text-white'
          )}
        >
          Roles
        </button>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
          <Input
            placeholder={activeTab === 'users' ? "Search users..." : "Search roles..."}
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-10 bg-white/5 border-white/10 text-white placeholder:text-zinc-500"
          />
        </div>
      </div>

      {activeTab === 'users' ? (
        <div className="bg-[#111118] rounded-xl border border-white/5 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="text-left text-xs text-zinc-500 border-b border-white/5">
                  <th className="px-4 py-3 font-medium">User</th>
                  <th className="px-4 py-3 font-medium">Role</th>
                  <th className="px-4 py-3 font-medium">Status</th>
                  <th className="px-4 py-3 font-medium">MFA</th>
                  <th className="px-4 py-3 font-medium">Last Login</th>
                  <th className="px-4 py-3 font-medium">Created</th>
                  <th className="px-4 py-3 font-medium"></th>
                </tr>
              </thead>
              <tbody>
                {filteredUsers.map((user) => (
                  <tr key={user.id} className="border-b border-white/5 last:border-0 hover:bg-white/5">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-full bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center">
                          <span className="text-white text-sm">{user.name[0]}</span>
                        </div>
                        <div>
                          <div className="text-sm text-white">{user.name}</div>
                          <div className="text-xs text-zinc-500">{user.email}</div>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <Badge variant="outline" className="border-white/10 text-zinc-400">
                        {user.role}
                      </Badge>
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge 
                        status={user.status === 'active' ? 'ok' : user.status === 'inactive' ? 'warn' : 'error'}
                        size="sm"
                      />
                    </td>
                    <td className="px-4 py-3">
                      {user.mfaEnabled ? (
                        <span className="flex items-center gap-1 text-xs text-emerald-400">
                          <CheckCircle2 className="w-3 h-3" />
                          Enabled
                        </span>
                      ) : (
                        <span className="flex items-center gap-1 text-xs text-zinc-500">
                          <XCircle className="w-3 h-3" />
                          Disabled
                        </span>
                      )}
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{user.lastLogin}</span>
                    </td>
                    <td className="px-4 py-3">
                      <span className="text-sm text-zinc-400">{user.createdAt}</span>
                    </td>
                    <td className="px-4 py-3">
                      <DropdownMenu>
                        <DropdownMenuTrigger asChild>
                          <Button variant="ghost" size="icon" className="text-zinc-400">
                            <MoreVertical className="w-4 h-4" />
                          </Button>
                        </DropdownMenuTrigger>
                        <DropdownMenuContent align="end" className="bg-[#1A1A24] border-white/10">
                          <DropdownMenuItem className="text-zinc-300">
                            <Edit className="w-4 h-4 mr-2" />
                            Edit
                          </DropdownMenuItem>
                          <DropdownMenuItem className="text-zinc-300">
                            <Key className="w-4 h-4 mr-2" />
                            Reset Password
                          </DropdownMenuItem>
                          <DropdownMenuItem className="text-red-400">
                            <Trash2 className="w-4 h-4 mr-2" />
                            Delete
                          </DropdownMenuItem>
                        </DropdownMenuContent>
                      </DropdownMenu>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      ) : (
        <div className="space-y-4">
          {filteredRoles.map((role) => (
            <div
              key={role.id}
              className="bg-[#111118] rounded-xl border border-white/5 p-5 hover:border-white/10 transition-colors"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-3">
                  <div className="w-10 h-10 rounded-lg bg-blue-500/10 flex items-center justify-center">
                    <Shield className="w-5 h-5 text-blue-400" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <h3 className="text-sm font-semibold text-white">{role.name}</h3>
                      {role.isDefault && (
                        <Badge variant="outline" className="border-emerald-500/30 text-emerald-400 text-xs">
                          Default
                        </Badge>
                      )}
                    </div>
                    <p className="text-xs text-zinc-400 mt-1">{role.description}</p>
                    <div className="flex items-center gap-2 mt-3">
                      <span className="text-xs text-zinc-500">{role.users} users</span>
                    </div>
                    <div className="flex flex-wrap gap-2 mt-3">
                      {role.permissions.map((perm) => (
                        <Badge key={perm} variant="outline" className="border-white/10 text-zinc-400 text-xs">
                          <Key className="w-3 h-3 mr-1" />
                          {permissionLabels[perm] || perm}
                        </Badge>
                      ))}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                    <Edit className="w-4 h-4 mr-1" />
                    Edit
                  </Button>
                  {!role.isDefault && (
                    <Button variant="outline" size="sm" className="border-white/10 text-red-400">
                      <Trash2 className="w-4 h-4" />
                    </Button>
                  )}
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

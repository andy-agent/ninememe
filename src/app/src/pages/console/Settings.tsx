import { useState } from 'react';
import { 
  User, 
  Mail, 
  Bell, 
  Shield, 
  Key,
  Globe,
  Moon,
  Smartphone,
  Save,
  CheckCircle2
} from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';


export function Settings() {
  const [activeTab, setActiveTab] = useState('profile');
  const [saved, setSaved] = useState(false);
  
  const [profile, setProfile] = useState({
    name: 'John Doe',
    email: 'john.doe@example.com',
    company: 'Acme Inc.',
    bio: 'AI Infrastructure Engineer',
  });

  const [notifications, setNotifications] = useState({
    emailAlerts: true,
    pushNotifications: true,
    weeklyReports: true,
    securityAlerts: true,
    marketingEmails: false,
  });



  const handleSave = () => {
    setSaved(true);
    setTimeout(() => setSaved(false), 2000);
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Settings</h1>
          <p className="text-zinc-400 text-sm mt-1">
            Manage your account settings and preferences
          </p>
        </div>
        <Button 
          onClick={handleSave}
          className="gap-2 bg-blue-600 hover:bg-blue-700"
        >
          {saved ? <CheckCircle2 className="w-4 h-4" /> : <Save className="w-4 h-4" />}
          {saved ? 'Saved' : 'Save changes'}
        </Button>
      </div>

      {/* Tabs */}
      <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-6">
        <TabsList className="bg-[#111118] border border-white/5 p-1">
          <TabsTrigger value="profile" className="data-[state=active]:bg-blue-500/20 data-[state=active]:text-blue-400">
            <User className="w-4 h-4 mr-2" />
            Profile
          </TabsTrigger>
          <TabsTrigger value="notifications" className="data-[state=active]:bg-blue-500/20 data-[state=active]:text-blue-400">
            <Bell className="w-4 h-4 mr-2" />
            Notifications
          </TabsTrigger>
          <TabsTrigger value="security" className="data-[state=active]:bg-blue-500/20 data-[state=active]:text-blue-400">
            <Shield className="w-4 h-4 mr-2" />
            Security
          </TabsTrigger>
          <TabsTrigger value="preferences" className="data-[state=active]:bg-blue-500/20 data-[state=active]:text-blue-400">
            <Globe className="w-4 h-4 mr-2" />
            Preferences
          </TabsTrigger>
        </TabsList>

        {/* Profile Tab */}
        <TabsContent value="profile" className="space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Profile Information</h3>
            
            <div className="flex items-center gap-4 mb-6">
              <div className="w-20 h-20 rounded-full bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center text-white text-2xl font-bold">
                {profile.name.split(' ').map(n => n[0]).join('')}
              </div>
              <div>
                <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                  Change avatar
                </Button>
                <p className="text-xs text-zinc-500 mt-2">JPG, PNG or GIF. Max 2MB.</p>
              </div>
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Full name</label>
                <Input
                  value={profile.name}
                  onChange={(e) => setProfile({ ...profile, name: e.target.value })}
                  className="bg-white/5 border-white/10 text-white"
                />
              </div>
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Email</label>
                <div className="relative">
                  <Mail className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500" />
                  <Input
                    value={profile.email}
                    onChange={(e) => setProfile({ ...profile, email: e.target.value })}
                    className="pl-10 bg-white/5 border-white/10 text-white"
                  />
                </div>
              </div>
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Company</label>
                <Input
                  value={profile.company}
                  onChange={(e) => setProfile({ ...profile, company: e.target.value })}
                  className="bg-white/5 border-white/10 text-white"
                />
              </div>
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Role</label>
                <Input
                  value={profile.bio}
                  onChange={(e) => setProfile({ ...profile, bio: e.target.value })}
                  className="bg-white/5 border-white/10 text-white"
                />
              </div>
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Danger Zone</h3>
            <div className="flex items-center justify-between p-4 bg-red-500/5 border border-red-500/20 rounded-lg">
              <div>
                <h4 className="text-sm font-medium text-red-400">Delete account</h4>
                <p className="text-xs text-zinc-500 mt-1">
                  Once deleted, your account cannot be recovered.
                </p>
              </div>
              <Button variant="outline" className="border-red-500/30 text-red-400 hover:bg-red-500/10">
                Delete
              </Button>
            </div>
          </div>
        </TabsContent>

        {/* Notifications Tab */}
        <TabsContent value="notifications" className="space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Email Notifications</h3>
            <div className="space-y-4">
              {[
                { key: 'emailAlerts', label: 'System alerts', desc: 'Get notified about system status changes' },
                { key: 'weeklyReports', label: 'Weekly reports', desc: 'Receive weekly usage and performance reports' },
                { key: 'securityAlerts', label: 'Security alerts', desc: 'Get notified about security events' },
                { key: 'marketingEmails', label: 'Marketing emails', desc: 'Receive product updates and offers' },
              ].map((item) => (
                <div key={item.key} className="flex items-center justify-between py-3 border-b border-white/5 last:border-0">
                  <div>
                    <h4 className="text-sm font-medium text-white">{item.label}</h4>
                    <p className="text-xs text-zinc-500">{item.desc}</p>
                  </div>
                  <Switch
                    checked={notifications[item.key as keyof typeof notifications]}
                    onCheckedChange={(checked) => 
                      setNotifications({ ...notifications, [item.key]: checked })
                    }
                    className="data-[state=checked]:bg-blue-600"
                  />
                </div>
              ))}
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Push Notifications</h3>
            <div className="flex items-center justify-between py-3">
              <div>
                <h4 className="text-sm font-medium text-white">Enable push notifications</h4>
                <p className="text-xs text-zinc-500">Receive notifications in your browser</p>
              </div>
              <Switch
                checked={notifications.pushNotifications}
                onCheckedChange={(checked) => 
                  setNotifications({ ...notifications, pushNotifications: checked })
                }
                className="data-[state=checked]:bg-blue-600"
              />
            </div>
          </div>
        </TabsContent>

        {/* Security Tab */}
        <TabsContent value="security" className="space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Two-Factor Authentication</h3>
            <div className="flex items-center justify-between p-4 bg-emerald-500/5 border border-emerald-500/20 rounded-lg">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-lg bg-emerald-500/10 flex items-center justify-center">
                  <Shield className="w-5 h-5 text-emerald-400" />
                </div>
                <div>
                  <h4 className="text-sm font-medium text-white">2FA is enabled</h4>
                  <p className="text-xs text-zinc-500">Your account is protected with TOTP</p>
                </div>
              </div>
              <Button variant="outline" size="sm" className="border-white/10 text-zinc-300">
                Configure
              </Button>
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Active Sessions</h3>
            <div className="space-y-3">
              {[
                { device: 'Chrome on macOS', location: 'San Francisco, CA', current: true },
                { device: 'Safari on iPhone', location: 'San Francisco, CA', current: false },
                { device: 'Firefox on Windows', location: 'New York, NY', current: false },
              ].map((session, i) => (
                <div key={i} className="flex items-center justify-between p-3 bg-white/5 rounded-lg">
                  <div className="flex items-center gap-3">
                    <Smartphone className="w-5 h-5 text-zinc-500" />
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="text-sm text-white">{session.device}</span>
                        {session.current && (
                          <span className="text-xs px-2 py-0.5 rounded-full bg-emerald-500/10 text-emerald-400">
                            Current
                          </span>
                        )}
                      </div>
                      <span className="text-xs text-zinc-500">{session.location}</span>
                    </div>
                  </div>
                  {!session.current && (
                    <Button variant="ghost" size="sm" className="text-red-400 hover:text-red-300">
                      Revoke
                    </Button>
                  )}
                </div>
              ))}
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Password</h3>
            <Button variant="outline" className="border-white/10 text-zinc-300">
              <Key className="w-4 h-4 mr-2" />
              Change password
            </Button>
          </div>
        </TabsContent>

        {/* Preferences Tab */}
        <TabsContent value="preferences" className="space-y-6">
          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Appearance</h3>
            <div className="flex items-center justify-between py-3">
              <div className="flex items-center gap-3">
                <Moon className="w-5 h-5 text-zinc-500" />
                <div>
                  <h4 className="text-sm font-medium text-white">Dark mode</h4>
                  <p className="text-xs text-zinc-500">Always use dark theme</p>
                </div>
              </div>
              <Switch defaultChecked className="data-[state=checked]:bg-blue-600" />
            </div>
          </div>

          <div className="bg-[#111118] rounded-xl border border-white/5 p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Language & Region</h3>
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Language</label>
                <select className="w-full px-3 py-2 rounded-lg bg-white/5 border border-white/10 text-white text-sm">
                  <option>English</option>
                  <option>中文</option>
                  <option>日本語</option>
                </select>
              </div>
              <div>
                <label className="block text-sm text-zinc-400 mb-1.5">Timezone</label>
                <select className="w-full px-3 py-2 rounded-lg bg-white/5 border border-white/10 text-white text-sm">
                  <option>UTC-8 (Pacific)</option>
                  <option>UTC-5 (Eastern)</option>
                  <option>UTC+0 (GMT)</option>
                  <option>UTC+8 (China)</option>
                </select>
              </div>
            </div>
          </div>
        </TabsContent>
      </Tabs>
    </div>
  );
}

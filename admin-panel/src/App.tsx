import { FormEvent, useEffect, useState } from 'react';
import { Activity, BadgeCheck, BriefcaseBusiness, FolderKanban, LayoutDashboard, LogOut, Mail, ShieldCheck, Users, Wrench } from 'lucide-react';
import { hasSupabaseConfig, supabase } from './lib/supabase';

type SessionState = 'loading' | 'signedOut' | 'notAdmin' | 'ready' | 'configError';
type AdminInfo = { role: string; email: string };

export default function App() {
  const [state, setState] = useState<SessionState>(hasSupabaseConfig ? 'loading' : 'configError');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [admin, setAdmin] = useState<AdminInfo | null>(null);

  useEffect(() => {
    if (!supabase) return;
    let alive = true;
    const check = async () => {
      const { data: { session } } = await supabase!.auth.getSession();
      if (!alive) return;
      if (!session) { setState('signedOut'); return; }
      await verifyAdmin(session.user.id, session.user.email ?? '');
    };
    void check();
    const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!alive) return;
      if (!session) { setAdmin(null); setState('signedOut'); }
      else void verifyAdmin(session.user.id, session.user.email ?? '');
    });
    return () => { alive = false; listener.subscription.unsubscribe(); };
  }, []);

  async function verifyAdmin(userId: string, userEmail: string) {
    if (!supabase) return;
    const { data, error: memberError } = await supabase.from('admin_members')
      .select('is_active, admin_roles(role_key)')
      .eq('user_id', userId).maybeSingle();
    if (memberError || !data || !data.is_active) {
      await supabase.auth.signOut();
      setState('notAdmin');
      return;
    }
    const { data: allowed, error: permissionError } = await supabase.rpc('admin_has_permission', { p_permission: 'dashboard.view' });
    if (permissionError || allowed !== true) {
      await supabase.auth.signOut();
      setState('notAdmin');
      return;
    }
    const roleData = data.admin_roles as unknown as { role_key: string } | null;
    setAdmin({ role: roleData?.role_key ?? 'admin', email: userEmail });
    setState('ready');
  }

  async function signIn(event: FormEvent) {
    event.preventDefault();
    if (!supabase) return;
    setBusy(true); setError('');
    const { error: signInError } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
    if (signInError) setError('ورود انجام نشد. ایمیل و رمز عبور را بررسی کن.');
    setBusy(false);
  }

  async function signOut() { await supabase?.auth.signOut(); }

  if (state === 'loading') return <div className="center-screen"><div className="loader"/><span>در حال بررسی دسترسی…</span></div>;
  if (state === 'configError') return <div className="center-screen"><div className="login-card"><Brand/><h1>تنظیم اتصال کامل نشده</h1><p>آدرس پروژه و کلید عمومی Supabase باید در متغیرهای محیطی پنل تنظیم شوند.</p><code>VITE_SUPABASE_URL</code><code>VITE_SUPABASE_PUBLISHABLE_KEY</code></div></div>;
  if (state === 'notAdmin') return <div className="center-screen"><div className="login-card"><Brand/><div className="lock-icon"><ShieldCheck/></div><h1>دسترسی مدیریتی وجود ندارد</h1><p>این حساب هنوز به‌عنوان مدیر استادچی ثبت نشده یا دسترسی آن غیرفعال است.</p><button className="secondary full" onClick={() => { setState('signedOut'); setError(''); }}>بازگشت به ورود</button></div></div>;
  if (state === 'signedOut') return <div className="center-screen"><form className="login-card" onSubmit={signIn}><Brand/><h1>ورود مدیران</h1><p>برای ورود به پنل مدیریت استادچی از حساب مدیریتی خود استفاده کن.</p><label>ایمیل</label><div className="input-wrap"><Mail size={18}/><input type="email" value={email} onChange={e=>setEmail(e.target.value)} placeholder="name@example.com" autoComplete="username" required dir="ltr"/></div><label>رمز عبور</label><input className="password" type="password" value={password} onChange={e=>setPassword(e.target.value)} placeholder="رمز عبور" autoComplete="current-password" required dir="ltr"/>{error && <div className="error">{error}</div>}<button className="primary full" disabled={busy}>{busy ? 'در حال ورود…' : 'ورود به پنل'}</button><small>ورود فقط برای حساب‌هایی مجاز است که مالک استادچی قبلاً به آن‌ها دسترسی مدیریتی داده باشد.</small></form></div>;

  const nav = [{icon:LayoutDashboard,label:'داشبورد'},{icon:Users,label:'کاربران'},{icon:Wrench,label:'استادکاران'},{icon:FolderKanban,label:'پروژه‌ها'},{icon:BadgeCheck,label:'تأیید مدارک'},{icon:BriefcaseBusiness,label:'دسته‌بندی‌ها'},{icon:Activity,label:'گزارش فعالیت'}];
  return <div className="app-shell"><aside className="sidebar"><Brand/><div className="side-label">مدیریت سامانه</div>{nav.map((item,i)=><button key={item.label} className={i===0?'nav-item active':'nav-item'}><item.icon size={18}/>{item.label}</button>)}<div className="side-bottom"><div className="user-chip"><div className="avatar">{admin?.email.slice(0,1).toUpperCase()}</div><div><b>{admin?.email}</b><small>{admin?.role === 'owner' ? 'مالک اصلی' : 'مدیر سامانه'}</small></div></div><button className="logout" onClick={signOut}><LogOut size={17}/> خروج از حساب</button></div></aside><main className="main"><header className="topbar"><div><span className="eyebrow">OSTADCHI CONTROL CENTER</span><h1>داشبورد مدیریت</h1></div><div className="secure"><ShieldCheck size={17}/> اتصال امن</div></header><section className="welcome"><div><h2>به پنل مدیریت استادچی خوش آمدی</h2><p>زیرساخت ورود و کنترل دسترسی آماده شده است. بخش‌های مدیریتی در مراحل بعد به داده‌های واقعی متصل می‌شوند.</p></div><div className="welcome-mark"><Wrench size={34}/></div></section><div className="section-title">نمای کلی سامانه</div><div className="stats"><div className="stat"><Users/><span>کاربران</span><strong>—</strong><small>پس از اتصال مجوزهای داده نمایش داده می‌شود</small></div><div className="stat"><Wrench/><span>استادکاران</span><strong>—</strong><small>آمار زنده هنوز فعال نشده</small></div><div className="stat"><FolderKanban/><span>پروژه‌ها</span><strong>—</strong><small>آمار زنده هنوز فعال نشده</small></div><div className="stat"><BadgeCheck/><span>در انتظار بررسی</span><strong>—</strong><small>صف تأیید مدارک</small></div></div><div className="notice"><ShieldCheck size={20}/><div><b>کنترل دسترسی فعال است</b><p>ورود با ایمیل و رمز عبور انجام می‌شود و دسترسی هر حساب از جدول مجوزهای مدیران در Supabase بررسی می‌شود.</p></div></div></main></div>;
}

function Brand() { return <div className="brand"><div className="brand-icon"><Wrench size={22}/></div><div><b>استادچی</b><small>پنل مدیریت</small></div></div>; }

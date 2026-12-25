import { useEffect, useRef, useState } from 'react';
import {
  User,
  KeyRound,
  SlidersHorizontal,
  Stethoscope,
  Sun,
  Moon,
  Save,
  LogOut,
  CheckCircle2,
  AlertTriangle,
  ShieldCheck,
  Award,
  Bell,
} from 'lucide-react';
import { supabase } from '../../lib/supabase';
import { updateMyStaffProfile } from '../../lib/clinicalSupabase';
import { ROLES } from '../../context/AuthContext';

const AVATAR_COLORS = [
  '#00142F',
  '#118AB2',
  '#1B6B50',
  '#464B71',
  '#7C3AED',
  '#B45309',
];

function getInitials(name, email) {
  const src = String(name || email || 'VS').trim();
  const parts = src.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  return src.slice(0, 2).toUpperCase();
}

function getPrcCompliance(expiryStr, isDark = false) {
  const unsetCls = isDark ? 'bg-slate-800 text-slate-300' : 'bg-[#F5F3F6] text-[#464B71]';
  if (!expiryStr) return { label: 'Not Set', cls: unsetCls };
  const exp = new Date(expiryStr);
  if (Number.isNaN(exp.getTime())) return { label: 'Not Set', cls: unsetCls };
  const daysLeft = Math.ceil((exp.getTime() - Date.now()) / 86400000);
  if (daysLeft < 0) {
    return {
      label: 'Expired',
      cls: isDark ? 'bg-red-950/70 text-red-300' : 'bg-[#BA1A1A]/15 text-[#BA1A1A]',
    };
  }
  if (daysLeft <= 60) {
    return {
      label: 'Expiring Soon',
      cls: isDark ? 'bg-amber-950/70 text-amber-300' : 'bg-[#904D00]/15 text-[#904D00]',
    };
  }
  return {
    label: 'Active',
    cls: isDark ? 'bg-emerald-950/70 text-emerald-300' : 'bg-[#A3EFCD] text-[#006D30]',
  };
}

export function ProfileSettingsPanel({
  profile,
  session,
  role,
  branchLabel,
  isDark,
  updatePreferences,
  notificationPrefs,
  clinicalMode,
  onChangeClinicalMode,
  refreshProfile,
  onLogout,
}) {
  const [section, setSection] = useState('profile'); // 'profile' | 'security' | 'preferences'

  // My Profile state
  const [fullName, setFullName] = useState(profile?.full_name || '');
  const [contactNumber, setContactNumber] = useState(profile?.contact_number || '');
  const [avatarColor, setAvatarColor] = useState(profile?.avatar_color || '#118AB2');
  const [prcNumber, setPrcNumber] = useState(profile?.prc_license_number || '');
  const [prcExpiry, setPrcExpiry] = useState(profile?.prc_expiry_date || '');
  const [profileSaving, setProfileSaving] = useState(false);
  const [profileMsg, setProfileMsg] = useState(null);

  // Account & Security state
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [passwordStatus, setPasswordStatus] = useState(null);
  const [passwordSaving, setPasswordSaving] = useState(false);

  const [newEmail, setNewEmail] = useState(profile?.email || '');
  const [emailStatus, setEmailStatus] = useState(null);
  const [emailSaving, setEmailSaving] = useState(false);

  // Workspace preferences state
  const [tableDensity, setTableDensity] = useState(profile?.table_density || 'comfortable');
  const [prefsNotice, setPrefsNotice] = useState('');
  const prefsTimerRef = useRef(null);

  useEffect(() => {
    setFullName(profile?.full_name || '');
    setContactNumber(profile?.contact_number || '');
    setAvatarColor(profile?.avatar_color || '#118AB2');
    setPrcNumber(profile?.prc_license_number || '');
    setPrcExpiry(profile?.prc_expiry_date || '');
    setNewEmail(profile?.email || '');
    setTableDensity(profile?.table_density || 'comfortable');
  }, [
    profile?.id,
    profile?.updated_at,
    profile?.full_name,
    profile?.contact_number,
    profile?.avatar_color,
    profile?.prc_license_number,
    profile?.prc_expiry_date,
    profile?.email,
    profile?.table_density,
  ]);

  useEffect(() => {
    return () => {
      if (prefsTimerRef.current) {
        clearTimeout(prefsTimerRef.current);
      }
    };
  }, []);

  const prcCompliance = getPrcCompliance(prcExpiry, isDark);
  const lastSignIn = session?.user?.last_sign_in_at
    ? new Date(session.user.last_sign_in_at).toLocaleString('en-PH', {
        month: 'short',
        day: 'numeric',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
      })
    : 'Current Session';

  const cardClass = `rounded-xl border vco-transition ${
    isDark
      ? 'border-slate-700 bg-[#1E293B] text-slate-100'
      : 'border-[#C4C6CF] bg-white text-[#00142F]'
  }`;

  const inputClass = `w-full rounded-lg border px-3.5 py-2.5 text-sm font-medium vco-transition focus:border-[#118AB2] focus:outline-none ${
    isDark
      ? 'border-slate-700 bg-slate-900 text-slate-100'
      : 'border-[#C4C6CF] bg-[#FAF9FC] text-[#00142F] focus:bg-white'
  }`;

  const handleSaveProfile = async (e) => {
    e.preventDefault();
    setProfileSaving(true);
    setProfileMsg(null);
    try {
      await updateMyStaffProfile({
        full_name: fullName.trim(),
        contact_number: contactNumber.trim(),
        avatar_color: avatarColor,
        prc_license_number: prcNumber.trim(),
        prc_expiry_date: prcExpiry || null,
      });
      await refreshProfile?.();
      setProfileMsg({ type: 'success', text: 'Profile and clinical credentials updated.' });
    } catch (err) {
      setProfileMsg({ type: 'error', text: err?.message || 'Failed to update profile.' });
    } finally {
      setProfileSaving(false);
    }
  };

  const handlePasswordChange = async (e) => {
    e.preventDefault();
    setPasswordStatus(null);
    if (!newPassword || newPassword.length < 8) {
      setPasswordStatus({ type: 'error', text: 'New password must be at least 8 characters.' });
      return;
    }
    if (newPassword !== confirmPassword) {
      setPasswordStatus({ type: 'error', text: 'New password and confirmation do not match.' });
      return;
    }
    setPasswordSaving(true);
    try {
      const {
        data: { session: currentSession },
      } = await supabase.auth.getSession();
      const accessToken = currentSession?.access_token;
      if (!accessToken) {
        throw new Error('Your session has expired. Please sign in again.');
      }

      const resp = await fetch('/api/v1/account/profile', {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify({ new_password: newPassword }),
      });

      const payload = await resp.json().catch(() => ({}));
      if (!resp.ok) {
        throw new Error(payload?.error || 'Failed to update password.');
      }

      await refreshProfile?.();
      setNewPassword('');
      setConfirmPassword('');
      setPasswordStatus({
        type: 'success',
        text: 'Password updated cleanly in Supabase Auth.',
      });
    } catch (err) {
      setPasswordStatus({ type: 'error', text: err?.message || 'Failed to update password.' });
    } finally {
      setPasswordSaving(false);
    }
  };

  const handleEmailChange = async (e) => {
    e.preventDefault();
    setEmailStatus(null);
    const trimmed = newEmail.trim().toLowerCase();
    if (!trimmed || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
      setEmailStatus({ type: 'error', text: 'Please enter a valid email address.' });
      return;
    }
    if (trimmed === String(profile?.email || '').toLowerCase()) {
      setEmailStatus({ type: 'error', text: 'Enter a different email address to update.' });
      return;
    }
    setEmailSaving(true);
    try {
      const { error } = await supabase.auth.updateUser({ email: trimmed });
      if (error) throw error;
      setEmailStatus({
        type: 'success',
        text: 'Confirmation link sent to your new email address.',
      });
    } catch (err) {
      setEmailStatus({ type: 'error', text: err?.message || 'Failed to request email change.' });
    } finally {
      setEmailSaving(false);
    }
  };

  const handleDensityChange = async (nextDensity) => {
    setTableDensity(nextDensity);
    try {
      await updateMyStaffProfile({ table_density: nextDensity });
      await refreshProfile?.();
      setPrefsNotice(`Table density set to ${nextDensity}.`);
      if (prefsTimerRef.current) clearTimeout(prefsTimerRef.current);
      prefsTimerRef.current = setTimeout(() => setPrefsNotice(''), 2200);
    } catch {
      // Keep local selection
    }
  };

  const handleToggleNotif = async (key) => {
    const nextPrefs = {
      ...notificationPrefs,
      [key]: !notificationPrefs?.[key],
    };
    await updatePreferences?.({ notification_prefs: nextPrefs });
    setPrefsNotice('Notification preferences saved.');
    if (prefsTimerRef.current) clearTimeout(prefsTimerRef.current);
    prefsTimerRef.current = setTimeout(() => setPrefsNotice(''), 2200);
  };

  return (
    <div className="vco-ops mx-auto max-w-5xl space-y-6">
      {/* Identity Hero Header */}
      <div className={`${cardClass} flex flex-wrap items-center justify-between gap-4 p-6`}>
        <div className="flex items-center gap-4">
          <div
            style={{ backgroundColor: avatarColor }}
            className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl text-lg font-extrabold text-white shadow-xs"
          >
            {getInitials(fullName || profile?.full_name, profile?.email)}
          </div>
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="vco-display text-xl font-bold sm:text-2xl">
                {profile?.full_name || profile?.email || 'Clinical Staff'}
              </h1>
              <span className="rounded-full bg-[#118AB2]/15 px-2.5 py-0.5 text-[11px] font-bold uppercase text-[#118AB2]">
                {role || 'staff'}
              </span>
            </div>
            <p className="mt-0.5 text-xs opacity-75">
              {role === ROLES.ADMIN ? 'All Branches (Global)' : branchLabel} ·{' '}
              <span className="vco-mono">{profile?.email}</span>
            </p>
          </div>
        </div>

        <div className="flex flex-wrap gap-1.5">
          {[
            { id: 'profile', label: 'My Profile', icon: User },
            { id: 'security', label: 'Account & Security', icon: KeyRound },
            { id: 'preferences', label: 'Workspace Preferences', icon: SlidersHorizontal },
          ].map(({ id, label, icon: Icon }) => (
            <button
              key={id}
              type="button"
              onClick={() => setSection(id)}
              className={`inline-flex items-center gap-1.5 rounded-lg px-3.5 py-2 text-xs font-bold vco-transition ${
                section === id
                  ? 'bg-[#00142F] text-white'
                  : isDark
                    ? 'bg-slate-800 text-slate-200 hover:bg-slate-700'
                    : 'bg-[#F5F3F6] text-[#00142F] hover:bg-[#C4C6CF]/40'
              }`}
            >
              <Icon className="h-3.5 w-3.5" />
              <span>{label}</span>
            </button>
          ))}
        </div>
      </div>

      {/* SECTION 1: MY PROFILE */}
      {section === 'profile' && (
        <form onSubmit={handleSaveProfile} className={`${cardClass} space-y-5 p-6`}>
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[#C4C6CF]/60 pb-3">
            <div>
              <h2 className="vco-display text-lg font-bold">My Profile &amp; Clinical Credentials</h2>
              <p className="text-xs opacity-75">
                Changes persist directly to Supabase and update across your workspace immediately.
              </p>
            </div>
            <span className={`inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-bold ${prcCompliance.cls}`}>
              <Award className="h-3.5 w-3.5" />
              <span>PRC: {prcCompliance.label}</span>
            </span>
          </div>

          {/* Avatar Color Selector */}
          <div>
            <label className="mb-2 block text-xs font-bold uppercase tracking-wider opacity-75">
              Avatar Badge Color
            </label>
            <div className="flex flex-wrap items-center gap-2.5">
              {AVATAR_COLORS.map((hex) => (
                <button
                  key={hex}
                  type="button"
                  onClick={() => setAvatarColor(hex)}
                  style={{ backgroundColor: hex }}
                  aria-label={`Select avatar color ${hex}`}
                  className={`h-8 w-8 rounded-full transition ${
                    avatarColor === hex ? 'ring-2 ring-[#7CD5C7] ring-offset-2' : 'opacity-80 hover:opacity-100'
                  }`}
                />
              ))}
            </div>
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div>
              <label htmlFor="profile-full-name" className="mb-1 block text-xs font-bold">
                Full Name
              </label>
              <input
                id="profile-full-name"
                type="text"
                required
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                className={inputClass}
              />
            </div>
            <div>
              <label htmlFor="profile-contact-number" className="mb-1 block text-xs font-bold">
                Contact Number
              </label>
              <input
                id="profile-contact-number"
                type="tel"
                placeholder="09XX XXX XXXX"
                value={contactNumber}
                onChange={(e) => setContactNumber(e.target.value)}
                className={`${inputClass} vco-mono`}
              />
            </div>
            <div>
              <label htmlFor="profile-assigned-role" className="mb-1 block text-xs font-bold">
                Assigned Role (Read-Only)
              </label>
              <input
                id="profile-assigned-role"
                type="text"
                disabled
                value={String(role || '').toUpperCase()}
                className={`${inputClass} opacity-65`}
              />
            </div>
            <div>
              <label htmlFor="profile-assigned-branch" className="mb-1 block text-xs font-bold">
                Assigned Branch (Read-Only)
              </label>
              <input
                id="profile-assigned-branch"
                type="text"
                disabled
                value={role === ROLES.ADMIN ? 'All Branches (Global)' : branchLabel}
                className={`${inputClass} opacity-65`}
              />
            </div>
            <div>
              <label htmlFor="profile-prc-number" className="mb-1 block text-xs font-bold">
                PRC License Number
              </label>
              <input
                id="profile-prc-number"
                type="text"
                placeholder="PRC-0892341"
                value={prcNumber}
                onChange={(e) => setPrcNumber(e.target.value)}
                className={`${inputClass} vco-mono`}
              />
            </div>
            <div>
              <label htmlFor="profile-prc-expiry" className="mb-1 block text-xs font-bold">
                PRC Expiry Date
              </label>
              <input
                id="profile-prc-expiry"
                type="date"
                value={prcExpiry}
                onChange={(e) => setPrcExpiry(e.target.value)}
                className={`${inputClass} vco-mono`}
              />
            </div>
          </div>

          {profileMsg && (
            <div
              className={`flex items-center gap-2 rounded-lg border px-3.5 py-2.5 text-xs font-bold ${
                profileMsg.type === 'success'
                  ? 'border-[#006D30]/40 bg-[#A3EFCD]/35 text-[#006D30]'
                  : 'border-[#BA1A1A]/40 bg-[#BA1A1A]/10 text-[#BA1A1A]'
              }`}
            >
              {profileMsg.type === 'success' ? (
                <CheckCircle2 className="h-4 w-4 shrink-0" />
              ) : (
                <AlertTriangle className="h-4 w-4 shrink-0" />
              )}
              <span>{profileMsg.text}</span>
            </div>
          )}

          <div className="flex justify-end">
            <button
              type="submit"
              disabled={profileSaving}
              className="inline-flex min-h-[42px] items-center gap-2 rounded-lg bg-[#00142F] px-5 py-2 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
            >
              <Save className="h-4 w-4" />
              <span>{profileSaving ? 'Saving Profile...' : 'Save Profile Changes'}</span>
            </button>
          </div>
        </form>
      )}

      {/* SECTION 2: ACCOUNT & SECURITY */}
      {section === 'security' && (
        <div className="grid gap-6 lg:grid-cols-2">
          <form onSubmit={handlePasswordChange} className={`${cardClass} space-y-4 p-6`}>
            <div className="border-b border-[#C4C6CF]/60 pb-3">
              <h2 className="vco-display text-lg font-bold">Change Password</h2>
              <p className="text-xs opacity-75">
                Minimum 8 characters. Updates your Supabase Auth credentials immediately.
              </p>
            </div>
            <div>
              <label htmlFor="security-new-password" className="mb-1 block text-xs font-bold">
                New Password
              </label>
              <input
                id="security-new-password"
                type="password"
                required
                minLength={8}
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                className={inputClass}
              />
            </div>
            <div>
              <label htmlFor="security-confirm-password" className="mb-1 block text-xs font-bold">
                Confirm New Password
              </label>
              <input
                id="security-confirm-password"
                type="password"
                required
                minLength={8}
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
                className={inputClass}
              />
            </div>
            {passwordStatus && (
              <p
                className={`text-xs font-bold ${
                  passwordStatus.type === 'success' ? 'text-[#006D30]' : 'text-[#BA1A1A]'
                }`}
              >
                {passwordStatus.text}
              </p>
            )}
            <button
              type="submit"
              disabled={passwordSaving}
              className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
            >
              <ShieldCheck className="h-4 w-4" />
              <span>{passwordSaving ? 'Updating Password...' : 'Update Password'}</span>
            </button>
          </form>

          <div className="space-y-6">
            <form onSubmit={handleEmailChange} className={`${cardClass} space-y-3 p-6`}>
              <h2 className="vco-display text-base font-bold">Login Email Address</h2>
              <p className="text-xs opacity-75">
                Changing your email sends a verification link to confirm ownership.
              </p>
              <label htmlFor="security-login-email" className="sr-only">
                Login Email Address
              </label>
              <input
                id="security-login-email"
                type="email"
                value={newEmail}
                onChange={(e) => setNewEmail(e.target.value)}
                className={inputClass}
              />
              {emailStatus && (
                <p
                  className={`text-xs font-bold ${
                    emailStatus.type === 'success' ? 'text-[#006D30]' : 'text-[#BA1A1A]'
                  }`}
                >
                  {emailStatus.text}
                </p>
              )}
              <button
                type="submit"
                disabled={emailSaving}
                className="rounded-lg border border-[#118AB2] px-4 py-2 text-xs font-bold text-[#118AB2] hover:bg-[#118AB2] hover:text-white disabled:opacity-50"
              >
                {emailSaving ? 'Sending...' : 'Request Email Update'}
              </button>
            </form>

            <div className={`${cardClass} flex items-center justify-between gap-3 p-5`}>
              <div>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">Last Sign-In</p>
                <p className="vco-mono mt-0.5 text-xs font-semibold">{lastSignIn}</p>
              </div>
              <button
                type="button"
                onClick={onLogout}
                className="inline-flex items-center gap-1.5 rounded-lg border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-4 py-2 text-xs font-bold text-[#BA1A1A] hover:bg-[#BA1A1A] hover:text-white"
              >
                <LogOut className="h-4 w-4" />
                <span>Log Out</span>
              </button>
            </div>
          </div>
        </div>
      )}

      {/* SECTION 3: APPEARANCE & WORKSPACE PREFERENCES */}
      {section === 'preferences' && (
        <div className="space-y-5">
          {prefsNotice && (
            <div className="rounded-lg border border-[#006D30]/40 bg-[#A3EFCD]/35 px-4 py-2.5 text-xs font-bold text-[#006D30]">
              {prefsNotice}
            </div>
          )}

          {/* Clinical Mode Toggle for Nurse/Doctor/Franchise */}
          {(role === ROLES.NURSE || role === ROLES.DOCTOR || role === ROLES.FRANCHISE) && (
            <div className={`${cardClass} flex flex-wrap items-center justify-between gap-4 p-6`}>
              <div>
                <span className="inline-flex items-center gap-1 text-[11px] font-bold uppercase tracking-wider text-[#118AB2]">
                  <Stethoscope className="h-3.5 w-3.5" />
                  <span>Unified Clinical Workspace Mode</span>
                </span>
                <h2 className="mt-1 text-base font-bold">
                  {clinicalMode === 'doctor' ? 'Doctor Mode Active' : 'Nurse Mode (Default)'}
                </h2>
                <p className="text-xs opacity-75">
                  Switch between Nurse tools and Doctor Clinical Decision Support while staying strictly locked to {branchLabel}.
                </p>
              </div>
              <div
                className={`inline-flex rounded-lg border p-1 ${
                  isDark
                    ? 'border-slate-700 bg-slate-900'
                    : 'border-[#C4C6CF] bg-[#F5F3F6]'
                }`}
              >
                <button
                  type="button"
                  onClick={() => onChangeClinicalMode?.('nurse')}
                  className={`rounded-md px-3.5 py-1.5 text-xs font-bold ${
                    clinicalMode !== 'doctor'
                      ? 'bg-[#00142F] text-white'
                      : isDark
                        ? 'text-slate-300 hover:text-white'
                        : 'text-[#00142F]/75'
                  }`}
                >
                  Nurse Mode
                </button>
                <button
                  type="button"
                  onClick={() => onChangeClinicalMode?.('doctor')}
                  className={`rounded-md px-3.5 py-1.5 text-xs font-bold ${
                    clinicalMode === 'doctor'
                      ? 'bg-[#1B6B50] text-white'
                      : isDark
                        ? 'text-slate-300 hover:text-white'
                        : 'text-[#00142F]/75'
                  }`}
                >
                  Doctor Mode
                </button>
              </div>
            </div>
          )}

          <div className="grid gap-6 md:grid-cols-2">
            <div className={`${cardClass} space-y-4 p-6`}>
              <h2 className="vco-display text-base font-bold">Theme &amp; Table Density</h2>
              <div className="flex items-center justify-between rounded-lg border border-[#C4C6CF]/70 p-3.5">
                <span className="text-xs font-bold">Workspace Appearance</span>
                <button
                  type="button"
                  onClick={() =>
                    updatePreferences?.({ theme_preference: isDark ? 'light' : 'dark' })
                  }
                  className="inline-flex items-center gap-1.5 rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
                >
                  {isDark ? <Sun className="h-3.5 w-3.5" /> : <Moon className="h-3.5 w-3.5" />}
                  <span>{isDark ? 'Dark Mode' : 'Light Mode'}</span>
                </button>
              </div>

              <div className="flex items-center justify-between rounded-lg border border-[#C4C6CF]/70 p-3.5">
                <span className="text-xs font-bold">Table Row Density</span>
                <div
                  className={`inline-flex rounded-lg border p-0.5 ${
                    isDark
                      ? 'border-slate-700 bg-slate-900'
                      : 'border-[#C4C6CF] bg-[#F5F3F6]'
                  }`}
                >
                  {['comfortable', 'compact'].map((mode) => (
                    <button
                      key={mode}
                      type="button"
                      onClick={() => handleDensityChange(mode)}
                      className={`rounded-md px-2.5 py-1 text-xs font-bold capitalize ${
                        tableDensity === mode
                          ? 'bg-[#00142F] text-white'
                          : isDark
                            ? 'text-slate-300 hover:text-white'
                            : 'text-[#00142F]/75'
                      }`}
                    >
                      {mode}
                    </button>
                  ))}
                </div>
              </div>
            </div>

            <div className={`${cardClass} space-y-3 p-6`}>
              <h2 className="vco-display flex items-center gap-2 text-base font-bold">
                <Bell className="h-4 w-4 text-[#118AB2]" />
                <span>In-App Alert Preferences</span>
              </h2>
              {[
                { key: 'critical_clinical', label: 'Critical Clinical & Cat III Alerts' },
                { key: 'cold_chain', label: 'Cold-Chain Temperature Breaches' },
                { key: 'inventory_alerts', label: 'Low Stock & FEFO Expiry Alerts' },
                { key: 'sound_alerts', label: 'Audio Chime on New Urgent Alert' },
              ].map(({ key, label }) => {
                const on = Boolean(notificationPrefs?.[key]);
                return (
                  <button
                    key={key}
                    type="button"
                    role="switch"
                    aria-checked={on}
                    onClick={() => handleToggleNotif(key)}
                    className="flex w-full items-center justify-between rounded-lg border border-[#C4C6CF]/70 px-3.5 py-2.5 text-xs font-bold"
                  >
                    <span>{label}</span>
                    <span
                      className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                        on ? 'bg-[#006D30] text-white' : 'bg-[#C4C6CF] text-[#00142F]'
                      }`}
                    >
                      {on ? 'ON' : 'OFF'}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

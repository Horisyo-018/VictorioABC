import { useEffect, useRef, useState } from 'react';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import {
  ShieldAlert,
  ShieldCheck,
  Lock,
  Mail,
  Eye,
  EyeOff,
  ArrowLeft,
  ArrowRight,
  Building2,
  Stethoscope,
  AlertCircle,
  Loader2,
  HeartHandshake,
  MapPin,
} from 'lucide-react';
import {
  useAuth,
  getRoleHome,
  BRANCH_SWITCH_SIGNOUT_MESSAGE,
} from '../context/AuthContext';
import { useBranch } from '../context/BranchContext';
import { formatBranchLabel } from '../config/branches';
import { supabaseConfigWarning } from '../lib/supabase';
import { PagePetBackground } from '../components/PagePetBackground';
import { BufferLoader } from '../components/ui/BufferLoader';
import { usePageMeta } from '../hooks/usePageMeta';
import { getRouteSeo } from '../config/seoRoutes';

export function LoginPage() {
  usePageMeta(getRouteSeo('/staff-login'));

  const {
    isAuthenticated,
    role,
    isSupabaseConfigured,
    authError,
    bufferMessage,
    bufferSubmessage,
    clearAuthError,
    signIn,
  } = useAuth();
  const { branches, selectedPublicBranch, syncBranchSilently } = useBranch();
  const navigate = useNavigate();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [fieldErrors, setFieldErrors] = useState({ email: '', password: '' });
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');

  const prevBranchSlugRef = useRef(selectedPublicBranch?.slug);

  useEffect(() => {
    if (
      prevBranchSlugRef.current &&
      selectedPublicBranch?.slug &&
      prevBranchSlugRef.current !== selectedPublicBranch.slug
    ) {
      setError('');
      if (authError && authError !== BRANCH_SWITCH_SIGNOUT_MESSAGE) {
        clearAuthError();
      }
    }
    prevBranchSlugRef.current = selectedPublicBranch?.slug;
  }, [selectedPublicBranch?.slug, authError, clearAuthError]);

  if (isAuthenticated && !submitting && !bufferMessage) {
    return <Navigate to={getRoleHome(role)} replace />;
  }

  const branchSubtext =
    selectedPublicBranch?.branchLabel || formatBranchLabel(selectedPublicBranch);
  const visibleError = error || authError;

  const trustHighlights = [
    {
      icon: Stethoscope,
      title: 'Unified Clinical Workspace',
      detail:
        'Seamless Nurse & Physician tools for WHO Category I–III triage, ERIG/HRIG dosing, and 6-hour open-vial FEFO logs.',
    },
    {
      icon: Building2,
      title: `${branches.length} Official Clinic Branches`,
      detail:
        'Branch-locked clinical sessions and centralized real-time inventory & cold-chain oversight.',
    },
    {
      icon: Lock,
      title: 'RA 10173 Protected Records',
      detail:
        'Encrypted patient & PRC credentials with immutable clinical audit trails.',
    },
  ];

  const validateFields = () => {
    const nextErrors = { email: '', password: '' };
    const trimmedEmail = email.trim();
    if (!trimmedEmail) {
      nextErrors.email = 'Please enter your staff email address.';
    } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail)) {
      nextErrors.email = 'Please enter a valid email address (e.g., name@victorioabc.ph).';
    }
    if (!password) {
      nextErrors.password = 'Please enter your account password.';
    } else if (password.length < 6) {
      nextErrors.password = 'Password must be at least 6 characters.';
    }
    setFieldErrors(nextErrors);
    return !nextErrors.email && !nextErrors.password;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    clearAuthError();
    if (!validateFields()) return;

    setSubmitting(true);
    try {
      const result = await signIn(
        email.trim(),
        password,
        selectedPublicBranch,
        branches
      );
      if (!result || result.ok === false) {
        setError(
          result?.error ||
            'Invalid email or password. Please check your credentials and try again.'
        );
        return;
      }
      if (result.assignedBranch?.id) {
        syncBranchSilently(result.assignedBranch.id);
      }
      navigate(getRoleHome(result.role), {
        replace: true,
        state: result.rerouteNotice || undefined,
      });
    } catch (err) {
      setError(
        err?.message ||
          'Invalid email or password. Please check your credentials and try again.'
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="vco-ops relative min-h-screen bg-[#FAF9FC] px-4 py-6 text-[#00142F] sm:px-6 sm:py-10 lg:flex lg:items-center lg:justify-center">
      {bufferMessage && (
        <BufferLoader
          message={bufferMessage}
          submessage={bufferSubmessage || undefined}
        />
      )}
      <PagePetBackground />

      <div className="relative z-10 mx-auto w-full max-w-5xl space-y-5">
        {/* Top Navigation Strip */}
        <div className="flex flex-wrap items-center justify-between gap-2">
          <Link
            to="/"
            data-testid="back-to-main-website-top"
            className="inline-flex min-h-[42px] items-center gap-2 rounded-xl border border-[#C4C6CF]/80 bg-white/95 px-4 py-2 text-xs font-bold text-[#00142F] transition hover:border-[#118AB2] hover:text-[#118AB2] focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2]/30"
          >
            <ArrowLeft className="h-4 w-4" />
            <span>Back to Main Website</span>
          </Link>

          <Link
            to="/privacy-policy"
            className="inline-flex min-h-[42px] items-center gap-1.5 rounded-xl border border-[#C4C6CF]/80 bg-white/95 px-3.5 py-2 text-xs font-bold text-[#464B71] transition hover:border-[#118AB2] hover:text-[#118AB2]"
          >
            <ShieldCheck className="h-4 w-4 text-[#118AB2]" />
            <span>RA 10173 Privacy Policy</span>
          </Link>
        </div>

        {/* Mobile Compact Branded Header (< lg) */}
        <div className="rounded-2xl bg-gradient-to-r from-[#00142F] to-[#464B71] p-4 text-white shadow-md lg:hidden">
          <div className="flex items-center gap-3">
            <img
              src="/victorio_logo.jpg"
              alt="Victorio Animal Bite Center Logo"
              className="h-12 w-12 shrink-0 rounded-full border-2 border-[#7CD5C7] bg-white object-cover"
            />
            <div className="min-w-0">
              <p className="vco-display text-base font-bold text-white">
                Victorio Animal Bite Center
              </p>
              <p className="flex items-center gap-1 text-xs font-medium text-[#7CD5C7]">
                <MapPin className="h-3.5 w-3.5 shrink-0" />
                <span className="truncate">{branchSubtext}</span>
              </p>
            </div>
          </div>
        </div>

        {/* Main 2-Column Executive Split Card */}
        <div className="overflow-hidden rounded-3xl border border-[#C4C6CF]/90 bg-white shadow-[0_20px_50px_rgba(0,20,47,0.08)] lg:grid lg:grid-cols-12">
          {/* Left Executive Brand Panel */}
          <div className="relative hidden overflow-hidden bg-gradient-to-br from-[#00142F] via-[#1B2B4B] to-[#464B71] p-9 text-white lg:col-span-5 lg:flex lg:flex-col lg:justify-between xl:p-11">
            <div
              aria-hidden="true"
              className="pointer-events-none select-none absolute -bottom-24 -right-24 h-72 w-72 rounded-full blur-3xl"
              style={{
                background:
                  'radial-gradient(circle, rgba(124,213,199,0.28) 0%, rgba(17,138,178,0.12) 50%, transparent 75%)',
              }}
            />

            <div className="relative z-10 space-y-8">
              {/* Brand Emblem & Active Branch Pill */}
              <div className="space-y-4">
                <div className="flex items-center gap-3.5">
                  <div className="h-16 w-16 shrink-0 rounded-full border-[2.5px] border-[#7CD5C7] bg-white p-0.5 shadow-lg">
                    <img
                      src="/victorio_logo.jpg"
                      alt="Victorio Animal Bite Center Logo"
                      className="h-full w-full rounded-full object-cover"
                    />
                  </div>
                  <div>
                    <h2 className="vco-display text-xl font-bold leading-tight text-white">
                      Victorio ABC
                    </h2>
                    <p className="text-xs font-semibold text-[#7CD5C7]">
                      Clinical Operations Portal
                    </p>
                  </div>
                </div>

                <div
                  data-testid="login-branch-subtext"
                  className="inline-flex items-center gap-2 rounded-full border border-[#7CD5C7]/40 bg-white/10 px-3.5 py-1.5 text-xs font-semibold text-white/95 backdrop-blur-xs"
                >
                  <span className="h-2 w-2 rounded-full bg-[#7CD5C7]" />
                  <span>{branchSubtext}</span>
                </div>
              </div>

              {/* Clean Clinical Capability Highlights */}
              <div className="space-y-4">
                {trustHighlights.map(({ icon: Icon, title, detail }) => (
                  <div
                    key={title}
                    className="flex items-start gap-3.5 rounded-2xl border border-white/10 bg-white/[0.05] p-3.5"
                  >
                    <div className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#7CD5C7]/15 text-[#7CD5C7]">
                      <Icon className="h-4 w-4" />
                    </div>
                    <div>
                      <h3 className="text-xs font-bold text-white">{title}</h3>
                      <p className="mt-0.5 text-[11px] leading-relaxed text-white/75">
                        {detail}
                      </p>
                    </div>
                  </div>
                ))}
              </div>
            </div>

            <div className="relative z-10 mt-8 border-t border-white/10 pt-4 text-[11px] text-white/65">
              Protected under Republic Act No. 10173 (Data Privacy Act of 2012).
            </div>
          </div>

          {/* Right Authentication Panel */}
          <div className="flex flex-col justify-between p-6 sm:p-9 lg:col-span-7 xl:p-12">
            <div>
              <div className="space-y-1.5">
                <span className="inline-flex items-center gap-1.5 rounded-full bg-[#118AB2]/10 px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-[#118AB2]">
                  <Lock className="h-3 w-3" />
                  <span>Staff Portal</span>
                </span>
                <h1 className="vco-display pt-1 text-2xl font-bold tracking-tight text-[#00142F] sm:text-3xl">
                  Sign in to your workspace
                </h1>
                <p className="text-xs text-[#464B71]/80 sm:text-sm">
                  Active branch session:{' '}
                  <strong className="font-bold text-[#118AB2]">{branchSubtext}</strong>
                </p>
              </div>

              {!isSupabaseConfigured && (
                <div
                  role="alert"
                  className="mt-5 flex items-start gap-2.5 rounded-xl border border-amber-300 bg-amber-50 p-3.5 text-xs text-amber-900"
                >
                  <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0 text-amber-700" />
                  <span>{supabaseConfigWarning}</span>
                </div>
              )}

              <form onSubmit={handleSubmit} noValidate className="mt-7 space-y-5">
                <div className="space-y-1.5">
                  <label
                    htmlFor="email"
                    className="block text-xs font-bold uppercase tracking-wider text-[#464B71]"
                  >
                    Staff Email Address
                  </label>
                  <div className="relative">
                    <Mail className="pointer-events-none absolute left-3.5 top-3.5 h-5 w-5 text-[#464B71]/55" />
                    <input
                      id="email"
                      type="email"
                      autoComplete="email"
                      required
                      placeholder="name@victorioabc.ph or yourname@gmail.com"
                      value={email}
                      onChange={(e) => {
                        setEmail(e.target.value);
                        if (fieldErrors.email) setFieldErrors({ ...fieldErrors, email: '' });
                        if (error) setError('');
                        if (authError) clearAuthError();
                      }}
                      aria-invalid={Boolean(fieldErrors.email)}
                      aria-describedby={fieldErrors.email ? 'email-error' : undefined}
                      className={`min-h-[48px] w-full rounded-xl border bg-[#FAF9FC] py-3 pl-11 pr-4 text-sm font-semibold text-[#00142F] placeholder-[#464B71]/45 transition focus:bg-white focus:outline-none focus:ring-4 ${
                        fieldErrors.email
                          ? 'border-red-500 focus:border-red-600 focus:ring-red-200'
                          : 'border-[#C4C6CF] focus:border-[#118AB2] focus:ring-[#118AB2]/20'
                      }`}
                    />
                  </div>
                  {fieldErrors.email && (
                    <p id="email-error" className="text-xs font-bold text-red-600">
                      {fieldErrors.email}
                    </p>
                  )}
                </div>

                <div className="space-y-1.5">
                  <label
                    htmlFor="password"
                    className="block text-xs font-bold uppercase tracking-wider text-[#464B71]"
                  >
                    Password
                  </label>
                  <div className="relative">
                    <Lock className="pointer-events-none absolute left-3.5 top-3.5 h-5 w-5 text-[#464B71]/55" />
                    <input
                      id="password"
                      type={showPassword ? 'text' : 'password'}
                      autoComplete="current-password"
                      required
                      placeholder="Enter your password"
                      value={password}
                      onChange={(e) => {
                        setPassword(e.target.value);
                        if (fieldErrors.password) {
                          setFieldErrors({ ...fieldErrors, password: '' });
                        }
                        if (error) setError('');
                        if (authError) clearAuthError();
                      }}
                      aria-invalid={Boolean(fieldErrors.password)}
                      aria-describedby={fieldErrors.password ? 'password-error' : undefined}
                      className={`min-h-[48px] w-full rounded-xl border bg-[#FAF9FC] py-3 pl-11 pr-14 text-sm font-semibold text-[#00142F] placeholder-[#464B71]/45 transition focus:bg-white focus:outline-none focus:ring-4 ${
                        fieldErrors.password
                          ? 'border-red-500 focus:border-red-600 focus:ring-red-200'
                          : 'border-[#C4C6CF] focus:border-[#118AB2] focus:ring-[#118AB2]/20'
                      }`}
                    />
                    <button
                      type="button"
                      onClick={() => setShowPassword((prev) => !prev)}
                      aria-label={showPassword ? 'Hide password' : 'Show password'}
                      className="absolute right-1.5 top-1.5 inline-flex min-h-[38px] min-w-[38px] items-center justify-center rounded-lg text-[#464B71]/70 transition hover:bg-[#F5F3F6] hover:text-[#00142F] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#118AB2]"
                    >
                      {showPassword ? (
                        <EyeOff className="h-5 w-5" />
                      ) : (
                        <Eye className="h-5 w-5" />
                      )}
                    </button>
                  </div>
                  {fieldErrors.password && (
                    <p id="password-error" className="text-xs font-bold text-red-600">
                      {fieldErrors.password}
                    </p>
                  )}
                </div>

                {visibleError && (
                  <div
                    role="alert"
                    aria-live="assertive"
                    data-testid="login-error-alert"
                    className="flex items-start gap-3 rounded-xl border-2 border-[#BA1A1A] bg-[#BA1A1A]/5 px-4 py-3.5 text-[#BA1A1A]"
                  >
                    <AlertCircle className="mt-0.5 h-5 w-5 shrink-0 text-[#BA1A1A]" />
                    <div className="min-w-0 space-y-0.5">
                      <p className="text-xs font-extrabold uppercase tracking-wide">
                        Sign-In Failed
                      </p>
                      <p className="text-xs font-bold leading-snug sm:text-sm">
                        {visibleError}
                      </p>
                    </div>
                  </div>
                )}

                <button
                  type="submit"
                  disabled={submitting || !isSupabaseConfigured}
                  className="flex min-h-[50px] w-full items-center justify-center gap-2 rounded-xl bg-[#00142F] px-5 py-3 text-sm font-bold text-white shadow-sm transition hover:bg-[#0F294A] focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2]/35 active:scale-[0.99] disabled:cursor-not-allowed disabled:opacity-60"
                >
                  {submitting ? (
                    <>
                      <Loader2 className="h-5 w-5 animate-spin" />
                      <span>Signing you in...</span>
                    </>
                  ) : (
                    <>
                      <span>Sign In to Workspace</span>
                      <ArrowRight className="h-4 w-4 text-[#7CD5C7]" />
                    </>
                  )}
                </button>
              </form>
            </div>

            {/* Bottom Links: Return Home + Partner With Us */}
            <div className="mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-[#C4C6CF]/60 pt-5 text-xs">
              <Link
                to="/"
                data-testid="back-to-main-website-bottom"
                className="inline-flex items-center gap-1.5 font-bold text-[#464B71] transition hover:text-[#118AB2] hover:underline"
              >
                <ArrowLeft className="h-3.5 w-3.5" />
                <span>Back to Main Website</span>
              </Link>

              <Link
                to="/partner-with-us"
                data-testid="login-partner-with-us-link"
                className="inline-flex items-center gap-1.5 rounded-full border border-[#118AB2]/35 bg-[#118AB2]/10 px-3.5 py-1.5 font-extrabold text-[#118AB2] transition hover:border-[#118AB2] hover:bg-[#118AB2] hover:text-white"
              >
                <HeartHandshake className="h-3.5 w-3.5" />
                <span>Partner With Us</span>
                <ArrowRight className="h-3.5 w-3.5" />
              </Link>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default LoginPage;

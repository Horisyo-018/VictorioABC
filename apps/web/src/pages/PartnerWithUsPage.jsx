import { useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { Turnstile } from '@marsidev/react-turnstile';
import {
  Stethoscope,
  Syringe,
  Building2,
  CheckCircle2,
  Mail,
  PhoneCall,
  User,
  BadgeCheck,
  Send,
  AlertTriangle,
  ArrowRight,
  ShieldCheck,
  Loader2,
} from 'lucide-react';
import { useBranch } from '../context/BranchContext';
import api from '../lib/api';
import { usePageMeta } from '../hooks/usePageMeta';
import { getRouteSeo } from '../config/seoRoutes';

const PARTNER_ROLES = [
  {
    id: 'nurse',
    title: 'Nurse (RN)',
    subtitle: 'Clinical vaccination & wound care staff',
    detail:
      'Deliver WHO-aligned PEP/PrEP immunizations, 6-hour open-vial FEFO logging, and cold-chain stewardship.',
    icon: Syringe,
  },
  {
    id: 'doctor',
    title: 'Doctor (MD)',
    subtitle: 'Attending physician & clinical consults',
    detail:
      'Verify Category I–III exposures, prescribe weight-based ERIG/HRIG dosing, and issue PRC-signed ABTP records.',
    icon: Stethoscope,
  },
  {
    id: 'franchise',
    title: 'Franchise / Branch Partner',
    subtitle: 'Open or operate an official Victorio ABC branch',
    detail:
      'Bring standardized DOH/WHO rabies care, cold-chain protocols, and digital QR continuity to your community.',
    icon: Building2,
  },
];

const ONBOARDING_STEPS = [
  {
    step: '01',
    title: 'Submit Gmail Application',
    desc: 'Choose Nurse, Doctor, or Franchise and provide your active @gmail.com address.',
  },
  {
    step: '02',
    title: 'Admin Review & Approval',
    desc: 'Victorio ABC Administration verifies your PRC license or proposed branch area.',
  },
  {
    step: '03',
    title: 'Receive Default Account & Customize',
    desc: 'Receive your temporary login credentials via Gmail, sign in, and set your personal password inside your dashboard.',
  },
];

export function PartnerWithUsPage() {
  usePageMeta(getRouteSeo('/partner-with-us'));

  const { branches } = useBranch();

  const [form, setForm] = useState({
    full_name: '',
    gmail: '',
    phone: '',
    partner_type: 'nurse',
    preferred_branch_id: '',
    proposed_location: '',
    prc_license_number: '',
    message: '',
  });
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');
  const [submittedRecord, setSubmittedRecord] = useState(null);
  const [turnstileToken, setTurnstileToken] = useState('');
  const turnstileRef = useRef(null);
  const turnstileSiteKey = (import.meta.env.VITE_TURNSTILE_SITE_KEY || '').trim();

  const isClinical = form.partner_type === 'nurse' || form.partner_type === 'doctor';

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');

    const fullName = form.full_name.trim();
    const gmail = form.gmail.trim().toLowerCase();
    const phone = form.phone.trim();

    if (!fullName) {
      setError('Please enter your full name.');
      return;
    }
    if (!/^[^\s@]+@gmail\.com$/i.test(gmail)) {
      setError(
        'Please enter a valid @gmail.com address where we can send your approval and default login credentials.'
      );
      return;
    }
    if (!phone || phone.replace(/\D/g, '').length < 10) {
      setError('Please enter a valid mobile or contact number.');
      return;
    }
    if (isClinical && !form.prc_license_number.trim()) {
      setError('PRC License Number is required for Nurse (RN) and Doctor (MD) applicants.');
      return;
    }
    if (form.partner_type === 'franchise' && !form.proposed_location.trim()) {
      setError('Please enter your proposed city or area for a Franchise / Branch Partnership.');
      return;
    }
    if (turnstileSiteKey && !turnstileToken) {
      setError('Please complete the human verification check before submitting.');
      return;
    }

    setSubmitting(true);
    try {
      const res = await api.post('/public/partner-applications', {
        full_name: fullName,
        gmail,
        phone,
        partner_type: form.partner_type,
        preferred_branch_id:
          isClinical && form.preferred_branch_id ? form.preferred_branch_id : null,
        proposed_location:
          form.partner_type === 'franchise' ? form.proposed_location.trim() : null,
        prc_license_number: isClinical ? form.prc_license_number.trim() : null,
        message: form.message.trim() || null,
        turnstile_token: turnstileToken || null,
      });

      turnstileRef.current?.reset();
      setTurnstileToken('');
      setSubmittedRecord(res?.data?.application || { full_name: fullName, gmail, partner_type: form.partner_type });
    } catch (err) {
      turnstileRef.current?.reset();
      setTurnstileToken('');
      setError(
        err?.userMessage ||
          err?.message ||
          'Unable to submit your application right now. Please try again.'
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="mx-auto max-w-6xl space-y-10 px-4 py-10 sm:px-6 lg:px-8">
      {/* Hero Banner */}
      <section className="rounded-3xl bg-[#464B71] p-7 text-white shadow-md sm:p-10">
        <span className="inline-flex items-center gap-1.5 rounded-full bg-white/10 px-3.5 py-1 text-xs font-extrabold text-[#7CD5C7]">
          <ShieldCheck className="h-3.5 w-3.5" />
          <span>Clinical Careers &amp; Branch Franchising</span>
        </span>
        <h1 className="mt-2.5 text-2xl font-extrabold sm:text-4xl">
          Partner With Victorio Animal Bite Center
        </h1>
        <p className="mt-2 max-w-3xl text-sm leading-relaxed text-white/85 sm:text-base">
          Join our expanding {branches.length}-branch anti-rabies care network as a licensed{' '}
          <strong className="text-[#7CD5C7]">Nurse (RN)</strong>,{' '}
          <strong className="text-[#7CD5C7]">Attending Doctor (MD)</strong>, or{' '}
          <strong className="text-[#7CD5C7]">Franchise / Branch Partner</strong>.
        </p>

        {/* 3-Step Visual Onboarding Summary */}
        <div className="mt-7 grid gap-4 md:grid-cols-3">
          {ONBOARDING_STEPS.map(({ step, title, desc }) => (
            <div
              key={step}
              className="rounded-2xl border border-white/15 bg-white/10 p-4 backdrop-blur-xs"
            >
              <span className="font-mono text-xs font-extrabold text-[#7CD5C7]">STEP {step}</span>
              <h2 className="mt-1 text-sm font-extrabold text-white">{title}</h2>
              <p className="mt-1 text-xs leading-relaxed text-white/80">{desc}</p>
            </div>
          ))}
        </div>
      </section>

      {submittedRecord ? (
        <section
          data-testid="partner-application-confirmation"
          className="rounded-3xl border-2 border-emerald-500/60 bg-white p-8 text-center shadow-sm sm:p-12"
        >
          <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-2xl bg-emerald-100 text-emerald-700">
            <CheckCircle2 className="h-8 w-8" />
          </div>
          <h2 className="mt-4 text-2xl font-extrabold text-[#464B71]">
            Application Received!
          </h2>
          <p className="mx-auto mt-2 max-w-xl text-sm leading-relaxed text-[#464B71]/85">
            Thank you, <strong>{submittedRecord.full_name}</strong>. Your{' '}
            <strong className="capitalize">{submittedRecord.partner_type}</strong> partnership
            application has been submitted for Administration review. Once approved, your default
            account credentials will be sent directly to{' '}
            <strong className="text-[#118AB2]">{submittedRecord.gmail}</strong> so you can sign in
            at the Staff Portal and customize your password and profile inside your dashboard.
          </p>
          <div className="mt-6 flex flex-wrap items-center justify-center gap-3">
            <Link
              to="/"
              className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[#464B71] px-5 py-2.5 text-xs font-extrabold text-white hover:bg-[#343857]"
            >
              <span>Return to Home</span>
              <ArrowRight className="h-4 w-4" />
            </Link>
            <Link
              to="/staff-login"
              className="inline-flex min-h-[44px] items-center gap-2 rounded-xl border border-[#118AB2] px-5 py-2.5 text-xs font-extrabold text-[#118AB2] hover:bg-[#118AB2]/10"
            >
              <span>Go to Staff Portal</span>
            </Link>
          </div>
        </section>
      ) : (
        <div className="space-y-8">
          {/* Interactive Partnership Role Selector Cards */}
          <section className="space-y-3">
            <h2 className="text-lg font-extrabold text-[#464B71]">
              1. Select Your Partnership Role
            </h2>
            <div className="grid gap-4 md:grid-cols-3">
              {PARTNER_ROLES.map(({ id, title, subtitle, detail, icon: Icon }) => {
                const selected = form.partner_type === id;
                return (
                  <button
                    key={id}
                    type="button"
                    data-testid={`partner-role-${id}`}
                    onClick={() => setForm((p) => ({ ...p, partner_type: id }))}
                    className={`flex flex-col rounded-2xl border-2 p-5 text-left transition ${
                      selected
                        ? 'border-[#118AB2] bg-[#EAFBF8]/70 shadow-sm ring-2 ring-[#7CD5C7]/50'
                        : 'border-[#DDDCD4] bg-white hover:border-[#118AB2]/60'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-2">
                      <div
                        className={`flex h-11 w-11 items-center justify-center rounded-xl ${
                          selected
                            ? 'bg-[#118AB2] text-white'
                            : 'bg-[#F2F2ED] text-[#464B71]'
                        }`}
                      >
                        <Icon className="h-5 w-5" />
                      </div>
                      {selected && (
                        <span className="rounded-full bg-[#118AB2] px-2.5 py-0.5 text-[10px] font-extrabold uppercase text-white">
                          Selected
                        </span>
                      )}
                    </div>
                    <h3 className="mt-3.5 text-base font-extrabold text-[#464B71]">{title}</h3>
                    <p className="text-xs font-bold text-[#118AB2]">{subtitle}</p>
                    <p className="mt-2 text-xs leading-relaxed text-[#464B71]/80">{detail}</p>
                  </button>
                );
              })}
            </div>
          </section>

          {/* Application Form */}
          <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs sm:p-8">
            <h2 className="text-lg font-extrabold text-[#464B71]">
              2. Complete Your Gmail Application
            </h2>
            <p className="mt-1 text-xs text-[#464B71]/75">
              Use an active <strong>@gmail.com</strong> address — your approval notice and default
              temporary credentials will be sent there once approved.
            </p>

            <form onSubmit={handleSubmit} noValidate className="mt-6 space-y-5">
              <div className="grid gap-4 sm:grid-cols-2">
                <div>
                  <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                    Full Name <span className="text-red-600">*</span>
                  </label>
                  <div className="relative">
                    <User className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-[#464B71]/55" />
                    <input
                      type="text"
                      required
                      placeholder="e.g. Dr. Maria Santos / Nurse Juan Dela Cruz"
                      value={form.full_name}
                      onChange={(e) => setForm((p) => ({ ...p, full_name: e.target.value }))}
                      className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 py-2.5 pl-10 pr-3 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                    />
                  </div>
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                    Gmail Address (@gmail.com) <span className="text-red-600">*</span>
                  </label>
                  <div className="relative">
                    <Mail className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-[#464B71]/55" />
                    <input
                      type="email"
                      required
                      placeholder="yourname@gmail.com"
                      value={form.gmail}
                      onChange={(e) => setForm((p) => ({ ...p, gmail: e.target.value }))}
                      className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 py-2.5 pl-10 pr-3 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                    />
                  </div>
                </div>

                <div>
                  <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                    Mobile / Contact Number <span className="text-red-600">*</span>
                  </label>
                  <div className="relative">
                    <PhoneCall className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-[#464B71]/55" />
                    <input
                      type="tel"
                      required
                      placeholder="09XX XXX XXXX"
                      value={form.phone}
                      onChange={(e) => setForm((p) => ({ ...p, phone: e.target.value }))}
                      className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 py-2.5 pl-10 pr-3 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                    />
                  </div>
                </div>

                {isClinical ? (
                  <div>
                    <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                      Preferred Clinic Branch
                    </label>
                    <select
                      value={form.preferred_branch_id}
                      onChange={(e) =>
                        setForm((p) => ({ ...p, preferred_branch_id: e.target.value }))
                      }
                      className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 px-3 py-2.5 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                    >
                      <option value="">Any Available Branch</option>
                      {branches.map((b) => (
                        <option key={b.id} value={b.id}>
                          {b.shortName}
                        </option>
                      ))}
                    </select>
                  </div>
                ) : (
                  <div>
                    <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                      Proposed City / Area <span className="text-red-600">*</span>
                    </label>
                    <input
                      type="text"
                      required
                      placeholder="e.g. Malolos, Bulacan / Fairview, QC"
                      value={form.proposed_location}
                      onChange={(e) =>
                        setForm((p) => ({ ...p, proposed_location: e.target.value }))
                      }
                      className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 px-3.5 py-2.5 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                    />
                  </div>
                )}

                {isClinical && (
                  <div className="sm:col-span-2">
                    <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                      PRC License Number <span className="text-red-600">*</span>
                    </label>
                    <div className="relative">
                      <BadgeCheck className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-[#464B71]/55" />
                      <input
                        type="text"
                        required
                        placeholder="e.g. PRC-0892341"
                        value={form.prc_license_number}
                        onChange={(e) =>
                          setForm((p) => ({ ...p, prc_license_number: e.target.value }))
                        }
                        className="min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 py-2.5 pl-10 pr-3 font-mono text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                      />
                    </div>
                  </div>
                )}

                <div className="sm:col-span-2">
                  <label className="mb-1.5 block text-xs font-extrabold text-[#464B71]">
                    Background / Partnership Message
                  </label>
                  <textarea
                    rows={4}
                    placeholder={
                      isClinical
                        ? 'Share your clinical experience, availability, or preferred shift schedule...'
                        : 'Tell us about your proposed clinic space, target municipality, or business background...'
                    }
                    value={form.message}
                    onChange={(e) => setForm((p) => ({ ...p, message: e.target.value }))}
                    className="w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-3.5 text-sm font-semibold text-[#464B71] focus:border-[#118AB2] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              {turnstileSiteKey && (
                <div className="pt-1">
                  <Turnstile
                    ref={turnstileRef}
                    siteKey={turnstileSiteKey}
                    onSuccess={(token) => setTurnstileToken(token)}
                    onExpire={() => setTurnstileToken('')}
                    onError={() => setTurnstileToken('')}
                  />
                </div>
              )}

              {error && (
                <div
                  role="alert"
                  className="flex items-start gap-2.5 rounded-xl border-2 border-red-400 bg-red-50 px-4 py-3 text-xs font-bold text-red-800"
                >
                  <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0 text-red-600" />
                  <span>{error}</span>
                </div>
              )}

              <button
                type="submit"
                disabled={submitting}
                data-testid="submit-partner-application-btn"
                className="inline-flex min-h-[48px] w-full items-center justify-center gap-2 rounded-xl bg-[#118AB2] px-6 py-3 text-sm font-extrabold text-white shadow-md transition hover:bg-[#0D6E8E] disabled:opacity-60 sm:w-auto"
              >
                {submitting ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    <span>Submitting Application...</span>
                  </>
                ) : (
                  <>
                    <Send className="h-4 w-4" />
                    <span>Submit Partnership Application</span>
                  </>
                )}
              </button>
            </form>
          </section>
        </div>
      )}
    </div>
  );
}

export default PartnerWithUsPage;

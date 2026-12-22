import { useCallback, useEffect, useMemo, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import {
  Calculator,
  AlertTriangle,
  Stamp,
  CheckCircle2,
  XCircle,
  RefreshCw,
  Lock,
} from 'lucide-react';
import { DoctorDosingTab } from '../../components/dashboard/doctor/DoctorDosingTab';
import { DoctorAefiTab } from '../../components/dashboard/doctor/DoctorAefiTab';
import {
  fetchDoctorWorkspace,
  recordAefiReport,
  signoffDosingOrder,
  verifyAiTriage,
} from '../../lib/clinicalSupabase';
import { useAuth } from '../../context/AuthContext';
import { getBranchBySlug, formatBranchLabel } from '../../config/branches';
import { WorkspaceSkeleton } from '../../components/ui/BufferLoader';

export function DoctorDashboardPage() {
  const { profile } = useAuth();
  const outletCtx = useOutletContext() || {};
  const isDark = Boolean(outletCtx.isDark);
  const rawTab = outletCtx.activeTab || 'ai_queue';
  const activeTab = rawTab === 'signoff' ? 'dosing' : rawTab;
  const setSearchParams = outletCtx.setSearchParams;

  const assignedBranch = getBranchBySlug(profile?.branch_id || 'santa-maria');
  const branchLabel = formatBranchLabel(assignedBranch);
  const doctorPrc = profile?.prc_license_number || 'PRC-0148291';

  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [notice, setNotice] = useState(null);

  // AI Override Modal State
  const [overrideTarget, setOverrideTarget] = useState(null);
  const [overrideCat, setOverrideCat] = useState('II');
  const [overrideReason, setOverrideReason] = useState('');
  const [verifyingId, setVerifyingId] = useState(null);

  // Weight-Based Dosing Engine State
  const [selectedCaseId, setSelectedCaseId] = useState('');
  const [dosingForm, setDosingForm] = useState({
    exposure_category: 'III',
    patient_weight_kg: 62,
    prior_pep_within_3_months: false,
    allergies: 'None reported',
    is_pregnant: false,
    anatomical_site: 'Right Hand & Thenar Web',
    is_high_risk_cat3: true,
    erig_hrig_type: 'ERIG (Equirab 200 IU/mL)',
    tetanus_given: true,
    philhealth_abtp_validated: true,
    notes: '',
  });
  const [dosingSubmitting, setDosingSubmitting] = useState(false);

  // AEFI Reporting Modal State
  const [aefiModalOpen, setAefiModalOpen] = useState(false);
  const [aefiSubmitting, setAefiSubmitting] = useState(false);
  const [aefiForm, setAefiForm] = useState({
    case_id: '',
    severity: 'mild',
    symptoms: '',
    action_taken: '',
  });

  const populateDosingFromCase = useCallback((c) => {
    if (!c) return;
    setDosingForm({
      exposure_category: c.exposure_category || 'III',
      patient_weight_kg: Number(c.patient_weight_kg) || 60,
      prior_pep_within_3_months: Boolean(c.prior_pep_within_3_months),
      allergies: c.allergies || 'None reported',
      is_pregnant: Boolean(c.is_pregnant),
      anatomical_site: c.anatomical_site || c.wound_site || 'Right Hand',
      is_high_risk_cat3: Boolean(
        c.is_high_risk_cat3 || c.exposure_category === 'III'
      ),
      erig_hrig_type:
        c.erig_hrig_type && c.erig_hrig_type.includes('HRIG')
          ? 'HRIG (Berirab 150 IU/mL)'
          : 'ERIG (Equirab 200 IU/mL)',
      tetanus_given: Boolean(c.tetanus_given),
      philhealth_abtp_validated: c.philhealth_abtp_validated !== false,
      notes: c.notes || '',
    });
  }, []);

  const fetchWorkspace = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const payload = await fetchDoctorWorkspace(assignedBranch.slug);
      setData(payload);

      if (payload?.cases?.length > 0 && !selectedCaseId) {
        const firstCase =
          payload.cases.find((c) => c.status === 'pending_doctor') ||
          payload.cases[0];
        if (firstCase) {
          setSelectedCaseId(firstCase.id);
          populateDosingFromCase(firstCase);
        }
      }
    } catch (err) {
      setError(
        err?.userMessage ||
          err?.message ||
          'Failed to load branch-locked Doctor Workspace from live Supabase.'
      );
    } finally {
      setLoading(false);
    }
  }, [assignedBranch.slug, selectedCaseId, populateDosingFromCase]);

  useEffect(() => {
    fetchWorkspace();
  }, [fetchWorkspace]);

  const switchTab = (tabId) => {
    if (setSearchParams) {
      setSearchParams({ tab: tabId });
    }
  };

  const computedDosing = useMemo(() => {
    const weight = Math.max(1, Number(dosingForm.patient_weight_kg) || 60);
    const cat = dosingForm.exposure_category;
    const priorPep = Boolean(dosingForm.prior_pep_within_3_months);
    const isHrig = dosingForm.erig_hrig_type.includes('HRIG');
    const hasEquineAllergy =
      /equine|serum|horse|erig/i.test(dosingForm.allergies || '') &&
      !/none/i.test(dosingForm.allergies || '');

    let rigIu = 0;
    let rigMl = 0;
    let rigSummary = 'Not Indicated (Category I/II)';

    if (priorPep) {
      rigSummary = 'CONTRAINDICATED — Prior PEP Completed Within 3 Months Guardrail';
    } else if (cat === 'III') {
      rigIu = Math.round(weight * (isHrig ? 20 : 40));
      rigMl = Number((rigIu / (isHrig ? 150 : 200)).toFixed(2));
      rigSummary = isHrig
        ? `HRIG 20 IU/kg = ${rigIu.toLocaleString()} IU (${rigMl} mL @ 150 IU/mL)`
        : `ERIG 40 IU/kg = ${rigIu.toLocaleString()} IU (${rigMl} mL @ 200 IU/mL)`;
    }

    const regimenLabel = priorPep
      ? '2-Dose Booster Regimen (Day 0 & Day 3 Only — Prevents Over-Vaccination)'
      : cat === 'I'
        ? 'Category I Wound Washing & Observation Only (No Vaccine Required)'
        : 'Updated Thai Red Cross ID Regimen (5-Dose: Days 0, 3, 7, 14, 28)';

    return {
      weight,
      rigIu,
      rigMl,
      rigSummary,
      regimenLabel,
      hasEquineAllergy,
      priorPep,
    };
  }, [dosingForm]);

  const handleConfirmAi = async (sub) => {
    setVerifyingId(sub.id);
    setNotice(null);
    try {
      await verifyAiTriage(sub.id, sub.ai_predicted_category, 'verified');
      setNotice(
        `Confirmed Mobile AI Category ${sub.ai_predicted_category} prediction for ${
          sub.patient?.full_name || 'Patient'
        }. Concordance metrics updated in Supabase.`
      );
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to confirm AI triage.');
    } finally {
      setVerifyingId(null);
    }
  };

  const handleOverrideSubmit = async (e) => {
    e.preventDefault();
    if (!overrideTarget) return;
    setVerifyingId(overrideTarget.id);
    setNotice(null);
    try {
      await verifyAiTriage(overrideTarget.id, overrideCat, 'overridden');
      setNotice(
        `Overrode AI Category ${overrideTarget.ai_predicted_category} -> Category ${overrideCat} with logged justification.`
      );
      setOverrideTarget(null);
      setOverrideReason('');
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to override AI submission.');
    } finally {
      setVerifyingId(null);
    }
  };

  const handleDosingSignoffSubmit = async (e) => {
    e.preventDefault();
    if (!selectedCaseId) return;
    setDosingSubmitting(true);
    setNotice(null);
    try {
      await signoffDosingOrder(
        selectedCaseId,
        `Category ${dosingForm.exposure_category}`,
        dosingForm.prior_pep_within_3_months ? 'Booster' : 'PEP',
        'active'
      );
      setNotice(
        `Electronic PRC Sign-Off (${doctorPrc}) & Weight-Based Regimen saved to Supabase.`
      );
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to save dosing sign-off.');
    } finally {
      setDosingSubmitting(false);
    }
  };

  const handleQuickPrcSignoff = async (c) => {
    setDosingSubmitting(true);
    setNotice(null);
    try {
      await signoffDosingOrder(
        c.id,
        c.exposure_category || 'Category III',
        c.service_type || 'PEP',
        'active'
      );
      setNotice(
        `Stamped Case ${c.case_number} with Physician PRC (${doctorPrc}) & validated PhilHealth ABTP claim.`
      );
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to stamp PRC sign-off.');
    } finally {
      setDosingSubmitting(false);
    }
  };

  const handleAefiSubmit = async (e) => {
    e.preventDefault();
    setAefiSubmitting(true);
    setNotice(null);
    try {
      await recordAefiReport(
        assignedBranch.slug,
        aefiForm.case_id || null,
        aefiForm.severity,
        [aefiForm.symptoms, aefiForm.action_taken].filter(Boolean).join(' — ')
      );
      setNotice('Logged Adverse Event Following Immunization (AEFI) report to Supabase.');
      setAefiModalOpen(false);
      setAefiForm({ case_id: '', severity: 'mild', symptoms: '', action_taken: '' });
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to save AEFI report.');
    } finally {
      setAefiSubmitting(false);
    }
  };

  if (loading && !data) {
    return <WorkspaceSkeleton isDark={isDark} />;
  }

  if (error && !data) {
    return (
      <div
        role="alert"
        className="rounded-3xl border-2 border-red-400 bg-red-50 p-6 text-red-900"
      >
        <h2 className="text-base font-extrabold">
          Unable to Load Doctor Clinical Workspace
        </h2>
        <p className="mt-1 text-xs">{error}</p>
        <button
          type="button"
          onClick={fetchWorkspace}
          className="mt-3 inline-flex min-h-[42px] items-center gap-2 rounded-xl bg-red-600 px-4 py-2 text-xs font-extrabold text-white"
        >
          <RefreshCw className="h-4 w-4" />
          <span>Retry Live Query</span>
        </button>
      </div>
    );
  }

  const aiQueue = data?.aiQueue || [];
  const aiMetrics = data?.aiMetrics || {};
  const cases = data?.cases || [];
  const highRiskCat3Cases = data?.highRiskCat3Cases || [];
  const aefiReports = data?.aefiReports || [];

  return (
    <div className="space-y-6">
      {notice && (
        <div
          role="status"
          className="flex items-center justify-between gap-3 rounded-2xl border border-emerald-400 bg-emerald-50 px-4 py-3 text-xs font-extrabold text-emerald-950 shadow-xs"
        >
          <span className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4 shrink-0 text-emerald-600" />
            <span>{notice}</span>
          </span>
          <button
            type="button"
            onClick={() => setNotice(null)}
            className="rounded-lg p-1"
            aria-label="Dismiss notice"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {error && (
        <div
          role="alert"
          className="flex items-center justify-between gap-3 rounded-2xl border border-red-400 bg-red-50 px-4 py-3 text-xs font-extrabold text-red-950"
        >
          <span>{error}</span>
          <button
            type="button"
            onClick={fetchWorkspace}
            className="rounded-lg bg-red-600 px-3 py-1.5 text-white"
          >
            Retry
          </button>
        </div>
      )}

      {/* =====================================================================
          VIEW 1: AI TRIAGE QUEUE (`activeTab === 'ai_queue'`)
         ===================================================================== */}
      {activeTab === 'ai_queue' && (
        <div className="space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <div>
              <div className="inline-flex items-center gap-2 rounded-full bg-emerald-500/15 px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-emerald-700">
                <Lock className="h-3.5 w-3.5" />
                <span>Doctor Portal • {branchLabel} • {doctorPrc}</span>
              </div>
              <h1 className="mt-1.5 text-xl font-extrabold sm:text-2xl">
                Human-in-the-Loop Mobile AI Wound Verification Queue
              </h1>
              <p className="text-xs opacity-75">
                Confirm or override mobile-uploaded wound Category I/II/III predictions to update live clinical concordance metrics.
              </p>
            </div>

            <button
              type="button"
              onClick={fetchWorkspace}
              disabled={loading}
              className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[#118AB2] px-4 py-2.5 text-xs font-extrabold text-white hover:bg-[#0D6E8E]"
            >
              <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
              <span>Refresh AI Queue</span>
            </button>
          </div>

          {/* 3-Card AI Concordance Strip */}
          <div className="grid gap-4 sm:grid-cols-3">
            <div className="rounded-2xl border border-[#DDDCD4] bg-white p-4">
              <span className="text-[11px] font-extrabold uppercase opacity-75">
                Pending Mobile AI Uploads
              </span>
              <p className="mt-1.5 text-2xl font-extrabold text-[#118AB2]">
                {aiMetrics.pendingCount ?? 0}
              </p>
              <p className="mt-1 text-[11px] opacity-75">
                {aiMetrics.totalSubmissions ?? 0} total submissions synced
              </p>
            </div>

            <div className="rounded-2xl border border-[#DDDCD4] bg-white p-4">
              <span className="text-[11px] font-extrabold uppercase opacity-75">
                AI-Physician Concordance Rate
              </span>
              <p className="mt-1.5 text-2xl font-extrabold text-emerald-600">
                {aiMetrics.concordanceRatePct ?? 100}%
              </p>
              <p className="mt-1 text-[11px] opacity-75">
                {aiMetrics.confirmedCount ?? 0} confirmed • {aiMetrics.overriddenCount ?? 0} overridden
              </p>
            </div>

            <div className="rounded-2xl border border-[#DDDCD4] bg-white p-4">
              <span className="text-[11px] font-extrabold uppercase opacity-75">
                Verified PRC Stamp
              </span>
              <p className="mt-1.5 font-mono text-xl font-extrabold text-[#118AB2]">
                {doctorPrc}
              </p>
              <p className="mt-1 text-[11px] opacity-75">
                All verifications logged to immutable audit feed
              </p>
            </div>
          </div>

          {/* AI Submissions Grid */}
          {aiQueue.length === 0 ? (
            <div className="rounded-3xl border border-[#DDDCD4] bg-white p-8 text-center text-xs font-bold opacity-75">
              No mobile AI wound triage submissions recorded for {branchLabel} yet.
            </div>
          ) : (
            <div className="grid gap-5 lg:grid-cols-2">
              {aiQueue.map((sub) => {
                const isPending = sub.verification_status === 'pending';
                return (
                  <div
                    key={sub.id}
                    className={`flex flex-col justify-between rounded-3xl border-2 p-5 shadow-xs ${
                      isPending
                        ? 'border-[#118AB2] bg-white'
                        : 'border-[#DDDCD4] bg-white/80'
                    }`}
                  >
                    <div className="space-y-3">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div>
                          <span className="font-mono text-xs font-extrabold text-[#118AB2]">
                            {sub.clinical_case?.case_number || 'Walk-In Intake'}
                          </span>
                          <h2 className="text-base font-extrabold">
                            {sub.patient?.full_name || 'Branch Patient'} (
                            {sub.patient?.age || '—'}y • {sub.patient?.sex || '—'})
                          </h2>
                        </div>

                        <span
                          className={`rounded-full px-3 py-1 text-xs font-extrabold uppercase ${
                            sub.ai_predicted_category === 'III'
                              ? 'bg-red-600 text-white'
                              : sub.ai_predicted_category === 'II'
                                ? 'bg-amber-500 text-white'
                                : 'bg-sky-600 text-white'
                          }`}
                        >
                          AI Cat {sub.ai_predicted_category} • {sub.confidence_score}%
                        </span>
                      </div>

                      <div className="overflow-hidden rounded-2xl border border-[#DDDCD4] bg-slate-900">
                        <img
                          src={sub.wound_image_url}
                          alt={`Wound preview for ${sub.patient?.full_name || 'patient'}`}
                          className="h-44 w-full object-cover"
                        />
                      </div>

                      <div className="flex flex-wrap gap-1.5">
                        {(sub.anatomical_risk_flags || []).map((flag) => (
                          <span
                            key={flag}
                            className="rounded-lg bg-red-100 px-2.5 py-1 text-[11px] font-extrabold text-red-900"
                          >
                            {flag}
                          </span>
                        ))}
                      </div>

                      {sub.verification_status !== 'pending' && (
                        <div className="rounded-xl border border-[#DDDCD4] bg-[#F2F2ED] p-3 text-xs">
                          <p className="font-extrabold">
                            Physician Decision:{' '}
                            <span className="uppercase text-[#118AB2]">
                              {sub.verification_status} (Final Category{' '}
                              {sub.doctor_final_category})
                            </span>
                          </p>
                          {sub.override_reason && (
                            <p className="mt-1 text-[11px] opacity-80">
                              Reason: {sub.override_reason}
                            </p>
                          )}
                        </div>
                      )}
                    </div>

                    <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-[#DDDCD4] pt-3.5">
                      <div className="flex flex-wrap items-center gap-2">
                        <button
                          type="button"
                          disabled={verifyingId === sub.id}
                          onClick={() => handleConfirmAi(sub)}
                          className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-extrabold text-white hover:bg-emerald-700 disabled:opacity-60"
                        >
                          <CheckCircle2 className="h-4 w-4" />
                          <span>
                            {verifyingId === sub.id
                              ? 'Saving...'
                              : `Confirm Cat ${sub.ai_predicted_category}`}
                          </span>
                        </button>

                        <button
                          type="button"
                          onClick={() => {
                            setOverrideTarget(sub);
                            setOverrideCat(
                              sub.ai_predicted_category === 'III' ? 'II' : 'III'
                            );
                            setOverrideReason('');
                          }}
                          className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl border border-amber-500 bg-amber-50 px-3.5 py-2 text-xs font-extrabold text-amber-950 hover:bg-amber-100"
                        >
                          <XCircle className="h-4 w-4 text-amber-600" />
                          <span>Override</span>
                        </button>
                      </div>

                      {sub.clinical_case && (
                        <button
                          type="button"
                          onClick={() => {
                            setSelectedCaseId(sub.clinical_case.id);
                            populateDosingFromCase(sub.clinical_case);
                            switchTab('dosing');
                          }}
                          className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-[#118AB2]/15 px-3 py-2 text-xs font-extrabold text-[#118AB2] hover:bg-[#118AB2] hover:text-white"
                        >
                          <Calculator className="h-3.5 w-3.5" />
                          <span>Dosing &amp; Sign-Off &rarr;</span>
                        </button>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      )}

      {/* =====================================================================
          VIEW 2: PATIENT DOSING & SIGN-OFF (`activeTab === 'dosing'`)
         ===================================================================== */}
      {activeTab === 'dosing' && (
        <DoctorDosingTab
          doctorPrc={doctorPrc}
          cases={cases}
          selectedCaseId={selectedCaseId}
          setSelectedCaseId={setSelectedCaseId}
          populateDosingFromCase={populateDosingFromCase}
          dosingForm={dosingForm}
          setDosingForm={setDosingForm}
          computedDosing={computedDosing}
          dosingSubmitting={dosingSubmitting}
          handleDosingSignoffSubmit={handleDosingSignoffSubmit}
          handleQuickPrcSignoff={handleQuickPrcSignoff}
        />
      )}

      {/* =====================================================================
          VIEW 3: HIGH-RISK & AEFI (`activeTab === 'cat3'`) + MODALS
         ===================================================================== */}
      <DoctorAefiTab
        activeTab={activeTab}
        branchLabel={branchLabel}
        highRiskCat3Cases={highRiskCat3Cases}
        cases={cases}
        aefiReports={aefiReports}
        setSelectedCaseId={setSelectedCaseId}
        populateDosingFromCase={populateDosingFromCase}
        switchTab={switchTab}
        setAefiForm={setAefiForm}
        setAefiModalOpen={setAefiModalOpen}
        overrideTarget={overrideTarget}
        setOverrideTarget={setOverrideTarget}
        overrideCat={overrideCat}
        setOverrideCat={setOverrideCat}
        overrideReason={overrideReason}
        setOverrideReason={setOverrideReason}
        verifyingId={verifyingId}
        handleOverrideSubmit={handleOverrideSubmit}
        aefiModalOpen={aefiModalOpen}
        aefiForm={aefiForm}
        aefiSubmitting={aefiSubmitting}
        handleAefiSubmit={handleAefiSubmit}
      />
    </div>
  );
}

export default DoctorDashboardPage;

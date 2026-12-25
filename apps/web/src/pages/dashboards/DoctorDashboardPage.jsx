import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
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
  const rawTab = outletCtx.activeTab || 'dosing';
  const activeTab = rawTab === 'signoff' || rawTab === 'ai_queue' ? 'dosing' : rawTab;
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
  const selectedCaseIdRef = useRef(selectedCaseId);
  selectedCaseIdRef.current = selectedCaseId;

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
    equine_skin_test_override: false,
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
    const normalizedCategory =
      String(c.exposure_category || '').replace(/^Category\s+/i, '').trim() || 'III';
    setDosingForm({
      exposure_category: normalizedCategory,
      patient_weight_kg: Number(c.patient_weight_kg) || 60,
      prior_pep_within_3_months: Boolean(c.prior_pep_within_3_months),
      allergies: c.allergies || 'None reported',
      is_pregnant: Boolean(c.is_pregnant),
      anatomical_site: c.anatomical_site || c.wound_site || 'Right Hand',
      is_high_risk_cat3: Boolean(
        c.is_high_risk_cat3 || normalizedCategory === 'III'
      ),
      erig_hrig_type:
        c.erig_hrig_type && c.erig_hrig_type.includes('HRIG')
          ? 'HRIG (Berirab 150 IU/mL)'
          : 'ERIG (Equirab 200 IU/mL)',
      tetanus_given: Boolean(c.tetanus_given),
      philhealth_abtp_validated: c.philhealth_abtp_validated !== false,
      equine_skin_test_override: false,
      notes: c.notes || '',
    });
  }, []);

  const fetchWorkspace = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const payload = await fetchDoctorWorkspace(assignedBranch.slug);
      setData(payload);

      if (payload?.cases?.length > 0 && !selectedCaseIdRef.current) {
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
  }, [assignedBranch.slug, populateDosingFromCase]);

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
    const requiresEquineOverride =
      computedDosing.hasEquineAllergy &&
      !dosingForm.erig_hrig_type.includes('HRIG') &&
      computedDosing.rigIu > 0;
    if (requiresEquineOverride && !dosingForm.equine_skin_test_override) {
      setError(
        'Equine serum allergy detected: switch to HRIG or confirm the negative equine skin test / HRIG unavailable override before signing off.'
      );
      return;
    }
    setDosingSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      await signoffDosingOrder(
        selectedCaseId,
        `Category ${dosingForm.exposure_category}`,
        dosingForm.prior_pep_within_3_months ? 'Booster' : 'PEP',
        'active',
        {
          patient_weight_kg: Number(dosingForm.patient_weight_kg) || 60,
          anatomical_site: dosingForm.anatomical_site,
          allergies: dosingForm.allergies,
          prior_pep_within_3_months: Boolean(dosingForm.prior_pep_within_3_months),
          is_pregnant: Boolean(dosingForm.is_pregnant),
          erig_hrig_type: dosingForm.erig_hrig_type,
          erig_hrig_iu: computedDosing.rigIu,
          erig_hrig_ml: computedDosing.rigMl,
          regimen_type: computedDosing.regimenLabel,
          philhealth_abtp_validated: Boolean(dosingForm.philhealth_abtp_validated),
        }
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
          VIEW 1: PATIENT DOSING & SIGN-OFF (`activeTab === 'dosing'`)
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

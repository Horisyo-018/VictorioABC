import { useCallback, useEffect, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import {
  Syringe,
  Lock,
  RefreshCw,
  CheckCircle2,
  AlertTriangle,
  Plus,
  Send,
  CalendarClock,
} from 'lucide-react';
import { NurseFefoTab } from '../../components/dashboard/nurse/NurseFefoTab';
import { NurseDefaultersTab } from '../../components/dashboard/nurse/NurseDefaultersTab';
import { NurseModals } from '../../components/dashboard/nurse/NurseModals';
import {
  administerPepDose,
  createClinicalCaseRecord,
  createPatientRecord,
  fetchNurseWorkspace,
  logDefaulterCall,
  openVaccineVial,
  recordColdChainLog,
  rescheduleOrMissPepDose,
  updateClinicalCaseRecord,
} from '../../lib/clinicalSupabase';
import { useAuth } from '../../context/AuthContext';
import { getBranchBySlug, formatBranchLabel } from '../../config/branches';
import { WorkspaceSkeleton } from '../../components/ui/BufferLoader';

function formatCountdown(totalSeconds) {
  const sec = Math.max(0, Math.floor(Number(totalSeconds) || 0));
  const h = Math.floor(sec / 3600);
  const m = Math.floor((sec % 3600) / 60);
  const s = sec % 60;
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

export function NurseDashboardPage() {
  const { profile } = useAuth();
  const outletCtx = useOutletContext() || {};
  const isDark = Boolean(outletCtx.isDark);
  const rawTab = outletCtx.activeTab || 'triage';
  const activeTab = rawTab === 'vials' ? 'fefo' : rawTab;

  const assignedBranch = getBranchBySlug(profile?.branch_id || 'santa-maria');
  const branchLabel = formatBranchLabel(assignedBranch);
  const nursePrc = profile?.prc_license_number || profile?.license_number || 'PRC-0892341';

  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [notice, setNotice] = useState(null);

  // Live 1-second tick for 6-hour open-vial countdown timers
  const [nowTick, setNowTick] = useState(Date.now());

  // Open new vial modal state
  const [openVialModal, setOpenVialModal] = useState(false);
  const [selectedBatchForVial, setSelectedBatchForVial] = useState('');
  const [vialDoseCap, setVialDoseCap] = useState(5);
  const [vialSubmitting, setVialSubmitting] = useState(false);

  // Walk-in registration modal state
  const [walkInModalOpen, setWalkInModalOpen] = useState(false);
  const [walkInSubmitting, setWalkInSubmitting] = useState(false);
  const [walkInForm, setWalkInForm] = useState({
    full_name: '',
    phone: '',
    address: '',
    age: 28,
    sex: 'male',
    animal_type: 'dog',
    wound_site: 'Right Hand',
    notes: 'Walk-in wound washed with soap and running water for 15 minutes.',
    forward_to_doctor: true,
  });

  // FEFO dose administration state
  const [administeringId, setAdministeringId] = useState(null);
  const [forwardingId, setForwardingId] = useState(null);
  const [selectedFefoBatchId, setSelectedFefoBatchId] = useState('');
  const [selectedActiveVialId, setSelectedActiveVialId] = useState('');

  // Defaulter call modal state
  const [callTargetDose, setCallTargetDose] = useState(null);
  const [callForm, setCallForm] = useState({
    outcome: 'Reached — Confirmed Afternoon Arrival',
    notes: '',
    reschedule_date: '',
  });
  const [callSubmitting, setCallSubmitting] = useState(false);

  // Cold-Chain shift form state
  const [coldForm, setColdForm] = useState({
    temperature_c: '4.4',
    shift_label: 'Afternoon Shift Check (02:00 PM)',
  });
  const [coldSubmitting, setColdSubmitting] = useState(false);

  const fetchWorkspace = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const payload = await fetchNurseWorkspace(assignedBranch.slug);
      setData(payload);

      if (payload?.fefoInventory?.length > 0) {
        const recBatch =
          payload.fefoInventory.find(
            (i) => i.category === 'vaccine' && i.isRecommendedFefo
          ) || payload.fefoInventory.find((i) => i.category === 'vaccine');
        if (recBatch) {
          setSelectedBatchForVial(recBatch.id);
          setSelectedFefoBatchId(recBatch.id);
        }
      }
      if (payload?.activeVials?.length > 0) {
        setSelectedActiveVialId(payload.activeVials[0].id);
      } else {
        setSelectedActiveVialId('');
      }
    } catch (err) {
      setError(
        err?.userMessage ||
          err?.message ||
          'Failed to load branch-locked Nurse Workspace from live Supabase.'
      );
    } finally {
      setLoading(false);
    }
  }, [assignedBranch.slug]);

  useEffect(() => {
    fetchWorkspace();
  }, [fetchWorkspace]);

  useEffect(() => {
    const timer = setInterval(() => setNowTick(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);

  const handleOpenVialSubmit = async (e) => {
    e.preventDefault();
    setVialSubmitting(true);
    setNotice(null);
    try {
      await openVaccineVial(assignedBranch.slug, selectedBatchForVial, Number(vialDoseCap) || 5, 6);
      setNotice(
        `Opened new multi-dose PVRV vial (${vialDoseCap} ID doses) in Supabase. Live 6-hour countdown started.`
      );
      setOpenVialModal(false);
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to reconstitute vial.');
    } finally {
      setVialSubmitting(false);
    }
  };

  const handleAdministerDose = async (dose, { useOpenVialId = null } = {}) => {
    setAdministeringId(dose.id);
    setNotice(null);
    try {
      await administerPepDose(dose.id, useOpenVialId || null, `Administered by Nurse PRC (${nursePrc})`);
      setNotice(
        `Administered Day ${dose.dose_day} PEP dose for ${
          dose.patient?.full_name || 'Patient'
        } • Stamped with Nurse PRC (${nursePrc}).`
      );
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to administer PEP dose.');
    } finally {
      setAdministeringId(null);
    }
  };

  const handleForwardToDoctor = async (c) => {
    setForwardingId(c.id);
    setNotice(null);
    try {
      await updateClinicalCaseRecord(c.id, { status: 'pending_doctor' });
      setNotice(
        `Forwarded Case ${c.case_number} (${c.patient?.full_name}) to Physician Queue.`
      );
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to forward case.');
    } finally {
      setForwardingId(null);
    }
  };

  const handleWalkInSubmit = async (e) => {
    e.preventDefault();
    setWalkInSubmitting(true);
    setNotice(null);
    try {
      const patient = await createPatientRecord(assignedBranch.slug, walkInForm);
      await createClinicalCaseRecord(assignedBranch.slug, {
        patient_id: patient.id,
        exposure_category: 'Category II',
        service_type: 'PEP',
        status: walkInForm.forward_to_doctor ? 'pending_doctor' : 'pending_triage',
      });
      setNotice(`Registered walk-in patient ${walkInForm.full_name} into ${branchLabel}.`);
      setWalkInModalOpen(false);
      setWalkInForm({
        full_name: '',
        phone: '',
        address: '',
        age: 28,
        sex: 'male',
        animal_type: 'dog',
        wound_site: 'Right Hand',
        notes: 'Walk-in wound washed with soap and running water for 15 minutes.',
        forward_to_doctor: true,
      });
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to register walk-in patient.');
    } finally {
      setWalkInSubmitting(false);
    }
  };

  const handleColdChainSubmit = async (e) => {
    e.preventDefault();
    setColdSubmitting(true);
    setNotice(null);
    try {
      const res = await recordColdChainLog(
        assignedBranch.slug,
        Number(coldForm.temperature_c),
        coldForm.shift_label
      );
      const logged = res?.log;
      const isBreach = Boolean(res?.is_breach || logged?.is_breach);
      if (isBreach) {
        setNotice(
          `CRITICAL COLD-CHAIN BREACH LOGGED (${logged?.temperature_c ?? coldForm.temperature_c}°C — outside 2.0°C–8.0°C). Alert escalated to Owner Command Center.`
        );
      } else {
        setNotice(
          `Logged compliant refrigerator temperature (${logged?.temperature_c ?? coldForm.temperature_c}°C) for ${coldForm.shift_label}.`
        );
      }
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to record cold-chain reading.');
    } finally {
      setColdSubmitting(false);
    }
  };

  const handleDefaulterCallSubmit = async (e) => {
    e.preventDefault();
    if (!callTargetDose) return;
    setCallSubmitting(true);
    setNotice(null);
    try {
      await logDefaulterCall(
        assignedBranch.slug,
        callTargetDose.case_id,
        callForm.notes ? `${callForm.outcome}: ${callForm.notes}` : callForm.outcome
      );
      if (callForm.reschedule_date) {
        await rescheduleOrMissPepDose(callTargetDose.id, 'scheduled', callForm.reschedule_date);
      }
      setNotice(
        `Logged phone follow-up outcome for ${
          callTargetDose.patient?.full_name || 'Patient'
        } (Day ${callTargetDose.dose_day}).`
      );
      setCallTargetDose(null);
      await fetchWorkspace();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to log defaulter callback.');
    } finally {
      setCallSubmitting(false);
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
          Unable to Load Nurse Clinical Workspace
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

  const activeVials = (data?.activeVials || []).map((v) => {
    const expMs = new Date(v.expires_at).getTime();
    const liveSeconds = Math.max(0, Math.floor((expMs - nowTick) / 1000));
    const remDoses = Math.max(
      0,
      Number(v.total_doses || 5) - Number(v.administered_doses || 0)
    );
    return {
      ...v,
      liveSeconds,
      remDoses,
      isUnderOneHour: liveSeconds > 0 && liveSeconds <= 3600,
    };
  });

  const walkInCases = data?.walkInCases || [];
  const scheduledBoosters = data?.scheduledBoosters || [];
  const dueOrScheduledBoosters = scheduledBoosters.filter(
    (d) => d.status === 'scheduled'
  );
  const fefoInventory = data?.fefoInventory || [];
  const vaccineFefoBatches = fefoInventory.filter((i) => i.category === 'vaccine');
  const defaulters = data?.defaulters || [];
  const coldChainLogs = data?.coldChainLogs || [];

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
          VIEW 1: TRIAGE & BOOSTERS (`activeTab === 'triage'`)
         ===================================================================== */}
      {activeTab === 'triage' && (
        <div className="space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <div>
              <div className="inline-flex items-center gap-2 rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-[#118AB2]">
                <Lock className="h-3.5 w-3.5" />
                <span>Nurse Portal • {branchLabel} • {nursePrc}</span>
              </div>
              <h1 className="mt-1.5 text-xl font-extrabold sm:text-2xl">
                Walk-In Triage &amp; Scheduled Booster Queue
              </h1>
              <p className="text-xs opacity-75">
                Register walk-in bite patients, review mobile AI pre-triage badges, and administer scheduled Day 3, 7, 14, and 28 boosters.
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={() => setWalkInModalOpen(true)}
                className="inline-flex min-h-[44px] items-center gap-1.5 rounded-xl bg-emerald-600 px-4 py-2.5 text-xs font-extrabold text-white hover:bg-emerald-700"
              >
                <Plus className="h-4 w-4" />
                <span>Walk-In Patient Triage</span>
              </button>

              <button
                type="button"
                onClick={fetchWorkspace}
                disabled={loading}
                className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[#118AB2] px-4 py-2.5 text-xs font-extrabold text-white hover:bg-[#0D6E8E]"
              >
                <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
                <span>Refresh Queue</span>
              </button>
            </div>
          </div>

          <div className="grid gap-6 lg:grid-cols-2">
            {/* Walk-In New Cases */}
            <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
              <div className="flex items-center justify-between pb-3">
                <div>
                  <span className="rounded-full bg-[#118AB2]/15 px-2.5 py-0.5 text-[10px] font-extrabold uppercase text-[#118AB2]">
                    Intake Stream A
                  </span>
                  <h2 className="mt-1 text-base font-extrabold">
                    Walk-In New Cases ({walkInCases.length})
                  </h2>
                </div>
                <button
                  type="button"
                  onClick={() => setWalkInModalOpen(true)}
                  className="inline-flex min-h-[38px] items-center gap-1 rounded-xl bg-[#118AB2] px-3 py-1.5 text-xs font-extrabold text-white"
                >
                  <Plus className="h-3.5 w-3.5" />
                  <span>Add Walk-In</span>
                </button>
              </div>

              <div className="mt-3 space-y-3 text-xs">
                {walkInCases.length === 0 ? (
                  <p className="py-8 text-center font-bold opacity-75">
                    No new walk-in triage cases waiting right now.
                  </p>
                ) : (
                  walkInCases.map((c) => (
                    <div
                      key={c.id}
                      className="rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-4"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="font-mono font-extrabold text-[#118AB2]">
                          {c.case_number}
                        </span>
                        {c.aiTriage ? (
                          <span className="rounded-full bg-red-600 px-2.5 py-0.5 text-[10px] font-extrabold text-white">
                            Mobile AI Pre-Triage: Cat {c.aiTriage.ai_predicted_category} (
                            {c.aiTriage.confidence_score}%)
                          </span>
                        ) : (
                          <span className="rounded-full bg-[#118AB2]/15 px-2.5 py-0.5 text-[10px] font-extrabold text-[#118AB2]">
                            Cat {c.exposure_category || 'II'} Walk-In
                          </span>
                        )}
                      </div>
                      <h3 className="mt-1.5 text-sm font-extrabold">
                        {c.patient?.full_name || 'Patient'} ({c.patient?.age || '—'}y •{' '}
                        {c.patient?.phone || 'No Phone'})
                      </h3>
                      <p className="mt-0.5 font-semibold">
                        Exposure: {String(c.animal_type).toUpperCase()} bite/scratch on{' '}
                        {c.wound_site}
                      </p>
                      <p className="mt-1 text-[11px] opacity-80">{c.notes}</p>

                      <div className="mt-3 flex items-center justify-between border-t border-[#DDDCD4] pt-2.5">
                        <span className="text-[11px] font-extrabold uppercase text-[#118AB2]">
                          Status: {c.status}
                        </span>
                        {c.status === 'queued_nurse' && (
                          <button
                            type="button"
                            disabled={forwardingId === c.id}
                            onClick={() => handleForwardToDoctor(c)}
                            className="inline-flex items-center gap-1 rounded-xl bg-[#118AB2] px-3 py-1.5 text-[11px] font-extrabold text-white hover:bg-[#0D6E8E] disabled:opacity-60"
                          >
                            <Send className="h-3 w-3" />
                            <span>
                              {forwardingId === c.id
                                ? 'Forwarding...'
                                : 'Forward to Physician'}
                            </span>
                          </button>
                        )}
                      </div>
                    </div>
                  ))
                )}
              </div>
            </section>

            {/* Scheduled Booster Patients */}
            <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
              <div>
                <span className="rounded-full bg-emerald-500/15 px-2.5 py-0.5 text-[10px] font-extrabold uppercase text-emerald-700">
                  Intake Stream B
                </span>
                <h2 className="mt-1 text-base font-extrabold">
                  Scheduled Boosters — Days 3, 7, 14 &amp; 28 (
                  {dueOrScheduledBoosters.length})
                </h2>
              </div>

              <div className="mt-4 space-y-3 text-xs">
                {dueOrScheduledBoosters.length === 0 ? (
                  <p className="py-8 text-center font-bold opacity-75">
                    No scheduled booster doses pending for this branch.
                  </p>
                ) : (
                  dueOrScheduledBoosters.map((d) => (
                    <div
                      key={d.id}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#DDDCD4] p-3.5"
                    >
                      <div>
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#118AB2]/15 px-2.5 py-0.5 text-[10px] font-extrabold text-[#118AB2]">
                          <CalendarClock className="h-3 w-3" />
                          <span>Day {d.dose_day} Booster • {d.scheduled_date}</span>
                        </span>
                        <p className="mt-1 text-sm font-extrabold">
                          {d.patient?.full_name || 'Patient'} ({d.case_number})
                        </p>
                        <p className="text-[11px] opacity-75">
                          Cat {d.exposure_category} • {d.wound_site}
                        </p>
                      </div>
                      <button
                        type="button"
                        disabled={administeringId === d.id}
                        onClick={() =>
                          handleAdministerDose(d, {
                            useOpenVialId: selectedActiveVialId || null,
                          })
                        }
                        className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-extrabold text-white hover:bg-emerald-700 disabled:opacity-60"
                      >
                        <Syringe className="h-3.5 w-3.5" />
                        <span>
                          {administeringId === d.id
                            ? 'Stamping...'
                            : 'Administer Dose (FEFO)'}
                        </span>
                      </button>
                    </div>
                  ))
                )}
              </div>
            </section>
          </div>
        </div>
      )}

      {/* =====================================================================
          VIEW 2: OPEN-VIAL & FEFO (`activeTab === 'fefo'`)
         ===================================================================== */}
      {activeTab === 'fefo' && (
        <NurseFefoTab
          activeVials={activeVials}
          vaccineFefoBatches={vaccineFefoBatches}
          scheduledBoosters={scheduledBoosters}
          selectedFefoBatchId={selectedFefoBatchId}
          setSelectedFefoBatchId={setSelectedFefoBatchId}
          selectedActiveVialId={selectedActiveVialId}
          administeringId={administeringId}
          nursePrc={nursePrc}
          formatCountdown={formatCountdown}
          setOpenVialModal={setOpenVialModal}
          handleAdministerDose={handleAdministerDose}
        />
      )}

      {/* =====================================================================
          VIEW 3: COLD-CHAIN & DEFAULTERS (`activeTab === 'defaulters'`)
         ===================================================================== */}
      {activeTab === 'defaulters' && (
        <NurseDefaultersTab
          branchLabel={branchLabel}
          coldForm={coldForm}
          setColdForm={setColdForm}
          coldSubmitting={coldSubmitting}
          coldChainLogs={coldChainLogs}
          defaulters={defaulters}
          handleColdChainSubmit={handleColdChainSubmit}
          setCallTargetDose={setCallTargetDose}
          setCallForm={setCallForm}
        />
      )}

      <NurseModals
        branchLabel={branchLabel}
        vaccineFefoBatches={vaccineFefoBatches}
        openVialModal={openVialModal}
        setOpenVialModal={setOpenVialModal}
        selectedBatchForVial={selectedBatchForVial}
        setSelectedBatchForVial={setSelectedBatchForVial}
        vialDoseCap={vialDoseCap}
        setVialDoseCap={setVialDoseCap}
        vialSubmitting={vialSubmitting}
        handleOpenVialSubmit={handleOpenVialSubmit}
        walkInModalOpen={walkInModalOpen}
        setWalkInModalOpen={setWalkInModalOpen}
        walkInForm={walkInForm}
        setWalkInForm={setWalkInForm}
        walkInSubmitting={walkInSubmitting}
        handleWalkInSubmit={handleWalkInSubmit}
        callTargetDose={callTargetDose}
        setCallTargetDose={setCallTargetDose}
        callForm={callForm}
        setCallForm={setCallForm}
        callSubmitting={callSubmitting}
        handleDefaulterCallSubmit={handleDefaulterCallSubmit}
      />
    </div>
  );
}

export default NurseDashboardPage;

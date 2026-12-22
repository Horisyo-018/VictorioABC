import { Plus, X } from 'lucide-react';

export function DoctorAefiTab({
  activeTab,
  branchLabel,
  highRiskCat3Cases,
  cases,
  aefiReports,
  setSelectedCaseId,
  populateDosingFromCase,
  switchTab,
  setAefiForm,
  setAefiModalOpen,
  overrideTarget,
  setOverrideTarget,
  overrideCat,
  setOverrideCat,
  overrideReason,
  setOverrideReason,
  verifyingId,
  handleOverrideSubmit,
  aefiModalOpen,
  aefiForm,
  aefiSubmitting,
  handleAefiSubmit,
}) {
  return (
    <>
      {activeTab === 'cat3' && (
        <div className="space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <div>
              <span className="rounded-full bg-red-100 px-3 py-1 text-[11px] font-extrabold uppercase text-red-800">
                High-Risk Exposure &amp; Pharmacovigilance
              </span>
              <h1 className="mt-1.5 text-xl font-extrabold text-red-600 sm:text-2xl">
                Category III Cranial/Hand Exposures &amp; AEFI Monitor
              </h1>
              <p className="text-xs opacity-75">
                Track severe Category III bites and log Adverse Events Following Immunization (AEFI) directly to Supabase.
              </p>
            </div>
            <button
              type="button"
              onClick={() => {
                setAefiForm({
                  case_id: highRiskCat3Cases[0]?.id || cases[0]?.id || '',
                  severity: 'mild',
                  symptoms: '',
                  action_taken: '',
                });
                setAefiModalOpen(true);
              }}
              className="inline-flex min-h-[44px] items-center gap-1.5 rounded-xl bg-red-600 px-4 py-2.5 text-xs font-extrabold text-white hover:bg-red-700"
            >
              <Plus className="h-4 w-4" />
              <span>Log AEFI Adverse Event</span>
            </button>
          </div>

          <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <h2 className="text-base font-extrabold">
              Active High-Risk Category III Cases ({highRiskCat3Cases.length})
            </h2>
            {highRiskCat3Cases.length === 0 ? (
              <div className="mt-4 rounded-2xl border border-[#DDDCD4] p-6 text-center text-xs font-bold opacity-75">
                No active Category III cases recorded for {branchLabel}.
              </div>
            ) : (
              <div className="mt-4 grid gap-4 md:grid-cols-2">
                {highRiskCat3Cases.map((c) => (
                  <div
                    key={c.id}
                    className="flex flex-col justify-between rounded-2xl border-2 border-red-400/60 bg-red-50/30 p-4 text-xs"
                  >
                    <div>
                      <div className="flex items-center justify-between">
                        <span className="rounded-full bg-red-600 px-2.5 py-0.5 text-[10px] font-extrabold text-white">
                          HIGH-RISK CAT III • {c.case_number}
                        </span>
                        <span className="font-mono text-[11px] font-bold">
                          {c.doctor_prc_signoff_license || 'Awaiting PRC Stamp'}
                        </span>
                      </div>
                      <h3 className="mt-2 text-base font-extrabold">
                        {c.patient?.full_name || 'Patient'} ({c.patient?.age || '—'}y)
                      </h3>
                      <p className="mt-1 font-bold text-red-700">
                        Anatomical Site: {c.anatomical_site || c.wound_site}
                      </p>
                      <p className="mt-1 opacity-85">
                        RIG Dosing: {c.erig_hrig_type} •{' '}
                        {c.erig_hrig_iu
                          ? `${c.erig_hrig_iu} IU (${c.erig_hrig_ml} mL)`
                          : 'Pending calculation'}
                      </p>
                    </div>

                    <div className="mt-4 flex flex-wrap items-center justify-end gap-2 border-t border-red-200 pt-3">
                      <button
                        type="button"
                        onClick={() => {
                          setSelectedCaseId(c.id);
                          populateDosingFromCase(c);
                          switchTab('dosing');
                        }}
                        className="rounded-xl bg-[#118AB2] px-3 py-1.5 text-[11px] font-extrabold text-white hover:bg-[#0D6E8E]"
                      >
                        Open Dosing &amp; PRC Sign-Off
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          setAefiForm({
                            case_id: c.id,
                            severity: 'mild',
                            symptoms: '',
                            action_taken: '',
                          });
                          setAefiModalOpen(true);
                        }}
                        className="rounded-xl border border-red-600 px-3 py-1.5 text-[11px] font-extrabold text-red-700 hover:bg-red-600 hover:text-white"
                      >
                        Report AEFI
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>

          <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <h2 className="text-base font-extrabold">
              Branch AEFI (Adverse Event Following Immunization) Registry
            </h2>
            {aefiReports.length === 0 ? (
              <div className="mt-4 rounded-2xl border border-[#DDDCD4] p-6 text-center text-xs font-bold opacity-75">
                Zero AEFI adverse events reported at {branchLabel}.
              </div>
            ) : (
              <div className="mt-4 space-y-2.5 text-xs">
                {aefiReports.map((r) => (
                  <div
                    key={r.id}
                    className="rounded-2xl border border-[#DDDCD4] p-4"
                  >
                    <div className="flex items-center justify-between">
                      <span className="font-extrabold">
                        {r.case_number} • {r.patient?.full_name || 'Patient'}
                      </span>
                      <span className="rounded-full bg-amber-100 px-2.5 py-0.5 text-[10px] font-extrabold uppercase text-amber-900">
                        {r.severity} AEFI
                      </span>
                    </div>
                    <p className="mt-1.5 font-semibold">Symptoms: {r.symptoms}</p>
                    <p className="mt-0.5 font-bold text-emerald-700">
                      Clinical Action: {r.action_taken}
                    </p>
                  </div>
                ))}
              </div>
            )}
          </section>
        </div>
      )}

      {overrideTarget && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Override Mobile AI Classification"
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/65 p-4 backdrop-blur-xs"
        >
          <div className="w-full max-w-md rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-2xl">
            <div className="flex items-center justify-between border-b border-[#DDDCD4] pb-3">
              <h2 className="text-base font-extrabold">
                Override Mobile AI Category ({overrideTarget.patient?.full_name})
              </h2>
              <button
                type="button"
                onClick={() => setOverrideTarget(null)}
                className="rounded-xl border border-[#DDDCD4] p-1.5"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleOverrideSubmit} className="mt-4 space-y-3 text-xs">
              <div>
                <label className="block font-extrabold">
                  Physician Final WHO Category (AI Predicted: Cat{' '}
                  {overrideTarget.ai_predicted_category})
                </label>
                <select
                  value={overrideCat}
                  onChange={(e) => setOverrideCat(e.target.value)}
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="I">Category I (Intact Skin / No PEP)</option>
                  <option value="II">Category II (Superficial Scratch / Vaccine Only)</option>
                  <option value="III">Category III (Transdermal / Vaccine + ERIG/HRIG)</option>
                </select>
              </div>
              <div>
                <label className="block font-extrabold">
                  Mandatory Clinical Override Justification
                </label>
                <textarea
                  rows={3}
                  required
                  value={overrideReason}
                  onChange={(e) => setOverrideReason(e.target.value)}
                  placeholder="e.g., Physical alcohol swab test confirmed micro-abrasion of dermis; upgrading to Category II."
                  className="mt-1 w-full rounded-xl border border-[#DDDCD4] p-3 font-semibold"
                />
              </div>
              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setOverrideTarget(null)}
                  className="min-h-[42px] rounded-xl border border-[#DDDCD4] px-4 py-2 font-extrabold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={verifyingId === overrideTarget.id}
                  className="min-h-[42px] rounded-xl bg-amber-600 px-5 py-2 font-extrabold text-white hover:bg-amber-700"
                >
                  Confirm Clinical Override
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {aefiModalOpen && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Log AEFI Report"
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/65 p-4 backdrop-blur-xs"
        >
          <div className="w-full max-w-md rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-2xl">
            <div className="flex items-center justify-between border-b border-[#DDDCD4] pb-3">
              <h2 className="text-base font-extrabold text-red-600">
                Log Adverse Event Following Immunization (AEFI)
              </h2>
              <button
                type="button"
                onClick={() => setAefiModalOpen(false)}
                className="rounded-xl border border-[#DDDCD4] p-1.5"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleAefiSubmit} className="mt-4 space-y-3 text-xs">
              <div>
                <label className="block font-extrabold">Patient Case</label>
                <select
                  required
                  value={aefiForm.case_id}
                  onChange={(e) =>
                    setAefiForm({ ...aefiForm, case_id: e.target.value })
                  }
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  {cases.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.case_number} — {c.patient?.full_name || 'Patient'}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label className="block font-extrabold">Reaction Severity</label>
                <select
                  value={aefiForm.severity}
                  onChange={(e) =>
                    setAefiForm({ ...aefiForm, severity: e.target.value })
                  }
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="mild">Mild (Localized Erythema / Low-Grade Fever)</option>
                  <option value="moderate">Moderate (Generalized Urticaria / Arthralgia)</option>
                  <option value="severe">Severe (Anaphylaxis / Serum Sickness)</option>
                </select>
              </div>
              <div>
                <label className="block font-extrabold">Observed Symptoms</label>
                <textarea
                  rows={2}
                  required
                  value={aefiForm.symptoms}
                  onChange={(e) =>
                    setAefiForm({ ...aefiForm, symptoms: e.target.value })
                  }
                  placeholder="Describe onset, injection site findings, and vital signs..."
                  className="mt-1 w-full rounded-xl border border-[#DDDCD4] p-3 font-semibold"
                />
              </div>
              <div>
                <label className="block font-extrabold">Clinical Action Taken</label>
                <textarea
                  rows={2}
                  required
                  value={aefiForm.action_taken}
                  onChange={(e) =>
                    setAefiForm({ ...aefiForm, action_taken: e.target.value })
                  }
                  placeholder="Antihistamine / observation / regimen continuation notes..."
                  className="mt-1 w-full rounded-xl border border-[#DDDCD4] p-3 font-semibold"
                />
              </div>
              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setAefiModalOpen(false)}
                  className="min-h-[42px] rounded-xl border border-[#DDDCD4] px-4 py-2 font-extrabold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={aefiSubmitting}
                  className="min-h-[42px] rounded-xl bg-red-600 px-5 py-2 font-extrabold text-white hover:bg-red-700"
                >
                  {aefiSubmitting ? 'Saving AEFI...' : 'Save AEFI Report'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </>
  );
}

import { AlertTriangle, ShieldAlert, ShieldCheck, Stamp } from 'lucide-react';

export function DoctorDosingTab({
  doctorPrc,
  cases,
  selectedCaseId,
  setSelectedCaseId,
  populateDosingFromCase,
  dosingForm,
  setDosingForm,
  computedDosing,
  dosingSubmitting,
  handleDosingSignoffSubmit,
  handleQuickPrcSignoff,
}) {
  const requiresEquineOverride =
    computedDosing.hasEquineAllergy &&
    !dosingForm.erig_hrig_type.includes('HRIG') &&
    computedDosing.rigIu > 0;

  return (
    <div className="space-y-6">
      <div className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <span className="rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-extrabold uppercase text-[#118AB2]">
          Clinical Guardrails &amp; Electronic PRC Sign-Off
        </span>
        <h1 className="mt-1.5 text-xl font-extrabold sm:text-2xl">
          Weight-Based ERIG/HRIG Dosing Engine &amp; PhilHealth ABTP Registry
        </h1>
        <p className="text-xs opacity-75">
          Computes exact ERIG (40 IU/kg) &amp; HRIG (20 IU/kg) volumes, enforces the 2-dose booster guardrail for prior PEP &lt; 3 months, and stamps your PRC license ({doctorPrc}).
        </p>
      </div>

      <section className="grid gap-6 lg:grid-cols-12">
        <div className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs lg:col-span-7">
          <form onSubmit={handleDosingSignoffSubmit} className="space-y-4 text-xs">
            <div>
              <label htmlFor="dosing-case-select" className="block font-extrabold">
                Select Branch Patient Case
              </label>
              <select
                id="dosing-case-select"
                value={selectedCaseId}
                onChange={(e) => {
                  const id = e.target.value;
                  setSelectedCaseId(id);
                  const found = cases.find((c) => c.id === id);
                  if (found) populateDosingFromCase(found);
                }}
                className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] bg-[#F2F2ED] px-3.5 py-2 font-extrabold"
              >
                {cases.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.case_number} — {c.patient?.full_name || 'Patient'} (Cat{' '}
                    {c.exposure_category || 'II'} • {c.wound_site})
                  </option>
                ))}
              </select>
            </div>

            <div className="grid gap-3 sm:grid-cols-3">
              <div>
                <label htmlFor="dosing-weight-kg" className="block font-extrabold">
                  Patient Weight (kg)
                </label>
                <input
                  id="dosing-weight-kg"
                  type="number"
                  step="0.5"
                  min="2"
                  max="250"
                  required
                  value={dosingForm.patient_weight_kg}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      patient_weight_kg: e.target.value,
                    })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 text-sm font-extrabold"
                />
              </div>

              <div>
                <label htmlFor="dosing-exposure-category" className="block font-extrabold">
                  WHO Exposure Category
                </label>
                <select
                  id="dosing-exposure-category"
                  value={dosingForm.exposure_category}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      exposure_category: e.target.value,
                      is_high_risk_cat3: e.target.value === 'III',
                    })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="I">Category I (No Breach)</option>
                  <option value="II">Category II (Minor Scratch)</option>
                  <option value="III">Category III (Transdermal / Mucosal)</option>
                </select>
              </div>

              <div>
                <label htmlFor="dosing-rig-type" className="block font-extrabold">
                  RIG Biologic Type
                </label>
                <select
                  id="dosing-rig-type"
                  value={dosingForm.erig_hrig_type}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      erig_hrig_type: e.target.value,
                    })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="ERIG (Equirab 200 IU/mL)">
                    ERIG (40 IU/kg • 200 IU/mL)
                  </option>
                  <option value="HRIG (Berirab 150 IU/mL)">
                    HRIG (20 IU/kg • 150 IU/mL)
                  </option>
                </select>
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label htmlFor="dosing-anatomical-site" className="block font-extrabold">
                  Anatomical Wound Site
                </label>
                <input
                  id="dosing-anatomical-site"
                  type="text"
                  value={dosingForm.anatomical_site}
                  onChange={(e) =>
                    setDosingForm({ ...dosingForm, anatomical_site: e.target.value })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                />
              </div>
              <div>
                <label htmlFor="dosing-allergies" className="block font-extrabold">
                  Known Drug / Serum Allergies
                </label>
                <input
                  id="dosing-allergies"
                  type="text"
                  value={dosingForm.allergies}
                  onChange={(e) =>
                    setDosingForm({ ...dosingForm, allergies: e.target.value })
                  }
                  placeholder="None reported (or Equine Serum)"
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                />
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <label
                htmlFor="dosing-prior-pep"
                className="flex cursor-pointer items-center gap-2.5 rounded-xl border-2 border-[#118AB2]/40 bg-[#118AB2]/5 p-3 font-extrabold"
              >
                <input
                  id="dosing-prior-pep"
                  type="checkbox"
                  checked={dosingForm.prior_pep_within_3_months}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      prior_pep_within_3_months: e.target.checked,
                    })
                  }
                  className="h-4 w-4 accent-[#118AB2]"
                />
                <span>Prior PEP Completed Within 3 Months (Auto 2-Dose Booster)</span>
              </label>

              <label
                htmlFor="dosing-is-pregnant"
                className="flex cursor-pointer items-center gap-2.5 rounded-xl border border-[#DDDCD4] bg-[#F2F2ED]/60 p-3 font-extrabold"
              >
                <input
                  id="dosing-is-pregnant"
                  type="checkbox"
                  checked={dosingForm.is_pregnant}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      is_pregnant: e.target.checked,
                    })
                  }
                  className="h-4 w-4 accent-[#118AB2]"
                />
                <span>Patient is Pregnant (WHO Safe-PEP Guardrail)</span>
              </label>
            </div>

            <label
              htmlFor="dosing-philhealth-abtp"
              className="flex cursor-pointer items-center gap-2.5 rounded-xl border border-emerald-500/40 bg-emerald-500/10 p-3 font-extrabold"
            >
              <input
                id="dosing-philhealth-abtp"
                type="checkbox"
                checked={dosingForm.philhealth_abtp_validated}
                onChange={(e) =>
                  setDosingForm({
                    ...dosingForm,
                    philhealth_abtp_validated: e.target.checked,
                  })
                }
                className="h-4 w-4 accent-emerald-600"
              />
              <span>
                Validate for PhilHealth ABTP Claim &amp; Stamp Physician PRC ({doctorPrc})
              </span>
            </label>

            {requiresEquineOverride && (
              <label
                htmlFor="dosing-equine-override"
                className="flex cursor-pointer items-center gap-2.5 rounded-xl border-2 border-red-500/60 bg-red-500/10 p-3 font-extrabold text-red-700"
              >
                <input
                  id="dosing-equine-override"
                  type="checkbox"
                  checked={Boolean(dosingForm.equine_skin_test_override)}
                  onChange={(e) =>
                    setDosingForm({
                      ...dosingForm,
                      equine_skin_test_override: e.target.checked,
                    })
                  }
                  className="h-4 w-4 accent-red-600"
                />
                <span>
                  Confirmed negative equine skin test / HRIG unavailable override
                </span>
              </label>
            )}

            <button
              type="submit"
              disabled={
                dosingSubmitting ||
                (requiresEquineOverride && !dosingForm.equine_skin_test_override)
              }
              className="inline-flex min-h-[48px] w-full items-center justify-center gap-2 rounded-xl bg-[#118AB2] px-5 py-3 text-xs font-extrabold text-white shadow-md hover:bg-[#0D6E8E] disabled:opacity-60"
            >
              <Stamp className="h-4 w-4" />
              <span>
                {dosingSubmitting
                  ? 'Saving Dosing & Stamping PRC...'
                  : `Sign Off Dosing & Stamp PRC (${doctorPrc})`}
              </span>
            </button>
          </form>
        </div>

        <div className="space-y-4 lg:col-span-5">
          <div className="rounded-3xl border-2 border-[#118AB2] bg-white p-6 shadow-xs">
            <span className="rounded-full bg-[#118AB2]/15 px-3 py-1 text-[10px] font-extrabold uppercase text-[#118AB2]">
              Live Computed Output
            </span>
            <h2 className="mt-2 text-base font-extrabold">
              Calculated RIG Volume &amp; WHO Regimen
            </h2>

            <div className="mt-4 space-y-3 text-xs">
              <div className="rounded-2xl bg-[#F2F2ED] p-4">
                <span className="text-[10px] font-extrabold uppercase opacity-75">
                  Calculated RIG Dose &amp; Volume
                </span>
                <p className="mt-1 text-xl font-extrabold text-[#118AB2]">
                  {computedDosing.rigIu > 0
                    ? `${computedDosing.rigIu.toLocaleString()} IU (${computedDosing.rigMl} mL)`
                    : '0 IU (0.00 mL)'}
                </p>
                <p className="mt-0.5 text-[11px] font-bold opacity-80">
                  {computedDosing.rigSummary}
                </p>
              </div>

              <div className="rounded-2xl bg-[#F2F2ED] p-4">
                <span className="text-[10px] font-extrabold uppercase opacity-75">
                  Auto-Selected WHO / DOH Schedule
                </span>
                <p className="mt-1 text-sm font-extrabold text-emerald-600">
                  {computedDosing.regimenLabel}
                </p>
              </div>

              {computedDosing.priorPep && (
                <div className="rounded-2xl border-2 border-amber-400 bg-amber-50 p-3.5 text-amber-950">
                  <p className="flex items-center gap-1.5 font-extrabold">
                    <ShieldAlert className="h-4 w-4 shrink-0 text-amber-600" />
                    <span>OVER-VACCINATION GUARDRAIL ACTIVE</span>
                  </p>
                  <p className="mt-1 text-[11px] leading-relaxed">
                    Switched automatically to a <strong>2-dose booster schedule (Day 0 &amp; Day 3)</strong> and suppressed RIG infiltration.
                  </p>
                </div>
              )}

              {computedDosing.hasEquineAllergy && (
                <div className="rounded-2xl border-2 border-red-400 bg-red-50 p-3.5 text-red-950">
                  <p className="flex items-center gap-1.5 font-extrabold">
                    <AlertTriangle className="h-4 w-4 shrink-0 text-red-600" />
                    <span>EQUINE SERUM ALLERGY GUARDRAIL</span>
                  </p>
                  <p className="mt-1 text-[11px] leading-relaxed">
                    Switch biologic selection to <strong>HRIG (20 IU/kg @ 150 IU/mL)</strong> or perform mandatory skin test.
                  </p>
                </div>
              )}

              {dosingForm.is_pregnant && (
                <div className="rounded-2xl border-2 border-emerald-400 bg-emerald-50 p-3.5 text-emerald-950">
                  <p className="flex items-center gap-1.5 font-extrabold">
                    <ShieldCheck className="h-4 w-4 shrink-0 text-emerald-600" />
                    <span>PREGNANCY CLINICAL GUARDRAIL</span>
                  </p>
                  <p className="mt-1 text-[11px] leading-relaxed">
                    Pregnancy is never a contraindication to Rabies PEP or RIG infiltration.
                  </p>
                </div>
              )}
            </div>
          </div>
        </div>
      </section>

      <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <h2 className="text-base font-extrabold">
          Branch Animal Bite Registry &amp; Electronic PRC Sign-Off Ledger
        </h2>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full min-w-[840px] border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DDDCD4] bg-[#F2F2ED] text-[11px] font-extrabold uppercase">
                <th className="px-3.5 py-3">Case &amp; Patient</th>
                <th className="px-3.5 py-3">WHO Cat &amp; Site</th>
                <th className="px-3.5 py-3">Regimen &amp; RIG</th>
                <th className="px-3.5 py-3">PhilHealth ABTP</th>
                <th className="px-3.5 py-3">PRC Stamp</th>
                <th className="px-3.5 py-3 text-right">Sign-Off Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#DDDCD4]/70">
              {cases.map((c) => (
                <tr key={c.id}>
                  <td className="px-3.5 py-3">
                    <p className="font-extrabold">{c.patient?.full_name || 'Patient'}</p>
                    <p className="font-mono text-[11px] text-[#118AB2]">
                      {c.case_number}
                    </p>
                  </td>
                  <td className="px-3.5 py-3 font-bold">
                    Cat {c.exposure_category || 'II'} •{' '}
                    {c.anatomical_site || c.wound_site}
                  </td>
                  <td className="px-3.5 py-3">
                    <p className="font-bold">{c.regimen_type}</p>
                    {c.erig_hrig_iu > 0 && (
                      <p className="text-[11px] text-[#118AB2]">
                        {c.erig_hrig_type}: {c.erig_hrig_iu} IU ({c.erig_hrig_ml} mL)
                      </p>
                    )}
                  </td>
                  <td className="px-3.5 py-3">
                    <span
                      className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-extrabold ${
                        c.philhealth_abtp_validated
                          ? 'bg-emerald-100 text-emerald-900'
                          : 'bg-amber-100 text-amber-900'
                      }`}
                    >
                      {c.philhealth_abtp_validated ? 'ABTP Validated' : 'Pending ABTP'}
                    </span>
                  </td>
                  <td className="px-3.5 py-3 font-mono font-extrabold text-emerald-600">
                    {c.doctor_prc_signoff_license || 'Unsigned'}
                  </td>
                  <td className="px-3.5 py-3 text-right">
                    <button
                      type="button"
                      disabled={dosingSubmitting}
                      onClick={() => handleQuickPrcSignoff(c)}
                      className="inline-flex items-center gap-1.5 rounded-xl bg-[#118AB2] px-3.5 py-2 text-[11px] font-extrabold text-white hover:bg-[#0D6E8E]"
                    >
                      <Stamp className="h-3.5 w-3.5" />
                      <span>
                        {c.doctor_prc_signoff_license
                          ? 'Re-Stamp PRC'
                          : 'Stamp PRC & ABTP'}
                      </span>
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}

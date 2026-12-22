import { AlertTriangle, PhoneCall, ThermometerSnowflake } from 'lucide-react';

export function NurseDefaultersTab({
  branchLabel,
  coldForm,
  setColdForm,
  coldSubmitting,
  coldChainLogs,
  defaulters,
  handleColdChainSubmit,
  setCallTargetDose,
  setCallForm,
}) {
  return (
    <div className="space-y-6">
      <div className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <span className="rounded-full bg-red-100 px-3 py-1 text-[11px] font-extrabold uppercase text-red-800">
          Cold-Chain &amp; Defaulter Surveillance
        </span>
        <h1 className="mt-1.5 text-xl font-extrabold sm:text-2xl">
          2.0°C–8.0°C Shift Temperature Logger &amp; Cat III Defaulter Callbacks
        </h1>
        <p className="text-xs opacity-75">
          Record mandatory shift refrigerator temperatures and log phone follow-ups for priority Category III booster defaulters.
        </p>
      </div>

      <div className="grid gap-6 lg:grid-cols-12">
        <section className="space-y-4 lg:col-span-5">
          <div className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
            <h2 className="text-base font-extrabold">
              Log Shift Refrigerator Temperature (2.0°C – 8.0°C)
            </h2>
            <form onSubmit={handleColdChainSubmit} className="mt-4 space-y-3 text-xs">
              <div>
                <label className="block font-extrabold">
                  Refrigerator Temperature (°C)
                </label>
                <input
                  type="number"
                  step="0.1"
                  required
                  value={coldForm.temperature_c}
                  onChange={(e) =>
                    setColdForm({ ...coldForm, temperature_c: e.target.value })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3.5 py-2 text-base font-extrabold"
                />
              </div>
              <div>
                <label className="block font-extrabold">Clinical Shift Label</label>
                <select
                  value={coldForm.shift_label}
                  onChange={(e) =>
                    setColdForm({ ...coldForm, shift_label: e.target.value })
                  }
                  className="mt-1 min-h-[44px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="Morning Shift (08:00 AM)">Morning Shift (08:00 AM)</option>
                  <option value="Midday Check (12:00 PM)">Midday Check (12:00 PM)</option>
                  <option value="Afternoon Shift Check (02:00 PM)">
                    Afternoon Shift Check (02:00 PM)
                  </option>
                  <option value="Evening Closing (06:00 PM)">
                    Evening Closing (06:00 PM)
                  </option>
                </select>
              </div>

              {(Number(coldForm.temperature_c) < 2.0 ||
                Number(coldForm.temperature_c) > 8.0) && (
                <div className="rounded-xl border border-red-400 bg-red-50 p-3 text-red-900">
                  <p className="flex items-center gap-1.5 font-extrabold">
                    <AlertTriangle className="h-4 w-4 shrink-0 text-red-600" />
                    <span>COLD-CHAIN BREACH ALERT</span>
                  </p>
                  <p className="mt-0.5 text-[11px]">
                    Submitting {coldForm.temperature_c}°C will immediately flag a breach in the Owner Command Center.
                  </p>
                </div>
              )}

              <button
                type="submit"
                disabled={coldSubmitting}
                className="inline-flex min-h-[46px] w-full items-center justify-center gap-2 rounded-xl bg-[#118AB2] px-4 py-2.5 text-xs font-extrabold text-white hover:bg-[#0D6E8E]"
              >
                <ThermometerSnowflake className="h-4 w-4" />
                <span>
                  {coldSubmitting ? 'Saving to Supabase...' : 'Log Temperature'}
                </span>
              </button>
            </form>

            <div className="mt-5 space-y-2 border-t border-[#DDDCD4] pt-4 text-xs">
              <h3 className="font-extrabold uppercase tracking-wider opacity-75">
                Recent Shift Logs
              </h3>
              {coldChainLogs.slice(0, 5).map((log) => (
                <div
                  key={log.id}
                  className="flex items-center justify-between rounded-xl border border-[#DDDCD4] px-3 py-2"
                >
                  <div>
                    <p className="font-bold">{log.shift_label}</p>
                    <p className="text-[10px] opacity-70">
                      {new Date(log.recorded_at).toLocaleString('en-PH')}
                    </p>
                  </div>
                  <span
                    className={`rounded-full px-2.5 py-0.5 font-extrabold ${
                      log.is_breach
                        ? 'bg-red-600 text-white'
                        : 'bg-emerald-100 text-emerald-900'
                    }`}
                  >
                    {log.temperature_c}°C
                  </span>
                </div>
              ))}
            </div>
          </div>
        </section>

        <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs lg:col-span-7">
          <h2 className="text-base font-extrabold text-red-600">
            Priority Category III Booster Defaulters ({defaulters.length})
          </h2>
          <p className="text-xs opacity-75">
            Category III Day 3, 7, and 14 defaulters are ranked at the top for immediate telephone follow-up.
          </p>

          {defaulters.length === 0 ? (
            <div className="mt-4 rounded-2xl border border-[#DDDCD4] p-8 text-center text-xs font-bold opacity-75">
              No missed follow-ups recorded at {branchLabel} today.
            </div>
          ) : (
            <div className="mt-4 space-y-3 text-xs">
              {defaulters.map((d) => (
                <div
                  key={d.id}
                  className="rounded-2xl border-2 border-red-400/70 bg-red-50/40 p-4"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="rounded-full bg-red-600 px-2.5 py-0.5 text-[10px] font-extrabold text-white">
                      {d.priorityTier} • DAY {d.dose_day}
                    </span>
                    <span className="font-mono font-extrabold text-red-700">
                      Missed: {d.scheduled_date}
                    </span>
                  </div>

                  <h3 className="mt-2 text-base font-extrabold">
                    {d.patient?.full_name || 'Patient'} ({d.case_number})
                  </h3>
                  <p className="font-bold">
                    Phone: {d.patient?.phone || 'N/A'} • Site: {d.wound_site}
                  </p>

                  {d.callLogs?.length > 0 && (
                    <div className="mt-2.5 rounded-xl border border-[#DDDCD4] bg-white p-2.5 text-[11px]">
                      <p className="font-extrabold text-emerald-700">
                        Latest Callback: {d.callLogs[0].outcome}
                      </p>
                      <p className="opacity-80">{d.callLogs[0].notes}</p>
                    </div>
                  )}

                  <div className="mt-3 flex flex-wrap items-center justify-end gap-2">
                    <button
                      type="button"
                      onClick={() => {
                        setCallTargetDose(d);
                        setCallForm({
                          outcome: 'Reached — Confirmed Afternoon Arrival',
                          notes: '',
                          reschedule_date: new Date().toISOString().slice(0, 10),
                        });
                      }}
                      className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl bg-red-600 px-3.5 py-1.5 text-xs font-extrabold text-white hover:bg-red-700"
                    >
                      <PhoneCall className="h-3.5 w-3.5" />
                      <span>Log Follow-Up Call</span>
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

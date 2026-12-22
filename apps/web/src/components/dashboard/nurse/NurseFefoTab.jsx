import { FlaskConical, Stamp, Syringe } from 'lucide-react';

export function NurseFefoTab({
  activeVials,
  vaccineFefoBatches,
  scheduledBoosters,
  selectedFefoBatchId,
  setSelectedFefoBatchId,
  selectedActiveVialId,
  administeringId,
  nursePrc,
  formatCountdown,
  setOpenVialModal,
  handleAdministerDose,
}) {
  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <div>
          <span className="rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-extrabold uppercase text-[#118AB2]">
            6-Hour Open-Vial Timer &amp; FEFO Batch Discipline
          </span>
          <h1 className="mt-1.5 text-xl font-extrabold sm:text-2xl">
            Multi-Dose PVRV Countdown &amp; FEFO Dose Logger
          </h1>
          <p className="text-xs opacity-75">
            Track active 6-hour reconstituted vials, share remaining ID doses across waiting patients, and enforce First-Expiry First-Out batch selection.
          </p>
        </div>

        <button
          type="button"
          onClick={() => setOpenVialModal(true)}
          className="inline-flex min-h-[44px] items-center gap-1.5 rounded-xl bg-[#118AB2] px-4 py-2.5 text-xs font-extrabold text-white hover:bg-[#0D6E8E]"
        >
          <FlaskConical className="h-4 w-4" />
          <span>Open New Multi-Dose Vial</span>
        </button>
      </div>

      <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <h2 className="text-base font-extrabold">
          Active 6-Hour Reconstituted PVRV Vials ({activeVials.length})
        </h2>
        {activeVials.length === 0 ? (
          <div className="mt-4 rounded-2xl border border-[#DDDCD4] p-6 text-center text-xs font-bold opacity-75">
            No active open PVRV vials right now. Click &ldquo;Open New Multi-Dose Vial&rdquo; above to start a 6-hour timer.
          </div>
        ) : (
          <div className="mt-4 grid gap-4 md:grid-cols-2">
            {activeVials.map((vial) => (
              <div
                key={vial.id}
                className={`rounded-2xl border-2 p-4 ${
                  vial.isUnderOneHour
                    ? 'border-red-500 bg-red-50/40'
                    : 'border-[#118AB2] bg-[#F2F2ED]/50'
                }`}
              >
                <div className="flex items-center justify-between gap-2">
                  <span
                    className={`rounded-full px-2.5 py-0.5 text-[10px] font-extrabold uppercase ${
                      vial.isUnderOneHour
                        ? 'bg-red-600 text-white'
                        : 'bg-emerald-600 text-white'
                    }`}
                  >
                    {vial.isUnderOneHour
                      ? 'EXPIRING < 1 HOUR — PRIORITIZE ID PATIENTS'
                      : 'ACTIVE 6-HOUR MULTI-DOSE VIAL'}
                  </span>
                  <span className="font-mono text-xs font-extrabold">
                    Lot {vial.lot_number}
                  </span>
                </div>

                <div className="mt-3 flex items-baseline justify-between">
                  <div>
                    <p className="text-sm font-extrabold">{vial.vaccine_name}</p>
                    <p className="text-xs font-bold text-[#118AB2]">
                      {vial.remDoses} of {vial.total_doses} ID Doses Remaining
                    </p>
                  </div>
                  <div className="text-right">
                    <span className="block text-[10px] font-bold uppercase opacity-70">
                      6-Hr Discard Timer
                    </span>
                    <span
                      data-testid="open-vial-countdown"
                      className={`font-mono text-2xl font-extrabold ${
                        vial.isUnderOneHour ? 'text-red-600' : 'text-[#118AB2]'
                      }`}
                    >
                      {formatCountdown(vial.liveSeconds)}
                    </span>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs">
        <div className="flex flex-wrap items-center justify-between gap-3 pb-4">
          <div>
            <h2 className="text-base font-extrabold">
              FEFO Batch Selection &amp; PRC Dose Administration Ledger
            </h2>
            <p className="text-xs opacity-75">
              Select an in-stock FEFO batch below and click &ldquo;Administer &amp; Stamp PRC&rdquo; on any scheduled dose.
            </p>
          </div>
          <span className="inline-flex items-center gap-1.5 rounded-xl bg-[#118AB2]/15 px-3 py-1.5 font-mono text-xs font-extrabold text-[#118AB2]">
            <Stamp className="h-4 w-4" />
            <span>Nurse Stamp: {nursePrc}</span>
          </span>
        </div>

        <div className="grid gap-3 sm:grid-cols-3">
          {vaccineFefoBatches.map((batch) => {
            const isSelected = selectedFefoBatchId === batch.id;
            return (
              <button
                key={batch.id}
                type="button"
                onClick={() => setSelectedFefoBatchId(batch.id)}
                className={`flex flex-col justify-between rounded-2xl border-2 p-4 text-left text-xs transition ${
                  isSelected
                    ? 'border-[#118AB2] bg-[#118AB2]/10'
                    : 'border-[#DDDCD4] bg-[#F2F2ED]/50'
                }`}
              >
                <div>
                  <div className="flex items-center justify-between gap-1">
                    {batch.isRecommendedFefo ? (
                      <span className="rounded-full bg-emerald-600 px-2.5 py-0.5 text-[10px] font-extrabold text-white">
                        FEFO PRIORITY #1
                      </span>
                    ) : (
                      <span className="rounded-full bg-slate-200 px-2 py-0.5 text-[10px] font-bold text-slate-700">
                        Reserve Lot
                      </span>
                    )}
                    <span className="font-mono font-extrabold text-[#118AB2]">
                      {batch.stock_vials} vials
                    </span>
                  </div>
                  <p className="mt-2 font-extrabold">{batch.item_name}</p>
                  <p className="font-mono text-[11px] opacity-80">
                    Lot: {batch.batch_number}
                  </p>
                </div>
                <p className="mt-2 border-t border-[#DDDCD4] pt-2 text-[11px] font-bold text-amber-700">
                  Expires: {batch.expiry_date} ({batch.daysUntilExpiry}d)
                </p>
              </button>
            );
          })}
        </div>

        <div className="mt-5 overflow-x-auto">
          <table className="w-full min-w-[820px] border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DDDCD4] bg-[#F2F2ED] text-[11px] font-extrabold uppercase">
                <th className="px-3.5 py-3">Patient &amp; Case</th>
                <th className="px-3.5 py-3">PEP Milestone</th>
                <th className="px-3.5 py-3">Scheduled Date</th>
                <th className="px-3.5 py-3">Status / Lot &amp; PRC Stamp</th>
                <th className="px-3.5 py-3 text-right">FEFO Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#DDDCD4]/70">
              {scheduledBoosters.map((d) => (
                <tr key={d.id}>
                  <td className="px-3.5 py-3">
                    <div className="flex items-center gap-2">
                      <p className="font-extrabold">
                        {d.patient?.full_name || 'Patient'}
                      </p>
                      {d.canShareActiveVial && d.status !== 'completed' && (
                        <span className="rounded-full bg-emerald-600 px-2 py-0.5 text-[9px] font-extrabold text-white">
                          VIAL-SHARE
                        </span>
                      )}
                    </div>
                    <p className="font-mono text-[11px] text-[#118AB2]">
                      {d.case_number} • Cat {d.exposure_category}
                    </p>
                  </td>
                  <td className="px-3.5 py-3 font-extrabold">Day {d.dose_day}</td>
                  <td className="px-3.5 py-3 font-mono">{d.scheduled_date}</td>
                  <td className="px-3.5 py-3">
                    {d.status === 'completed' ? (
                      <div>
                        <span className="rounded-full bg-emerald-100 px-2.5 py-0.5 text-[10px] font-extrabold text-emerald-900">
                          COMPLETED
                        </span>
                        <p className="mt-1 font-mono text-[11px] opacity-80">
                          {d.vaccine_brand} • {d.lot_number}
                        </p>
                      </div>
                    ) : (
                      <span className="rounded-full bg-amber-100 px-2.5 py-0.5 text-[10px] font-extrabold uppercase text-amber-900">
                        {d.status}
                      </span>
                    )}
                  </td>
                  <td className="px-3.5 py-3 text-right">
                    {d.status !== 'completed' && (
                      <button
                        type="button"
                        disabled={administeringId === d.id}
                        onClick={() =>
                          handleAdministerDose(d, {
                            useOpenVialId: selectedActiveVialId || null,
                          })
                        }
                        className="inline-flex items-center gap-1.5 rounded-xl bg-[#118AB2] px-3.5 py-2 text-[11px] font-extrabold text-white hover:bg-[#0D6E8E]"
                      >
                        <Syringe className="h-3.5 w-3.5" />
                        <span>
                          {administeringId === d.id
                            ? 'Stamping...'
                            : `Administer & Stamp ${nursePrc}`}
                        </span>
                      </button>
                    )}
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

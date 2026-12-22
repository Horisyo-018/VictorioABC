import { X } from 'lucide-react';

export function NurseModals({
  branchLabel,
  vaccineFefoBatches,
  openVialModal,
  setOpenVialModal,
  selectedBatchForVial,
  setSelectedBatchForVial,
  vialDoseCap,
  setVialDoseCap,
  vialSubmitting,
  handleOpenVialSubmit,
  walkInModalOpen,
  setWalkInModalOpen,
  walkInForm,
  setWalkInForm,
  walkInSubmitting,
  handleWalkInSubmit,
  callTargetDose,
  setCallTargetDose,
  callForm,
  setCallForm,
  callSubmitting,
  handleDefaulterCallSubmit,
}) {
  return (
    <>
      {openVialModal && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Open Multi-Dose PVRV Vial"
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/65 p-4 backdrop-blur-xs"
        >
          <div className="w-full max-w-md rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-2xl">
            <div className="flex items-center justify-between border-b border-[#DDDCD4] pb-3">
              <h2 className="text-base font-extrabold">
                Open Multi-Dose PVRV Vial (6-Hr Timer)
              </h2>
              <button
                type="button"
                onClick={() => setOpenVialModal(false)}
                className="rounded-xl border border-[#DDDCD4] p-1.5"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleOpenVialSubmit} className="mt-4 space-y-3 text-xs">
              <div>
                <label className="block font-extrabold">
                  Select FEFO Vaccine Batch
                </label>
                <select
                  value={selectedBatchForVial}
                  onChange={(e) => setSelectedBatchForVial(e.target.value)}
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  {vaccineFefoBatches.map((b) => (
                    <option key={b.id} value={b.id}>
                      {b.isRecommendedFefo ? '[FEFO #1] ' : ''}
                      {b.item_name} — Lot {b.batch_number} (Exp: {b.expiry_date} •{' '}
                      {b.stock_vials} vials)
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label className="block font-extrabold">
                  Intradermal (ID) Doses Capacity per Vial
                </label>
                <select
                  value={vialDoseCap}
                  onChange={(e) => setVialDoseCap(Number(e.target.value))}
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value={5}>5 Intradermal (ID) Doses (0.5mL Vial)</option>
                  <option value={8}>8 Intradermal (ID) Doses (1.0mL Vial)</option>
                </select>
              </div>
              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setOpenVialModal(false)}
                  className="min-h-[42px] rounded-xl border border-[#DDDCD4] px-4 py-2 font-extrabold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={vialSubmitting}
                  className="min-h-[42px] rounded-xl bg-[#118AB2] px-5 py-2 font-extrabold text-white hover:bg-[#0D6E8E]"
                >
                  {vialSubmitting ? 'Starting 6-Hr Timer...' : 'Open Vial & Start 6-Hr Timer'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {walkInModalOpen && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Register Walk-In Bite Patient"
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/65 p-4 backdrop-blur-xs"
        >
          <div className="w-full max-w-lg rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-2xl">
            <div className="flex items-center justify-between border-b border-[#DDDCD4] pb-3">
              <h2 className="text-base font-extrabold">
                Walk-In Patient Registration &amp; Triage ({branchLabel})
              </h2>
              <button
                type="button"
                onClick={() => setWalkInModalOpen(false)}
                className="rounded-xl border border-[#DDDCD4] p-1.5"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleWalkInSubmit} className="mt-4 space-y-3 text-xs">
              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="block font-extrabold">Patient Full Name</label>
                  <input
                    type="text"
                    required
                    value={walkInForm.full_name}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, full_name: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                  />
                </div>
                <div>
                  <label className="block font-extrabold">Mobile Number</label>
                  <input
                    type="text"
                    required
                    value={walkInForm.phone}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, phone: e.target.value })
                    }
                    placeholder="09171234567"
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                  />
                </div>
              </div>

              <div className="grid gap-3 sm:grid-cols-3">
                <div>
                  <label className="block font-extrabold">Age</label>
                  <input
                    type="number"
                    value={walkInForm.age}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, age: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                  />
                </div>
                <div>
                  <label className="block font-extrabold">Sex</label>
                  <select
                    value={walkInForm.sex}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, sex: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                  >
                    <option value="male">Male</option>
                    <option value="female">Female</option>
                  </select>
                </div>
                <div>
                  <label className="block font-extrabold">Biting Animal</label>
                  <select
                    value={walkInForm.animal_type}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, animal_type: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                  >
                    <option value="dog">Dog</option>
                    <option value="cat">Cat</option>
                    <option value="other">Other Mammal</option>
                  </select>
                </div>
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="block font-extrabold">Anatomical Wound Site</label>
                  <input
                    type="text"
                    required
                    value={walkInForm.wound_site}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, wound_site: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                  />
                </div>
                <div>
                  <label className="block font-extrabold">Address / Barangay</label>
                  <input
                    type="text"
                    required
                    value={walkInForm.address}
                    onChange={(e) =>
                      setWalkInForm({ ...walkInForm, address: e.target.value })
                    }
                    className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                  />
                </div>
              </div>

              <div>
                <label className="block font-extrabold">
                  Nurse Triage &amp; Wound Washing Notes
                </label>
                <textarea
                  rows={2}
                  value={walkInForm.notes}
                  onChange={(e) =>
                    setWalkInForm({ ...walkInForm, notes: e.target.value })
                  }
                  className="mt-1 w-full rounded-xl border border-[#DDDCD4] p-3 font-semibold"
                />
              </div>

              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setWalkInModalOpen(false)}
                  className="min-h-[42px] rounded-xl border border-[#DDDCD4] px-4 py-2 font-extrabold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={walkInSubmitting}
                  className="min-h-[42px] rounded-xl bg-emerald-600 px-5 py-2 font-extrabold text-white hover:bg-emerald-700"
                >
                  {walkInSubmitting ? 'Encrypting & Saving...' : 'Register & Forward to Doctor'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {callTargetDose && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Log Defaulter Follow-Up Call"
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/65 p-4 backdrop-blur-xs"
        >
          <div className="w-full max-w-md rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-2xl">
            <div className="flex items-center justify-between border-b border-[#DDDCD4] pb-3">
              <h2 className="text-base font-extrabold">
                Log Defaulter Callback ({callTargetDose.patient?.full_name})
              </h2>
              <button
                type="button"
                onClick={() => setCallTargetDose(null)}
                className="rounded-xl border border-[#DDDCD4] p-1.5"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleDefaulterCallSubmit} className="mt-4 space-y-3 text-xs">
              <div>
                <label className="block font-extrabold">Call Outcome</label>
                <select
                  value={callForm.outcome}
                  onChange={(e) =>
                    setCallForm({ ...callForm, outcome: e.target.value })
                  }
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-extrabold"
                >
                  <option value="Reached — Confirmed Afternoon Arrival">
                    Reached — Confirmed Afternoon Arrival
                  </option>
                  <option value="Reached — Rescheduled for Tomorrow">
                    Reached — Rescheduled for Tomorrow
                  </option>
                  <option value="Unreachable — Sent SMS Reminder & Emergency Contact Alert">
                    Unreachable — Sent SMS Reminder &amp; Emergency Contact Alert
                  </option>
                  <option value="Completed Booster at Sister Victorio ABC Branch">
                    Completed Booster at Sister Victorio ABC Branch
                  </option>
                </select>
              </div>
              <div>
                <label className="block font-extrabold">Reschedule Booster Date (Optional)</label>
                <input
                  type="date"
                  value={callForm.reschedule_date}
                  onChange={(e) =>
                    setCallForm({ ...callForm, reschedule_date: e.target.value })
                  }
                  className="mt-1 min-h-[42px] w-full rounded-xl border border-[#DDDCD4] px-3 py-2 font-semibold"
                />
              </div>
              <div>
                <label className="block font-extrabold">Call Notes</label>
                <textarea
                  rows={2}
                  required
                  value={callForm.notes}
                  onChange={(e) =>
                    setCallForm({ ...callForm, notes: e.target.value })
                  }
                  placeholder="Document conversation details and patient commitment..."
                  className="mt-1 w-full rounded-xl border border-[#DDDCD4] p-3 font-semibold"
                />
              </div>
              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setCallTargetDose(null)}
                  className="min-h-[42px] rounded-xl border border-[#DDDCD4] px-4 py-2 font-extrabold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={callSubmitting}
                  className="min-h-[42px] rounded-xl bg-red-600 px-5 py-2 font-extrabold text-white hover:bg-red-700"
                >
                  {callSubmitting ? 'Saving Call Log...' : 'Save Follow-Up Log'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </>
  );
}

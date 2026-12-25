import { useCallback, useEffect, useState } from 'react';
import {
  Send,
  RefreshCw,
  CheckCircle2,
  AlertTriangle,
  MessageSquare,
  Clock,
} from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { getBranchBySlug, formatBranchLabel } from '../../config/branches';
import {
  submitStaffAdminReport,
  fetchBranchStaffReports,
  subscribeStaffAdminReportsRealtime,
} from '../../lib/clinicalSupabase';

const REPORT_TYPES = [
  { id: 'shift_summary', label: 'End-of-Shift Summary' },
  { id: 'restock_request', label: 'Restock Request' },
  { id: 'cold_chain_incident', label: 'Cold-Chain Incident' },
  { id: 'clinical_escalation', label: 'Clinical Escalation' },
  { id: 'general_notice', label: 'General Notice' },
];

export function StaffReportToAdminTab({ isDark = false }) {
  const { profile } = useAuth();
  const hasAssignedBranch = Boolean(profile?.branch_id);
  const branchObj = hasAssignedBranch ? getBranchBySlug(profile.branch_id) : null;
  const branchId = branchObj?.id || '';
  const branchLabel = branchObj ? formatBranchLabel(branchObj) : 'Unassigned Branch';

  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [notice, setNotice] = useState('');
  const [error, setError] = useState('');

  const [form, setForm] = useState({
    report_type: 'shift_summary',
    priority: 'normal',
    title: '',
    message: '',
    // Contextual structured payload fields
    patients_seen: '',
    doses_given: '',
    shift_collections_php: '',
    requested_vaccine: 'PVRV (Verorab / Speeda)',
    requested_vials: '10',
    recorded_temp_c: '',
  });

  const loadReports = useCallback(async () => {
    if (!branchId) {
      setReports([]);
      setLoading(false);
      return;
    }
    setLoading(true);
    setError('');
    try {
      const rows = await fetchBranchStaffReports(branchId);
      setReports(rows);
    } catch (err) {
      setError(err?.message || 'Unable to load branch submissions.');
    } finally {
      setLoading(false);
    }
  }, [branchId]);

  useEffect(() => {
    loadReports();
    const unsub = subscribeStaffAdminReportsRealtime(() => {
      loadReports();
    });
    return unsub;
  }, [loadReports]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setNotice('');
    if (!branchId) {
      setError('No branch is assigned to your profile. Please contact Administration before submitting.');
      return;
    }
    if (!form.title.trim() || !form.message.trim()) {
      setError('Please enter both a report title and detailed message.');
      return;
    }

    const payload = {};
    if (form.report_type === 'shift_summary') {
      if (form.patients_seen) payload.patients_seen = Number(form.patients_seen);
      if (form.doses_given) payload.doses_given = Number(form.doses_given);
      if (form.shift_collections_php) {
        payload.shift_collections_php = Number(form.shift_collections_php);
      }
    } else if (form.report_type === 'restock_request') {
      payload.requested_vaccine = form.requested_vaccine;
      payload.requested_vials = Number(form.requested_vials) || 1;
    } else if (form.report_type === 'cold_chain_incident' && form.recorded_temp_c) {
      payload.recorded_temp_c = Number(form.recorded_temp_c);
    }

    setSubmitting(true);
    try {
      await submitStaffAdminReport({
        branchId,
        submittedBy: profile.id,
        reportType: form.report_type,
        priority: form.priority,
        title: form.title,
        message: form.message,
        payload,
      });
      setNotice('Report sent live to Administration. You can track status and replies below.');
      setForm((p) => ({
        ...p,
        title: '',
        message: '',
        patients_seen: '',
        doses_given: '',
        shift_collections_php: '',
        recorded_temp_c: '',
      }));
      await loadReports();
    } catch (err) {
      setError(err?.message || 'Failed to submit report to Admin.');
    } finally {
      setSubmitting(false);
    }
  };

  const cardClass = `rounded-xl border vco-transition ${
    isDark
      ? 'border-slate-700 bg-[#1E293B] text-slate-100'
      : 'border-[#C4C6CF] bg-white text-[#00142F]'
  }`;
  const inputClass = `w-full rounded-lg border px-3.5 py-2.5 text-sm font-medium focus:border-[#118AB2] focus:outline-none ${
    isDark
      ? 'border-slate-700 bg-slate-900 text-slate-100'
      : 'border-[#C4C6CF] bg-[#FAF9FC] text-[#00142F] focus:bg-white'
  }`;

  return (
    <div className="vco-ops mx-auto max-w-5xl space-y-6">
      <div className={`${cardClass} p-6`}>
        <div className="border-b border-[#C4C6CF]/60 pb-4">
          <span className="rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-[#118AB2]">
            Live Staff-to-Admin Pipeline · {branchLabel}
          </span>
          <h1 className="vco-display mt-1.5 text-2xl font-bold">Report to Administration</h1>
          <p className="mt-1 text-xs opacity-75">
            Send end-of-shift summaries, restock requests, cold-chain incidents, or escalations straight to the Owner Console in real time.
          </p>
        </div>

        <form onSubmit={handleSubmit} className="mt-5 space-y-4">
          {!branchId && (
            <div className="flex items-center gap-2 rounded-lg border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-3.5 py-2.5 text-xs font-bold text-[#BA1A1A]">
              <AlertTriangle className="h-4 w-4 shrink-0" />
              <span>
                Your profile does not have an assigned branch yet. Submission is disabled until Administration assigns your branch.
              </span>
            </div>
          )}
          <div className="grid gap-4 sm:grid-cols-2">
            <div>
              <label htmlFor="staff-report-type" className="mb-1 block text-xs font-bold">
                Report Type
              </label>
              <select
                id="staff-report-type"
                value={form.report_type}
                onChange={(e) => setForm((p) => ({ ...p, report_type: e.target.value }))}
                className={inputClass}
              >
                {REPORT_TYPES.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.label}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label htmlFor="staff-report-priority" className="mb-1 block text-xs font-bold">
                Priority
              </label>
              <select
                id="staff-report-priority"
                value={form.priority}
                onChange={(e) => setForm((p) => ({ ...p, priority: e.target.value }))}
                className={inputClass}
              >
                <option value="low">Low</option>
                <option value="normal">Normal</option>
                <option value="high">High</option>
                <option value="urgent">Urgent</option>
              </select>
            </div>
          </div>

          {/* Contextual Structured Metrics */}
          {form.report_type === 'shift_summary' && (
            <div
              className={`grid gap-3 rounded-xl border p-4 sm:grid-cols-3 ${
                isDark
                  ? 'border-slate-700 bg-slate-900/70'
                  : 'border-[#C4C6CF]/60 bg-[#F5F3F6]'
              }`}
            >
              <div>
                <label htmlFor="staff-report-patients-seen" className="mb-1 block text-xs font-bold">
                  Patients Seen
                </label>
                <input
                  id="staff-report-patients-seen"
                  type="number"
                  min={0}
                  placeholder="0"
                  value={form.patients_seen}
                  onChange={(e) => setForm((p) => ({ ...p, patients_seen: e.target.value }))}
                  className={`${inputClass} vco-mono vco-num`}
                />
              </div>
              <div>
                <label htmlFor="staff-report-doses-given" className="mb-1 block text-xs font-bold">
                  Doses Administered
                </label>
                <input
                  id="staff-report-doses-given"
                  type="number"
                  min={0}
                  placeholder="0"
                  value={form.doses_given}
                  onChange={(e) => setForm((p) => ({ ...p, doses_given: e.target.value }))}
                  className={`${inputClass} vco-mono vco-num`}
                />
              </div>
              <div>
                <label htmlFor="staff-report-collections" className="mb-1 block text-xs font-bold">
                  Shift Collections (₱)
                </label>
                <input
                  id="staff-report-collections"
                  type="number"
                  min={0}
                  placeholder="0"
                  value={form.shift_collections_php}
                  onChange={(e) =>
                    setForm((p) => ({ ...p, shift_collections_php: e.target.value }))
                  }
                  className={`${inputClass} vco-mono vco-num`}
                />
              </div>
            </div>
          )}

          {form.report_type === 'restock_request' && (
            <div
              className={`grid gap-3 rounded-xl border p-4 sm:grid-cols-2 ${
                isDark
                  ? 'border-slate-700 bg-slate-900/70'
                  : 'border-[#C4C6CF]/60 bg-[#F5F3F6]'
              }`}
            >
              <div>
                <label htmlFor="staff-report-vaccine" className="mb-1 block text-xs font-bold">
                  Requested Vaccine / Biologic
                </label>
                <select
                  id="staff-report-vaccine"
                  value={form.requested_vaccine}
                  onChange={(e) => setForm((p) => ({ ...p, requested_vaccine: e.target.value }))}
                  className={inputClass}
                >
                  <option value="PVRV (Verorab / Speeda)">PVRV (Verorab / Speeda)</option>
                  <option value="ERIG 200 IU/mL">ERIG 200 IU/mL</option>
                  <option value="HRIG 150 IU/mL">HRIG 150 IU/mL</option>
                  <option value="Tetanus Toxoid (TT)">Tetanus Toxoid (TT)</option>
                </select>
              </div>
              <div>
                <label htmlFor="staff-report-vials" className="mb-1 block text-xs font-bold">
                  Quantity (Vials)
                </label>
                <input
                  id="staff-report-vials"
                  type="number"
                  min={1}
                  value={form.requested_vials}
                  onChange={(e) => setForm((p) => ({ ...p, requested_vials: e.target.value }))}
                  className={`${inputClass} vco-mono vco-num`}
                />
              </div>
            </div>
          )}

          {form.report_type === 'cold_chain_incident' && (
            <div className="rounded-xl border border-[#BA1A1A]/40 bg-[#BA1A1A]/5 p-4">
              <label htmlFor="staff-report-temp" className="mb-1 block text-xs font-bold text-[#BA1A1A]">
                Recorded Refrigerator Temperature (°C)
              </label>
              <input
                id="staff-report-temp"
                type="number"
                step="0.1"
                placeholder="e.g. 9.4"
                value={form.recorded_temp_c}
                onChange={(e) => setForm((p) => ({ ...p, recorded_temp_c: e.target.value }))}
                className={`${inputClass} vco-mono vco-num max-w-xs`}
              />
            </div>
          )}

          <div>
            <label htmlFor="staff-report-title" className="mb-1 block text-xs font-bold">
              Report Title
            </label>
            <input
              id="staff-report-title"
              type="text"
              required
              placeholder="e.g. Evening Shift Summary / Urgent ERIG Restock Needed"
              value={form.title}
              onChange={(e) => setForm((p) => ({ ...p, title: e.target.value }))}
              className={inputClass}
            />
          </div>

          <div>
            <label htmlFor="staff-report-details" className="mb-1 block text-xs font-bold">
              Details
            </label>
            <textarea
              id="staff-report-details"
              rows={3}
              required
              placeholder="Provide clinical, stock, or operational details for Administration..."
              value={form.message}
              onChange={(e) => setForm((p) => ({ ...p, message: e.target.value }))}
              className={inputClass}
            />
          </div>

          {notice && (
            <div className="flex items-center gap-2 rounded-lg border border-[#006D30]/40 bg-[#A3EFCD]/35 px-3.5 py-2.5 text-xs font-bold text-[#006D30]">
              <CheckCircle2 className="h-4 w-4 shrink-0" />
              <span>{notice}</span>
            </div>
          )}
          {error && (
            <div className="flex items-center gap-2 rounded-lg border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-3.5 py-2.5 text-xs font-bold text-[#BA1A1A]">
              <AlertTriangle className="h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <div className="flex justify-end">
            <button
              type="submit"
              disabled={submitting || !branchId}
              data-testid="submit-staff-report-btn"
              className="inline-flex min-h-[44px] items-center gap-2 rounded-lg bg-[#00142F] px-5 py-2.5 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
            >
              <Send className="h-4 w-4" />
              <span>{submitting ? 'Sending to Admin...' : 'Send Report to Admin'}</span>
            </button>
          </div>
        </form>
      </div>

      {/* My Branch Submissions History */}
      <div className={`${cardClass} p-6 space-y-4`}>
        <div className="flex items-center justify-between gap-2 border-b border-[#C4C6CF]/60 pb-3">
          <h2 className="vco-display text-lg font-bold">My Branch Submissions ({reports.length})</h2>
          <button
            type="button"
            onClick={loadReports}
            className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
        </div>

        {reports.length === 0 ? (
          <p className="py-6 text-center text-xs opacity-70">
            No reports submitted from {branchLabel} yet.
          </p>
        ) : (
          <div className="space-y-3">
            {reports.map((rep) => (
              <div
                key={rep.id}
                className={`rounded-xl border p-4 space-y-2 ${
                  isDark
                    ? 'border-slate-700 bg-slate-900/75 text-slate-100'
                    : 'border-[#C4C6CF]/70 bg-[#F5F3F6]/60'
                }`}
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-sm font-bold">{rep.title}</span>
                    <span className="rounded-full bg-[#00142F]/10 px-2 py-0.5 text-[10px] font-bold uppercase">
                      {rep.report_type.replace(/_/g, ' ')}
                    </span>
                    <span
                      className={`rounded-full px-2 py-0.5 text-[10px] font-bold uppercase ${
                        rep.priority === 'urgent' || rep.priority === 'high'
                          ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                          : 'bg-[#C4C6CF]/40'
                      }`}
                    >
                      {rep.priority}
                    </span>
                  </div>
                  <span
                    className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                      rep.status === 'resolved'
                        ? 'bg-[#A3EFCD] text-[#006D30]'
                        : rep.status === 'reviewed'
                          ? 'bg-[#118AB2]/15 text-[#118AB2]'
                          : 'bg-[#904D00]/15 text-[#904D00]'
                    }`}
                  >
                    {rep.status}
                  </span>
                </div>
                <p className="text-xs opacity-85">{rep.message}</p>
                <p className="vco-mono flex items-center gap-1 text-[11px] opacity-65">
                  <Clock className="h-3 w-3" />
                  <span>{new Date(rep.created_at).toLocaleString('en-PH')}</span>
                </p>
                {rep.admin_response && (
                  <div className="mt-2 flex items-start gap-2 rounded-lg border border-[#1B6B50]/40 bg-[#A3EFCD]/25 px-3 py-2 text-xs">
                    <MessageSquare className="mt-0.5 h-3.5 w-3.5 shrink-0 text-[#006D30]" />
                    <div>
                      <p className="font-bold text-[#006D30]">Admin Response:</p>
                      <p className="opacity-90">{rep.admin_response}</p>
                    </div>
                  </div>
                )}
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

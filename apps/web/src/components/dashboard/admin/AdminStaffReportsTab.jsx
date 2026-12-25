import { useCallback, useEffect, useState } from 'react';
import {
  RefreshCw,
  X,
  CheckCircle2,
  AlertTriangle,
  MessageSquare,
} from 'lucide-react';
import {
  fetchAllStaffAdminReports,
  reviewStaffAdminReport,
  subscribeStaffAdminReportsRealtime,
} from '../../../lib/clinicalSupabase';

export function AdminStaffReportsTab({
  cardClass,
  bandClass,
  inputClass,
  isDark,
  branches,
  currentAdminId,
  setPendingStaffReportsCount,
  formatDateTime,
}) {
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const [branchFilter, setBranchFilter] = useState('all');
  const [typeFilter, setTypeFilter] = useState('all');
  const [priorityFilter, setPriorityFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('pending');

  const [selectedReport, setSelectedReport] = useState(null);
  const [replyText, setReplyText] = useState('');
  const [savingReply, setSavingReply] = useState(false);

  const loadInbox = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const { rows, pendingCount } = await fetchAllStaffAdminReports({
        branchId: branchFilter,
        reportType: typeFilter,
        priority: priorityFilter,
        status: statusFilter,
      });
      setReports(rows);
      if (typeof setPendingStaffReportsCount === 'function') {
        setPendingStaffReportsCount(pendingCount);
      }
    } catch (err) {
      setError(err?.message || 'Failed to load Staff Reports inbox.');
    } finally {
      setLoading(false);
    }
  }, [branchFilter, typeFilter, priorityFilter, statusFilter, setPendingStaffReportsCount]);

  useEffect(() => {
    loadInbox();
    const unsub = subscribeStaffAdminReportsRealtime(() => loadInbox());
    return unsub;
  }, [loadInbox]);

  useEffect(() => {
    if (!selectedReport) return undefined;
    const handleKeyDown = (e) => {
      if (e.key === 'Escape') {
        setSelectedReport(null);
      }
    };
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [selectedReport]);

  const handleUpdateStatus = async (nextStatus) => {
    if (!selectedReport?.id) return;
    setSavingReply(true);
    setError('');
    setNotice('');
    try {
      await reviewStaffAdminReport(selectedReport.id, {
        status: nextStatus,
        adminResponse: replyText,
        reviewedBy: currentAdminId,
      });
      setNotice(`Report "${selectedReport.title}" marked as ${nextStatus}.`);
      setSelectedReport(null);
      setReplyText('');
      await loadInbox();
    } catch (err) {
      setError(err?.message || 'Failed to update report status.');
    } finally {
      setSavingReply(false);
    }
  };

  return (
    <div className="space-y-5">
      {notice && (
        <div className="flex items-center gap-2 rounded-xl border border-[#006D30]/40 bg-[#A3EFCD]/35 px-4 py-3 text-xs font-bold text-[#006D30]">
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          <span>{notice}</span>
        </div>
      )}
      {error && (
        <div className="flex items-center justify-between gap-2 rounded-xl border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-4 py-3 text-xs font-bold text-[#BA1A1A]">
          <span className="flex items-center gap-2">
            <AlertTriangle className="h-4 w-4 shrink-0" />
            <span>{error}</span>
          </span>
          <button
            type="button"
            onClick={loadInbox}
            className="rounded-lg bg-[#BA1A1A] px-3 py-1 text-white"
          >
            Retry
          </button>
        </div>
      )}

      {/* Filter Bar */}
      <div className={`${cardClass} flex flex-wrap items-center justify-between gap-3 p-4`}>
        <div className="flex flex-wrap gap-1.5">
          {['pending', 'reviewed', 'resolved', 'all'].map((st) => (
            <button
              key={st}
              type="button"
              onClick={() => setStatusFilter(st)}
              className={`rounded-lg px-3.5 py-1.5 text-xs font-bold capitalize vco-transition ${
                statusFilter === st
                  ? 'bg-[#00142F] text-white'
                  : isDark
                    ? 'bg-slate-800 text-slate-200 hover:bg-slate-700'
                    : 'bg-[#F5F3F6] text-[#00142F]'
              }`}
            >
              {st}
            </button>
          ))}
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <label htmlFor="admin-reports-branch-filter" className="sr-only">
            Filter by branch
          </label>
          <select
            id="admin-reports-branch-filter"
            value={branchFilter}
            onChange={(e) => setBranchFilter(e.target.value)}
            className={`rounded-lg border px-2.5 py-1.5 text-xs font-bold ${
              isDark
                ? 'border-slate-700 bg-slate-900 text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <option value="all">All Branches</option>
            {branches.map((b) => (
              <option key={b.id} value={b.id}>
                {b.short_name || b.shortName}
              </option>
            ))}
          </select>

          <label htmlFor="admin-reports-type-filter" className="sr-only">
            Filter by report type
          </label>
          <select
            id="admin-reports-type-filter"
            value={typeFilter}
            onChange={(e) => setTypeFilter(e.target.value)}
            className={`rounded-lg border px-2.5 py-1.5 text-xs font-bold ${
              isDark
                ? 'border-slate-700 bg-slate-900 text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <option value="all">All Types</option>
            <option value="shift_summary">Shift Summary</option>
            <option value="restock_request">Restock Request</option>
            <option value="cold_chain_incident">Cold-Chain Incident</option>
            <option value="clinical_escalation">Clinical Escalation</option>
            <option value="general_notice">General Notice</option>
          </select>

          <label htmlFor="admin-reports-priority-filter" className="sr-only">
            Filter by priority
          </label>
          <select
            id="admin-reports-priority-filter"
            value={priorityFilter}
            onChange={(e) => setPriorityFilter(e.target.value)}
            className={`rounded-lg border px-2.5 py-1.5 text-xs font-bold ${
              isDark
                ? 'border-slate-700 bg-slate-900 text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <option value="all">All Priorities</option>
            <option value="urgent">Urgent</option>
            <option value="high">High</option>
            <option value="normal">Normal</option>
            <option value="low">Low</option>
          </select>

          <button
            type="button"
            onClick={loadInbox}
            className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
        </div>
      </div>

      {/* Staff Submissions Table */}
      <div className={`${cardClass} overflow-hidden`}>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[820px] text-left text-sm">
            <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
              <tr>
                <th className="px-5 py-3">Branch &amp; Sender</th>
                <th className="px-4 py-3">Report &amp; Type</th>
                <th className="px-4 py-3">Priority</th>
                <th className="px-4 py-3">Submitted</th>
                <th className="px-5 py-3 text-right">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#C4C6CF]/50">
              {reports.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-5 py-8 text-center text-xs opacity-70">
                    {loading ? 'Loading live staff submissions...' : 'No staff reports match the active filter.'}
                  </td>
                </tr>
              ) : (
                reports.map((rep) => (
                  <tr
                    key={rep.id}
                    onClick={() => {
                      setSelectedReport(rep);
                      setReplyText(rep.admin_response || '');
                    }}
                    className={`cursor-pointer vco-transition ${
                      isDark ? 'hover:bg-slate-800/75' : 'hover:bg-[#F5F3F6]/75'
                    }`}
                  >
                    <td className="px-5 py-3.5">
                      <p className="font-bold">{rep.branch_name}</p>
                      <p className="text-xs opacity-75">
                        {rep.sender_name} · <span className="uppercase">{rep.sender_role}</span>
                      </p>
                    </td>
                    <td className="px-4 py-3.5">
                      <p className="font-bold">{rep.title}</p>
                      <p className="text-xs opacity-75 uppercase">
                        {rep.report_type.replace(/_/g, ' ')}
                      </p>
                    </td>
                    <td className="px-4 py-3.5">
                      <span
                        className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                          rep.priority === 'urgent' || rep.priority === 'high'
                            ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                            : isDark
                              ? 'bg-slate-800 text-slate-200'
                              : 'bg-[#F5F3F6] text-[#00142F]'
                        }`}
                      >
                        {rep.priority}
                      </span>
                    </td>
                    <td className="vco-mono px-4 py-3.5 text-xs">
                      {formatDateTime(rep.created_at)}
                    </td>
                    <td className="px-5 py-3.5 text-right">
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
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Inspection & Response Slide-Over Drawer */}
      {selectedReport && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="admin-report-drawer-title"
          className="fixed inset-0 z-50 flex justify-end bg-slate-950/50 backdrop-blur-xs"
        >
          <div
            className={`vco-drawer flex h-full w-full max-w-lg flex-col justify-between border-l p-6 ${
              isDark
                ? 'border-slate-700 bg-[#1E293B] text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <div className="space-y-4 overflow-y-auto pr-1">
              <div className="flex items-start justify-between gap-3 border-b border-[#C4C6CF]/70 pb-4">
                <div>
                  <span className="vco-mono text-[11px] font-bold uppercase text-[#1B6B50]">
                    {selectedReport.branch_name} · {selectedReport.report_type.replace(/_/g, ' ')}
                  </span>
                  <h3 id="admin-report-drawer-title" className="vco-display mt-1 text-xl font-bold">
                    {selectedReport.title}
                  </h3>
                  <p className="text-xs opacity-75">
                    From {selectedReport.sender_name} ({selectedReport.sender_role}) ·{' '}
                    {formatDateTime(selectedReport.created_at)}
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => setSelectedReport(null)}
                  className="rounded-lg border border-[#C4C6CF] p-1.5"
                  aria-label="Close report drawer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              {/* Structured Payload Cards */}
              {selectedReport.payload && Object.keys(selectedReport.payload).length > 0 && (
                <div className="grid grid-cols-2 gap-2.5">
                  {Object.entries(selectedReport.payload).map(([k, v]) => (
                    <div
                      key={k}
                      className={`rounded-xl border p-3 ${
                        isDark
                          ? 'border-slate-700 bg-slate-900 text-slate-100'
                          : 'border-[#C4C6CF]/70 bg-[#F5F3F6]'
                      }`}
                    >
                      <p className="text-[10px] font-bold uppercase opacity-65">
                        {k.replace(/_/g, ' ')}
                      </p>
                      <p className="vco-mono vco-num mt-0.5 text-sm font-bold">{String(v)}</p>
                    </div>
                  ))}
                </div>
              )}

              <div
                className={`rounded-xl border p-4 text-xs leading-relaxed ${
                  isDark
                    ? 'border-slate-700 bg-slate-900 text-slate-100'
                    : 'border-[#C4C6CF]/70 bg-[#F5F3F6]'
                }`}
              >
                {selectedReport.message}
              </div>

              <div className="space-y-2">
                <label htmlFor="admin-report-reply" className="flex items-center gap-1.5 text-xs font-bold">
                  <MessageSquare className="h-3.5 w-3.5 text-[#118AB2]" />
                  <span>Admin Response (Visible to Branch Staff)</span>
                </label>
                <textarea
                  id="admin-report-reply"
                  rows={4}
                  placeholder="Write acknowledgement, restock ETA, or clinical instructions..."
                  value={replyText}
                  onChange={(e) => setReplyText(e.target.value)}
                  className={inputClass}
                />
              </div>
            </div>

            <div className="mt-4 flex flex-wrap justify-end gap-2 border-t border-[#C4C6CF]/60 pt-4">
              <button
                type="button"
                disabled={savingReply}
                onClick={() => handleUpdateStatus('reviewed')}
                className="rounded-lg border border-[#118AB2] px-4 py-2 text-xs font-bold text-[#118AB2] hover:bg-[#118AB2] hover:text-white disabled:opacity-50"
              >
                Mark Reviewed
              </button>
              <button
                type="button"
                disabled={savingReply}
                onClick={() => handleUpdateStatus('resolved')}
                className="rounded-lg bg-[#1B6B50] px-4 py-2 text-xs font-bold text-white hover:opacity-90 disabled:opacity-50"
              >
                {savingReply ? 'Saving...' : 'Mark Resolved & Send Reply'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

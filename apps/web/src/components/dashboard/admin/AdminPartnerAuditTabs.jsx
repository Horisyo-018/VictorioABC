import { Download, RefreshCw, Search } from 'lucide-react';

export function AdminPartnerRequestsTab({
  cardClass,
  bandClass,
  partnerReqFilter,
  setPartnerReqFilter,
  fetchPartnerRequests,
  partnerReqLoading,
  partnerRequests,
  openApproveModal,
  setRejectingApp,
  setRejectNotes,
  formatDateTime,
}) {
  return (
    <div className="space-y-5">
      <div className={`${cardClass} flex flex-wrap items-center justify-between gap-3 p-4`}>
        <div className="flex flex-wrap gap-1.5">
          {[
            { id: 'pending', label: 'Pending' },
            { id: 'approved', label: 'Approved' },
            { id: 'rejected', label: 'Rejected' },
            { id: 'all', label: 'All' },
          ].map(({ id, label }) => (
            <button
              key={id}
              type="button"
              onClick={() => setPartnerReqFilter(id)}
              className={`rounded-lg px-3.5 py-1.5 text-xs font-bold vco-transition ${
                partnerReqFilter === id ? 'bg-[#00142F] text-white' : 'bg-[#F5F3F6]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>
        <button
          type="button"
          onClick={fetchPartnerRequests}
          className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold hover:bg-[#F5F3F6]"
        >
          <RefreshCw className={`h-3.5 w-3.5 ${partnerReqLoading ? 'animate-spin' : ''}`} />
          <span>Refresh</span>
        </button>
      </div>

      <div className={`${cardClass} overflow-hidden`}>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[880px] text-left text-sm">
            <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
              <tr>
                <th className="px-5 py-3">Applicant &amp; Gmail</th>
                <th className="px-4 py-3">Type</th>
                <th className="px-4 py-3">Branch / Area</th>
                <th className="px-4 py-3">PRC License</th>
                <th className="px-4 py-3">Message</th>
                <th className="px-4 py-3">Submitted</th>
                <th className="px-5 py-3 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#C4C6CF]/50">
              {partnerRequests.length === 0 ? (
                <tr>
                  <td colSpan={7} className="px-5 py-8 text-center text-xs opacity-70">
                    {partnerReqLoading
                      ? 'Loading partner requests...'
                      : `No ${partnerReqFilter} partner applications found.`}
                  </td>
                </tr>
              ) : (
                partnerRequests.map((app) => (
                  <tr key={app.id}>
                    <td className="px-5 py-3.5">
                      <p className="font-bold">{app.full_name}</p>
                      <p className="vco-mono text-xs opacity-75">{app.gmail}</p>
                      <p className="vco-mono text-[11px] opacity-65">{app.phone}</p>
                    </td>
                    <td className="px-4 py-3.5">
                      <span className="rounded-full bg-[#00142F]/10 px-2.5 py-0.5 text-[11px] font-bold uppercase text-[#00142F]">
                        {app.partner_type}
                      </span>
                    </td>
                    <td className="px-4 py-3.5 text-xs">
                      {app.preferred_branch_name || app.proposed_location || 'Any Branch'}
                    </td>
                    <td className="vco-mono px-4 py-3.5 text-xs">
                      {app.prc_license_number || '—'}
                    </td>
                    <td className="max-w-[220px] truncate px-4 py-3.5 text-xs opacity-80" title={app.message || ''}>
                      {app.message || '—'}
                    </td>
                    <td className="vco-mono px-4 py-3.5 text-xs">
                      {formatDateTime(app.created_at)}
                    </td>
                    <td className="px-5 py-3.5 text-right">
                      {app.status === 'pending' ? (
                        <div className="inline-flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => openApproveModal(app)}
                            className="rounded-lg bg-[#1B6B50] px-3 py-1.5 text-xs font-bold text-white hover:opacity-90"
                          >
                            Approve &amp; Create Account
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              setRejectingApp(app);
                              setRejectNotes('');
                            }}
                            className="rounded-lg border border-[#BA1A1A]/40 px-2.5 py-1.5 text-xs font-bold text-[#BA1A1A] hover:bg-[#BA1A1A]/10"
                          >
                            Reject
                          </button>
                        </div>
                      ) : (
                        <span
                          className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                            app.status === 'approved'
                              ? 'bg-[#A3EFCD] text-[#006D30]'
                              : 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                          }`}
                        >
                          {app.status}
                        </span>
                      )}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export function AdminAuditTab({
  cardClass,
  bandClass,
  auditSearch,
  setAuditSearch,
  auditBranchFilter,
  setAuditBranchFilter,
  auditActionFilter,
  setAuditActionFilter,
  activeBranchList,
  fetchAuditLogs,
  auditLoading,
  handleExportAuditCsv,
  auditLogs,
  formatDateTime,
}) {
  return (
    <div className={`${cardClass} overflow-hidden`}>
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/70 px-5 py-4">
        <div>
          <h2 className="vco-display text-lg font-bold">Immutable Audit Log</h2>
          <p className="text-xs opacity-70">
            Append-only financial, stock transfer, staff, and CMS audit trail
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <div className="relative">
            <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 opacity-60" />
            <input
              type="text"
              placeholder="Search keyword..."
              value={auditSearch}
              onChange={(e) => setAuditSearch(e.target.value)}
              className="rounded-lg border border-[#C4C6CF] bg-white py-1.5 pl-8 pr-3 text-xs text-[#00142F]"
            />
          </div>
          <select
            value={auditBranchFilter}
            onChange={(e) => setAuditBranchFilter(e.target.value)}
            className="rounded-lg border border-[#C4C6CF] bg-white px-2.5 py-1.5 text-xs font-bold text-[#00142F]"
          >
            <option value="all">All Branches</option>
            {activeBranchList.map((b) => (
              <option key={b.id} value={b.id}>
                {b.short_name || b.shortName}
              </option>
            ))}
          </select>
          <select
            value={auditActionFilter}
            onChange={(e) => setAuditActionFilter(e.target.value)}
            className="rounded-lg border border-[#C4C6CF] bg-white px-2.5 py-1.5 text-xs font-bold text-[#00142F]"
          >
            <option value="ALL">All Actions</option>
            <option value="STOCK">Stock Transfers</option>
            <option value="STAFF">Staff Changes</option>
            <option value="BRANCH">Branch Changes</option>
            <option value="SITE">CMS / Settings</option>
          </select>
          <button
            type="button"
            onClick={fetchAuditLogs}
            className="inline-flex items-center gap-1 rounded-lg border border-[#C4C6CF] px-2.5 py-1.5 text-xs font-bold"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${auditLoading ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
          <button
            type="button"
            onClick={handleExportAuditCsv}
            className="inline-flex items-center gap-1 rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
          >
            <Download className="h-3.5 w-3.5" />
            <span>Export CSV report</span>
          </button>
        </div>
      </div>

      <div className="overflow-x-auto">
        <table className="w-full min-w-[780px] text-left text-sm">
          <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
            <tr>
              <th className="px-5 py-3">Timestamp</th>
              <th className="px-4 py-3">Branch</th>
              <th className="px-4 py-3">Actor</th>
              <th className="px-4 py-3">Action</th>
              <th className="px-4 py-3">Entity</th>
              <th className="px-5 py-3">Reason</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[#C4C6CF]/50">
            {auditLogs.length === 0 ? (
              <tr>
                <td colSpan={6} className="px-5 py-8 text-center text-xs opacity-70">
                  {auditLoading ? 'Loading audit logs...' : 'No audit log entries found.'}
                </td>
              </tr>
            ) : (
              auditLogs.map((log) => (
                <tr key={log.id}>
                  <td className="vco-mono px-5 py-3 text-xs">{formatDateTime(log.created_at)}</td>
                  <td className="px-4 py-3 text-xs font-bold">{log.branch_id || 'Global'}</td>
                  <td className="px-4 py-3 text-xs">{log.actor_name || log.actor_email || 'System'}</td>
                  <td className="vco-mono px-4 py-3 text-xs font-medium">{log.action}</td>
                  <td className="vco-mono px-4 py-3 text-xs opacity-75">
                    {log.entity_type || '—'} {log.entity_id ? `#${String(log.entity_id).slice(0, 8)}` : ''}
                  </td>
                  <td className="px-5 py-3 text-xs opacity-85">{log.reason || log.summary || '—'}</td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}

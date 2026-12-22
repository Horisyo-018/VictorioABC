import { ArrowRightLeft, Syringe } from 'lucide-react';
import { WorkspaceSkeleton } from '../../ui/BufferLoader';

export function AdminInventoryTab({
  isDark,
  cardClass,
  bandClass,
  inputClass,
  inventoryLoading,
  inventoryData,
  activeBranchList,
  dispatchFormRef,
  dispatchForm,
  setDispatchForm,
  dispatching,
  handleDispatchTransfer,
  receivingId,
  handleMarkTransferReceived,
  formatPhpCompact,
  formatDateTime,
}) {
  if (inventoryLoading && !inventoryData) {
    return <WorkspaceSkeleton isDark={isDark} />;
  }

  return (
    <div className="space-y-6">
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <div className={`${cardClass} p-5`}>
          <p className="text-xs font-bold uppercase tracking-wider opacity-65">
            Stock Valuation
          </p>
          <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
            {formatPhpCompact(inventoryData?.kpis?.stockValuation || 0)}
          </p>
          <p className="vco-mono mt-2 text-xs opacity-70">
            Wastage {inventoryData?.kpis?.wastageRatePct || 0}%
          </p>
        </div>
        <div className={`${cardClass} p-5`}>
          <p className="text-xs font-bold uppercase tracking-wider opacity-65">
            PVRV Vials
          </p>
          <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
            {inventoryData?.kpis?.pvrvVials || 0}
          </p>
          <p className="vco-mono mt-2 text-xs text-[#1B6B50]">FEFO tracked</p>
        </div>
        <div className={`${cardClass} p-5`}>
          <p className="text-xs font-bold uppercase tracking-wider opacity-65">
            ERIG / HRIG Vials
          </p>
          <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
            {inventoryData?.kpis?.erigVials || 0}
          </p>
          <p className="vco-mono mt-2 text-xs text-[#904D00]">
            {inventoryData?.kpis?.lowStockBranches || 0} low-stock branch(es)
          </p>
        </div>
        <div
          className={`${cardClass} p-5 ${
            inventoryData?.kpis?.anyTempBreach ? 'border-[#BA1A1A]' : ''
          }`}
        >
          <p className="text-xs font-bold uppercase tracking-wider opacity-65">
            Cold-Chain Temp
          </p>
          <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
            {inventoryData?.kpis?.latestTempC !== null &&
            inventoryData?.kpis?.latestTempC !== undefined
              ? `${inventoryData.kpis.latestTempC}°C`
              : '—'}
          </p>
          <p
            className={`vco-mono mt-2 text-xs ${
              inventoryData?.kpis?.anyTempBreach ? 'text-[#BA1A1A]' : 'text-[#006D30]'
            }`}
          >
            {inventoryData?.kpis?.anyTempBreach
              ? 'Temperature breach detected'
              : 'Target 2.0°C–8.0°C'}
          </p>
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-12">
        <div className="space-y-5 lg:col-span-8">
          {(inventoryData?.rebalanceSuggestions || []).length > 0 && (
            <div className="space-y-2.5 rounded-xl border border-[#904D00]/40 bg-[#904D00]/5 p-4">
              <p className="text-xs font-bold uppercase tracking-wider text-[#904D00]">
                Automated Inter-Branch Rebalance Suggestions
              </p>
              {inventoryData.rebalanceSuggestions.map((rec) => (
                <div
                  key={rec.id}
                  className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-[#C4C6CF] bg-white p-3"
                >
                  <div className="text-xs">
                    <p className="font-bold">
                      {rec.from_branch_name} → {rec.to_branch_name} ({rec.recommended_vials}{' '}
                      vials {rec.vaccine_name})
                    </p>
                    <p className="vco-mono opacity-75">
                      Lot {rec.lot_number} · {rec.rationale}
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => {
                      setDispatchForm({
                        from_branch_id: rec.from_branch_id,
                        to_branch_id: rec.to_branch_id,
                        vaccine_name: rec.vaccine_name,
                        lot_number: rec.lot_number,
                        quantity_vials: rec.recommended_vials,
                        notes: rec.rationale,
                      });
                      dispatchFormRef.current?.scrollIntoView({ behavior: 'smooth' });
                    }}
                    className="rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
                  >
                    Load into transfer
                  </button>
                </div>
              ))}
            </div>
          )}

          <div className={`${cardClass} overflow-hidden`}>
            <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
              <h2 className="vco-display text-lg font-bold">
                Branch Vaccine Stock Matrix
              </h2>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-left text-sm">
                <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                  <tr>
                    <th className="px-5 py-3">Branch</th>
                    <th className="px-3 py-3 text-right">PVRV</th>
                    <th className="px-3 py-3 text-right">ERIG</th>
                    <th className="px-3 py-3 text-right">Tetanus</th>
                    <th className="px-3 py-3">Next Expiry</th>
                    <th className="px-3 py-3 text-right">14d Burn / Days Left</th>
                    <th className="px-5 py-3 text-right">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#C4C6CF]/50">
                  {(inventoryData?.matrix || []).map((row) => (
                    <tr key={row.branch_id}>
                      <td className="px-5 py-3 font-bold">{row.short_name}</td>
                      <td className="vco-mono vco-num px-3 py-3 text-right">{row.pvrv_vials}</td>
                      <td className="vco-mono vco-num px-3 py-3 text-right">{row.erig_vials}</td>
                      <td className="vco-mono vco-num px-3 py-3 text-right">{row.tetanus_vials}</td>
                      <td className="vco-mono px-3 py-3 text-xs">{row.next_expiry}</td>
                      <td className="vco-mono vco-num px-3 py-3 text-right text-xs">
                        {row.burn_14d_doses}d · {row.days_left !== null ? `${row.days_left}d left` : '—'}
                      </td>
                      <td className="px-5 py-3 text-right">
                        <span
                          className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                            row.is_low_stock
                              ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                              : 'bg-[#A3EFCD] text-[#006D30]'
                          }`}
                        >
                          {row.status}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>

        <div ref={dispatchFormRef} className={`${cardClass} p-5 lg:col-span-4`}>
          <div className="flex items-center gap-2 border-b border-[#C4C6CF]/70 pb-3">
            <ArrowRightLeft className="h-4 w-4 text-[#1B6B50]" />
            <h2 className="vco-display text-lg font-bold">Dispatch Stock Transfer</h2>
          </div>
          <form onSubmit={handleDispatchTransfer} className="mt-4 space-y-3.5">
            <div>
              <label className="mb-1 block text-xs font-bold">From Branch</label>
              <select
                value={dispatchForm.from_branch_id}
                onChange={(e) =>
                  setDispatchForm((p) => ({ ...p, from_branch_id: e.target.value }))
                }
                className={inputClass}
              >
                {activeBranchList.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.short_name || b.shortName}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-bold">To Branch</label>
              <select
                value={dispatchForm.to_branch_id}
                onChange={(e) =>
                  setDispatchForm((p) => ({ ...p, to_branch_id: e.target.value }))
                }
                className={inputClass}
              >
                {activeBranchList.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.short_name || b.shortName}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-bold">Biologic / Vaccine</label>
              <input
                type="text"
                required
                value={dispatchForm.vaccine_name}
                onChange={(e) =>
                  setDispatchForm((p) => ({ ...p, vaccine_name: e.target.value }))
                }
                className={inputClass}
              />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="mb-1 block text-xs font-bold">Lot #</label>
                <input
                  type="text"
                  placeholder="Optional FEFO"
                  value={dispatchForm.lot_number}
                  onChange={(e) =>
                    setDispatchForm((p) => ({ ...p, lot_number: e.target.value }))
                  }
                  className={`${inputClass} vco-mono`}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-bold">Quantity</label>
                <input
                  type="number"
                  min={1}
                  required
                  value={dispatchForm.quantity_vials}
                  onChange={(e) =>
                    setDispatchForm((p) => ({ ...p, quantity_vials: e.target.value }))
                  }
                  className={`${inputClass} vco-mono vco-num`}
                />
              </div>
            </div>
            <button
              type="submit"
              disabled={dispatching}
              className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2.5 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
            >
              <Syringe className="h-4 w-4" />
              <span>{dispatching ? 'Dispatching...' : 'Dispatch transfer'}</span>
            </button>
          </form>
        </div>
      </div>

      <div className={`${cardClass} overflow-hidden`}>
        <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
          <h2 className="vco-display text-lg font-bold">
            Recent Inter-Branch Transfers Ledger
          </h2>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[680px] text-left text-sm">
            <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
              <tr>
                <th className="px-5 py-3">Transfer ID</th>
                <th className="px-4 py-3">Route</th>
                <th className="px-4 py-3">Item &amp; Qty</th>
                <th className="px-4 py-3">Dispatched</th>
                <th className="px-5 py-3 text-right">Status / Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#C4C6CF]/50">
              {(inventoryData?.transfers || []).length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-5 py-8 text-center text-xs opacity-70">
                    No stock transfers recorded in public.stock_transfers yet.
                  </td>
                </tr>
              ) : (
                inventoryData.transfers.map((tr) => (
                  <tr key={tr.id}>
                    <td className="vco-mono px-5 py-3 text-xs">{String(tr.id).slice(0, 8)}</td>
                    <td className="px-4 py-3 font-bold">
                      {tr.from_branch_id} → {tr.to_branch_id}
                    </td>
                    <td className="vco-mono px-4 py-3 text-xs">
                      {tr.vaccine_name} ({tr.lot_number}) · {tr.quantity_vials} vials
                    </td>
                    <td className="vco-mono px-4 py-3 text-xs">
                      {formatDateTime(tr.dispatched_at)}
                    </td>
                    <td className="px-5 py-3 text-right">
                      {tr.status === 'in_transit' ? (
                        <button
                          type="button"
                          disabled={receivingId === tr.id}
                          onClick={() => handleMarkTransferReceived(tr.id)}
                          className="rounded-lg bg-[#1B6B50] px-3 py-1 text-xs font-bold text-white disabled:opacity-50"
                        >
                          {receivingId === tr.id ? 'Updating...' : 'Mark received'}
                        </button>
                      ) : (
                        <span className="rounded-full bg-[#A3EFCD] px-2.5 py-0.5 text-[11px] font-bold text-[#006D30]">
                          {tr.status}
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

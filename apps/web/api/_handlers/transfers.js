import { requireAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed. Use POST.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  try {
    const body = parseBody(req);
    const fromBranchId = String(body.from_branch_id || '').trim();
    const toBranchId = String(body.to_branch_id || '').trim();
    const vaccineName = String(body.vaccine_name || body.biologic || '').trim();
    const lotNumber = String(body.lot_number || body.batch_number || '').trim();
    const quantityVials = Math.floor(Number(body.quantity_vials ?? body.vials_count ?? 0));
    const notes = String(body.notes || body.reason || '').trim();

    if (!fromBranchId || !toBranchId) {
      return res.status(400).json({ error: 'Source and destination branches are required.' });
    }
    if (fromBranchId === toBranchId) {
      return res.status(400).json({ error: 'Source and destination branches must be different.' });
    }
    if (!vaccineName) {
      return res.status(400).json({ error: 'Vaccine / biologic name is required.' });
    }
    if (!Number.isFinite(quantityVials) || quantityVials <= 0) {
      return res.status(400).json({ error: 'Quantity must be a positive integer.' });
    }

    const { data, error } = await supabaseAdmin.rpc('transfer_vaccine_stock', {
      p_from_branch_id: fromBranchId,
      p_to_branch_id: toBranchId,
      p_vaccine_name: vaccineName,
      p_lot_number: lotNumber || null,
      p_quantity_vials: quantityVials,
      p_dispatched_by: caller.id,
      p_notes: notes || null,
    });

    if (error) {
      return sendServerError(res, '[transfers] transfer_vaccine_stock RPC error:', error, 'Stock transfer failed.');
    }

    if (data?.ok === false) {
      return res.status(400).json({ error: data.error || 'Stock transfer failed.' });
    }

    const transferRow = data?.transfer || data;

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: fromBranchId,
      action: 'STOCK_TRANSFER',
      entity_type: 'stock_transfers',
      entity_id: transferRow?.id || null,
      summary: `Dispatched ${quantityVials} vials of ${transferRow?.vaccine_name || vaccineName} (${transferRow?.lot_number || lotNumber || 'FEFO'}) from ${fromBranchId} to ${toBranchId}`,
      reason: notes,
      metadata: transferRow || {},
    });

    return res.status(201).json({ ok: true, transfer: transferRow });
  } catch (err) {
    return sendServerError(res, '[transfers] handler error:', err, 'Stock transfer failed.');
  }
}

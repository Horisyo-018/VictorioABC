import { requireAdmin, parseBody, logAdminAudit, sendServerError } from '../_adminAuth.js';

const ALLOWED_STATUSES = ['in_transit', 'received', 'cancelled'];

export default async function handler(req, res) {
  if (req.method !== 'PATCH') {
    res.setHeader('Allow', 'PATCH');
    return res.status(405).json({ error: 'Method not allowed. Use PATCH.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  try {
    const id = String(req.query?.id || '').trim();
    const body = parseBody(req);
    const status = String(body.status || 'received').trim().toLowerCase();

    if (!id) return res.status(400).json({ error: 'Transfer ID is required.' });
    if (!ALLOWED_STATUSES.includes(status)) {
      return res.status(400).json({ error: 'Status must be in_transit, received, or cancelled.' });
    }

    const updatePayload = {
      status,
      ...(status === 'received' ? { received_at: new Date().toISOString() } : {}),
    };

    const { data: updated, error: updErr } = await supabaseAdmin
      .from('stock_transfers')
      .update(updatePayload)
      .eq('id', id)
      .select()
      .maybeSingle();

    if (updErr) return sendServerError(res, '[transfers/[id]] update error:', updErr, 'Failed to update transfer.');
    if (!updated) return res.status(404).json({ error: 'Transfer not found.' });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: updated.to_branch_id,
      action: status === 'received' ? 'TRANSFER_RECEIVED' : 'TRANSFER_UPDATED',
      entity_type: 'stock_transfers',
      entity_id: updated.id,
      summary: `Transfer ${updated.id} marked as ${status} (${updated.quantity_vials} vials ${updated.vaccine_name})`,
      metadata: updated,
    });

    return res.status(200).json({ ok: true, transfer: updated });
  } catch (err) {
    return sendServerError(res, '[transfers/[id]] PATCH error:', err, 'Failed to update transfer.');
  }
}

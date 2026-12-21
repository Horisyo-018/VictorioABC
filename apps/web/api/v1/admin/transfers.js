import { requireAdmin, parseBody, logAdminAudit } from './_adminAuth.js';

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

    // 1. Validate sufficient stock in source branch vaccine_inventory
    let query = supabaseAdmin
      .from('vaccine_inventory')
      .select('id, branch_id, vaccine_name, vaccine_type, lot_number, quantity_vials, unit_cost_php, expiry_date')
      .eq('branch_id', fromBranchId)
      .gte('quantity_vials', quantityVials)
      .order('expiry_date', { ascending: true });

    if (lotNumber) {
      query = query.eq('lot_number', lotNumber);
    } else {
      query = query.ilike('vaccine_name', `%${vaccineName}%`);
    }

    const { data: sourceLots, error: srcErr } = await query;
    if (srcErr) {
      return res.status(500).json({ error: `Inventory lookup failed: ${srcErr.message}` });
    }
    if (!sourceLots || sourceLots.length === 0) {
      return res.status(400).json({
        error: `Insufficient stock in ${fromBranchId} for ${vaccineName}${lotNumber ? ` (Lot ${lotNumber})` : ''}.`,
      });
    }

    const sourceLot = sourceLots[0];
    const nextSourceQty = Number(sourceLot.quantity_vials) - quantityVials;

    // 2. Deduct from source lot
    const { error: deductErr } = await supabaseAdmin
      .from('vaccine_inventory')
      .update({ quantity_vials: nextSourceQty, updated_at: new Date().toISOString() })
      .eq('id', sourceLot.id);
    if (deductErr) {
      return res.status(500).json({ error: `Failed to deduct source stock: ${deductErr.message}` });
    }

    // 3. Add/upsert matching lot in destination branch
    const { data: destLot } = await supabaseAdmin
      .from('vaccine_inventory')
      .select('id, quantity_vials')
      .eq('branch_id', toBranchId)
      .eq('vaccine_name', sourceLot.vaccine_name)
      .eq('lot_number', sourceLot.lot_number)
      .maybeSingle();

    if (destLot?.id) {
      const { error: addErr } = await supabaseAdmin
        .from('vaccine_inventory')
        .update({
          quantity_vials: Number(destLot.quantity_vials || 0) + quantityVials,
          updated_at: new Date().toISOString(),
        })
        .eq('id', destLot.id);
      if (addErr) {
        await supabaseAdmin
          .from('vaccine_inventory')
          .update({ quantity_vials: sourceLot.quantity_vials })
          .eq('id', sourceLot.id);
        return res.status(500).json({ error: `Failed to credit destination lot: ${addErr.message}` });
      }
    } else {
      const { error: insertLotErr } = await supabaseAdmin.from('vaccine_inventory').insert({
        branch_id: toBranchId,
        vaccine_name: sourceLot.vaccine_name,
        vaccine_type: sourceLot.vaccine_type,
        lot_number: sourceLot.lot_number,
        quantity_vials: quantityVials,
        unit_cost_php: sourceLot.unit_cost_php,
        expiry_date: sourceLot.expiry_date,
      });
      if (insertLotErr) {
        await supabaseAdmin
          .from('vaccine_inventory')
          .update({ quantity_vials: sourceLot.quantity_vials })
          .eq('id', sourceLot.id);
        return res.status(500).json({ error: `Failed to create destination lot: ${insertLotErr.message}` });
      }
    }

    // 4. Insert row into stock_transfers
    const { data: transferRow, error: transferErr } = await supabaseAdmin
      .from('stock_transfers')
      .insert({
        from_branch_id: fromBranchId,
        to_branch_id: toBranchId,
        vaccine_name: sourceLot.vaccine_name,
        lot_number: sourceLot.lot_number,
        quantity_vials: quantityVials,
        status: 'in_transit',
        dispatched_by: caller.id,
        notes: notes || null,
      })
      .select()
      .single();

    if (transferErr) {
      return res.status(500).json({ error: `Failed to record transfer: ${transferErr.message}` });
    }

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: fromBranchId,
      action: 'STOCK_TRANSFER',
      entity_type: 'stock_transfers',
      entity_id: transferRow.id,
      summary: `Dispatched ${quantityVials} vials of ${sourceLot.vaccine_name} (${sourceLot.lot_number}) from ${fromBranchId} to ${toBranchId}`,
      reason: notes,
      metadata: transferRow,
    });

    return res.status(201).json({ ok: true, transfer: transferRow });
  } catch (err) {
    return res.status(500).json({ error: err?.message || 'Stock transfer failed.' });
  }
}

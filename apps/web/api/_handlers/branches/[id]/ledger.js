import { requireAdmin, sendServerError } from '../../_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin } = ctx;

  const branchId = String(req.query?.id || '').trim();
  if (!branchId) return res.status(400).json({ error: 'Branch ID is required.' });

  try {
    const [branchRes, billingRes, coldRes, invRes, vialsRes, staffRes] = await Promise.all([
      supabaseAdmin.from('branches').select('*').eq('id', branchId).maybeSingle(),
      supabaseAdmin
        .from('billing_transactions')
        .select('id, invoice_code, amount_php, payment_channel, service_category, status, created_at')
        .eq('branch_id', branchId)
        .order('created_at', { ascending: false })
        .limit(15),
      supabaseAdmin
        .from('cold_chain_logs')
        .select('id, temperature_c, notes, recorded_at')
        .eq('branch_id', branchId)
        .order('recorded_at', { ascending: false })
        .limit(8),
      supabaseAdmin
        .from('vaccine_inventory')
        .select('id, vaccine_name, vaccine_type, lot_number, quantity_vials, expiry_date')
        .eq('branch_id', branchId)
        .order('quantity_vials', { ascending: true })
        .limit(15),
      supabaseAdmin
        .from('reconstituted_vials')
        .select('id, vaccine_name, lot_number, total_doses, doses_used, opened_at, expires_at, status')
        .eq('branch_id', branchId)
        .eq('status', 'open')
        .order('opened_at', { ascending: false }),
      supabaseAdmin
        .from('profiles')
        .select('id, full_name, email, role, prc_license_number, is_active')
        .eq('branch_id', branchId)
        .in('role', ['doctor', 'nurse']),
    ]);

    if (branchRes.error) {
      return sendServerError(res, '[branches/[id]/ledger] query error:', branchRes.error, 'Failed to load branch ledger.');
    }
    if (!branchRes.data) return res.status(404).json({ error: 'Branch not found.' });

    return res.status(200).json({
      data: {
        branch: branchRes.data,
        recentTransactions: billingRes.data || [],
        coldChainLogs: coldRes.data || [],
        inventoryLots: invRes.data || [],
        openVials: vialsRes.data || [],
        assignedStaff: staffRes.data || [],
      },
    });
  } catch (err) {
    return sendServerError(res, '[branches/[id]/ledger] handler error:', err, 'Failed to load branch ledger.');
  }
}

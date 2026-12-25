import { requireAdmin, sendServerError } from './_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin } = ctx;

  try {
    const branchId = String(req.query?.branchId || '').trim();
    const action = String(req.query?.action || '').trim();
    const search = String(req.query?.search || '').trim();
    const from = String(req.query?.from || '').trim();
    const to = String(req.query?.to || '').trim();

    let query = supabaseAdmin
      .from('audit_logs')
      .select('id, branch_id, actor_id, actor_email, actor_name, action, entity_type, entity_id, summary, reason, metadata, created_at')
      .order('created_at', { ascending: false })
      .limit(200);

    if (branchId && branchId !== 'all') {
      query = query.eq('branch_id', branchId);
    }
    if (action && action !== 'ALL') {
      query = query.ilike('action', `%${action}%`);
    }
    if (from) {
      query = query.gte('created_at', from);
    }
    if (to) {
      query = query.lte('created_at', to);
    }

    const { data, error } = await query;
    if (error) return sendServerError(res, '[audit-logs] query error:', error, 'Failed to load audit logs.');

    let rows = data || [];
    if (search) {
      const q = search.toLowerCase();
      rows = rows.filter((r) =>
        [r.actor_name, r.actor_email, r.action, r.entity_type, r.entity_id, r.summary, r.reason, r.branch_id]
          .filter(Boolean)
          .some((v) => String(v).toLowerCase().includes(q))
      );
    }

    return res.status(200).json({ data: rows });
  } catch (err) {
    return sendServerError(res, '[audit-logs] handler error:', err, 'Failed to load audit logs.');
  }
}

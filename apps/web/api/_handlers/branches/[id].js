import { requireAdmin, parseBody, logAdminAudit, sendServerError } from '../_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'PATCH' && req.method !== 'DELETE') {
    res.setHeader('Allow', 'PATCH, DELETE');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  const id = String(req.query?.id || '').trim();
  if (!id) return res.status(400).json({ error: 'Branch ID is required.' });

  if (req.method === 'DELETE') {
    const { error } = await supabaseAdmin.from('branches').delete().eq('id', id);
    if (error) return sendServerError(res, '[branches/[id]] delete error:', error, 'Failed to delete branch.');

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: null,
      action: 'BRANCH_DELETED',
      entity_type: 'branches',
      entity_id: id,
      summary: `Deleted clinic branch ${id}`,
    });

    return res.status(200).json({ ok: true, deletedId: id });
  }

  try {
    const body = parseBody(req);
    const allowedFields = [
      'name',
      'short_name',
      'branch_code',
      'area',
      'address',
      'phone',
      'hours',
      'maps_query',
      'facebook_url',
      'display_order',
      'is_active',
      'branch_config',
    ];
    const patch = { updated_at: new Date().toISOString() };
    for (const k of allowedFields) {
      if (body[k] !== undefined) patch[k] = body[k];
    }

    const { data, error } = await supabaseAdmin
      .from('branches')
      .update(patch)
      .eq('id', id)
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: id,
      action: 'BRANCH_UPDATED',
      entity_type: 'branches',
      entity_id: id,
      summary: `Updated branch configuration for ${data.short_name || id}`,
      metadata: patch,
    });

    return res.status(200).json({ ok: true, branch: data });
  } catch (err) {
    return sendServerError(res, '[branches/[id]] PATCH error:', err, 'Failed to update branch.');
  }
}

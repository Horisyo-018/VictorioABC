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
  if (!id) return res.status(400).json({ error: 'Partner ID is required.' });

  if (req.method === 'DELETE') {
    const { error } = await supabaseAdmin.from('site_partners').delete().eq('id', id);
    if (error) return sendServerError(res, '[partners/[id]] delete error:', error, 'Failed to delete partner.');

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'PARTNER_DELETED',
      entity_type: 'site_partners',
      entity_id: id,
      summary: `Deleted partner ${id}`,
    });

    return res.status(200).json({ ok: true, deletedId: id });
  }

  try {
    const body = parseBody(req);
    const patch = {
      ...(body.name !== undefined ? { name: String(body.name).trim() } : {}),
      ...(body.category !== undefined ? { category: String(body.category).trim() } : {}),
      ...(body.logo_url !== undefined ? { logo_url: String(body.logo_url).trim() } : {}),
      ...(body.website_url !== undefined ? { website_url: String(body.website_url).trim() } : {}),
      ...(body.display_order !== undefined ? { display_order: Number(body.display_order) || 0 } : {}),
      ...(body.is_active !== undefined ? { is_active: Boolean(body.is_active) } : {}),
      updated_at: new Date().toISOString(),
    };

    const { data, error } = await supabaseAdmin
      .from('site_partners')
      .update(patch)
      .eq('id', id)
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'PARTNER_UPDATED',
      entity_type: 'site_partners',
      entity_id: id,
      summary: `Updated partner ${data.name}`,
    });

    return res.status(200).json({ ok: true, partner: data });
  } catch (err) {
    return sendServerError(res, '[partners/[id]] PATCH error:', err, 'Failed to update partner.');
  }
}

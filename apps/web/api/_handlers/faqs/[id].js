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
  if (!id) return res.status(400).json({ error: 'FAQ ID is required.' });

  if (req.method === 'DELETE') {
    const { error } = await supabaseAdmin.from('site_faqs').delete().eq('id', id);
    if (error) return sendServerError(res, '[faqs/[id]] delete error:', error, 'Failed to delete FAQ.');

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'FAQ_DELETED',
      entity_type: 'site_faqs',
      entity_id: id,
      summary: `Deleted FAQ ${id}`,
    });

    return res.status(200).json({ ok: true, deletedId: id });
  }

  try {
    const body = parseBody(req);
    const patch = {
      ...(body.question !== undefined ? { question: String(body.question).trim() } : {}),
      ...(body.answer !== undefined ? { answer: String(body.answer).trim() } : {}),
      ...(body.display_order !== undefined ? { display_order: Number(body.display_order) || 0 } : {}),
      ...(body.is_active !== undefined ? { is_active: Boolean(body.is_active) } : {}),
      updated_at: new Date().toISOString(),
    };

    const { data, error } = await supabaseAdmin
      .from('site_faqs')
      .update(patch)
      .eq('id', id)
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'FAQ_UPDATED',
      entity_type: 'site_faqs',
      entity_id: id,
      summary: `Updated FAQ ${id}`,
    });

    return res.status(200).json({ ok: true, faq: data });
  } catch (err) {
    return sendServerError(res, '[faqs/[id]] PATCH error:', err, 'Failed to update FAQ.');
  }
}

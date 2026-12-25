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
    const name = String(body.name || '').trim();
    const category = String(body.category || '').trim();

    if (!name || !category) {
      return res.status(400).json({ error: 'Partner name and category are required.' });
    }

    const { data, error } = await supabaseAdmin
      .from('site_partners')
      .insert({
        name,
        category,
        logo_url: String(body.logo_url || '').trim(),
        website_url: String(body.website_url || '').trim(),
        display_order: Number(body.display_order) || 0,
        is_active: body.is_active !== false,
      })
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'PARTNER_CREATED',
      entity_type: 'site_partners',
      entity_id: data.id,
      summary: `Added partner ${data.name} (${data.category})`,
    });

    return res.status(201).json({ ok: true, partner: data });
  } catch (err) {
    return sendServerError(res, '[partners] create error:', err, 'Failed to create partner.');
  }
}

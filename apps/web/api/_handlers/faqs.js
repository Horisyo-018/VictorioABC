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
    const question = String(body.question || '').trim();
    const answer = String(body.answer || '').trim();

    if (!question || !answer) {
      return res.status(400).json({ error: 'Both FAQ question and answer are required.' });
    }

    const { data, error } = await supabaseAdmin
      .from('site_faqs')
      .insert({
        question,
        answer,
        display_order: Number(body.display_order) || 0,
        is_active: body.is_active !== false,
      })
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'FAQ_CREATED',
      entity_type: 'site_faqs',
      entity_id: data.id,
      summary: `Added FAQ: ${question.slice(0, 80)}`,
    });

    return res.status(201).json({ ok: true, faq: data });
  } catch (err) {
    return sendServerError(res, '[faqs] create error:', err, 'Failed to create FAQ.');
  }
}

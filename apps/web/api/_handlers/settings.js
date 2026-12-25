import { requireAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'PATCH') {
    res.setHeader('Allow', 'GET, PATCH');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  if (req.method === 'GET') {
    const [settingsRes, partnersRes, faqsRes] = await Promise.all([
      supabaseAdmin.from('site_settings').select('*').eq('id', 'default').maybeSingle(),
      supabaseAdmin
        .from('site_partners')
        .select('*')
        .order('display_order', { ascending: true })
        .order('created_at', { ascending: true }),
      supabaseAdmin
        .from('site_faqs')
        .select('*')
        .order('display_order', { ascending: true })
        .order('created_at', { ascending: true }),
    ]);

    if (settingsRes.error) {
      return sendServerError(res, '[settings] GET error:', settingsRes.error, 'Failed to load site settings.');
    }
    return res.status(200).json({
      data: {
        settings: settingsRes.data || { id: 'default', show_partners: false, show_faq: false, branch_configs: {} },
        partners: partnersRes.data || [],
        faqs: faqsRes.data || [],
      },
    });
  }

  // ---------------- PATCH /api/v1/admin/settings ----------------
  try {
    const body = parseBody(req);

    // Server-side validation for gated Partners & FAQ visibility
    if (body.show_partners === true) {
      const { data: partners, error: pErr } = await supabaseAdmin
        .from('site_partners')
        .select('id, name, category, is_active')
        .eq('is_active', true);
      if (pErr) return sendServerError(res, '[settings] partners check error:', pErr, 'Failed to validate partners.');
      const hasValidPartner = (partners || []).some(
        (p) => String(p.name || '').trim().length > 0 && String(p.category || '').trim().length > 0
      );
      if (!hasValidPartner) {
        return res.status(400).json({
          error:
            'Add at least one partner with a name and category before enabling Partners on the public site.',
        });
      }
    }

    if (body.show_faq === true) {
      const { data: faqs, error: fErr } = await supabaseAdmin
        .from('site_faqs')
        .select('id, question, answer, is_active')
        .eq('is_active', true);
      if (fErr) return sendServerError(res, '[settings] faqs check error:', fErr, 'Failed to validate FAQs.');
      const hasValidFaq = (faqs || []).some(
        (f) => String(f.question || '').trim().length > 0 && String(f.answer || '').trim().length > 0
      );
      if (!hasValidFaq) {
        return res.status(400).json({
          error:
            'Add at least one complete FAQ question and answer before enabling FAQ on the public site.',
        });
      }
    }

    const { data: existing } = await supabaseAdmin
      .from('site_settings')
      .select('*')
      .eq('id', 'default')
      .maybeSingle();

    const mergedBranchConfigs =
      body.branch_configs && typeof body.branch_configs === 'object'
        ? { ...(existing?.branch_configs || {}), ...body.branch_configs }
        : existing?.branch_configs || {};

    const payload = {
      id: 'default',
      show_partners:
        body.show_partners !== undefined
          ? Boolean(body.show_partners)
          : Boolean(existing?.show_partners),
      show_faq:
        body.show_faq !== undefined ? Boolean(body.show_faq) : Boolean(existing?.show_faq),
      emergency_hotline:
        body.emergency_hotline !== undefined
          ? String(body.emergency_hotline).trim()
          : existing?.emergency_hotline || '0945 437 8284',
      contact_email:
        body.contact_email !== undefined
          ? String(body.contact_email).trim()
          : existing?.contact_email || 'care@victorioabc.ph',
      announcement_banner:
        body.announcement_banner !== undefined
          ? String(body.announcement_banner).trim()
          : existing?.announcement_banner || '',
      hero_subheadline:
        body.hero_subheadline !== undefined
          ? String(body.hero_subheadline).trim()
          : existing?.hero_subheadline || '',
      service_highlights: Array.isArray(body.service_highlights)
        ? body.service_highlights
        : existing?.service_highlights || [],
      branch_configs: mergedBranchConfigs,
      updated_at: new Date().toISOString(),
    };

    const { data: saved, error: saveErr } = await supabaseAdmin
      .from('site_settings')
      .upsert(payload, { onConflict: 'id' })
      .select()
      .single();

    if (saveErr) return sendServerError(res, '[settings] upsert error:', saveErr, 'Failed to save site settings.');

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      action: 'SITE_SETTINGS_UPDATED',
      entity_type: 'site_settings',
      entity_id: 'default',
      summary: `Updated site settings (Partners: ${saved.show_partners ? 'ON' : 'OFF'}, FAQ: ${saved.show_faq ? 'ON' : 'OFF'})`,
      metadata: { show_partners: saved.show_partners, show_faq: saved.show_faq },
    });

    return res.status(200).json({ ok: true, settings: saved });
  } catch (err) {
    return sendServerError(res, '[settings] PATCH error:', err, 'Failed to save site settings.');
  }
}

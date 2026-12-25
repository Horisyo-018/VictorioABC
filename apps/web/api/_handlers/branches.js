import { requireAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

function slugify(text) {
  return (
    String(text || '')
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-+|-+$/g, '') || `branch-${Date.now()}`
  );
}

export default async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'POST') {
    res.setHeader('Allow', 'GET, POST');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  if (req.method === 'GET') {
    const { data, error } = await supabaseAdmin
      .from('branches')
      .select('*')
      .order('display_order', { ascending: true })
      .order('name', { ascending: true });
    if (error) return sendServerError(res, '[branches] list error:', error, 'Failed to load branches.');
    return res.status(200).json({ data: data || [] });
  }

  try {
    const body = parseBody(req);
    const name = String(body.name || '').trim();
    const shortName = String(body.short_name || name.replace(/^Victorio ABC\s*[—-]\s*/i, '')).trim();
    const address = String(body.address || '').trim();

    if (!name || !address) {
      return res.status(400).json({ error: 'Branch name and address are required.' });
    }

    const id = String(body.id || slugify(shortName || name)).trim();
    const payload = {
      id,
      name,
      short_name: shortName || name,
      branch_code:
        String(body.branch_code || '').trim() ||
        `VABC-${id.replace(/[^a-zA-Z0-9]/g, '').slice(0, 3).toUpperCase()}`,
      area: String(body.area || shortName).trim(),
      address,
      phone: String(body.phone || '').trim(),
      hours: String(body.hours || 'Open Daily • 8:00 AM – 5:00 PM').trim(),
      maps_query: String(body.maps_query || address).trim(),
      facebook_url: String(body.facebook_url || '').trim(),
      display_order: Number(body.display_order) || 99,
      is_active: true,
    };

    const { data, error } = await supabaseAdmin
      .from('branches')
      .insert(payload)
      .select()
      .single();

    if (error) return res.status(400).json({ error: error.message });

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: data.id,
      action: 'BRANCH_CREATED',
      entity_type: 'branches',
      entity_id: data.id,
      summary: `Created clinic branch ${data.short_name || data.name}`,
      metadata: payload,
    });

    return res.status(201).json({ ok: true, branch: data });
  } catch (err) {
    return sendServerError(res, '[branches] create error:', err, 'Failed to create branch.');
  }
}

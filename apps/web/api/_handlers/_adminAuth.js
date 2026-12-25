import { createClient } from '@supabase/supabase-js';

export function getSupabaseAdmin() {
  const url = (
    process.env.SUPABASE_URL ||
    process.env.VITE_SUPABASE_URL ||
    process.env.NEXT_PUBLIC_SUPABASE_URL ||
    ''
  ).trim();
  const serviceKey = (process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();

  if (!url || !serviceKey) {
    return null;
  }

  return createClient(url, serviceKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
}

export function sendServerError(res, label, err, fallbackMsg = 'Internal server error.') {
  console.error(label, err);
  return res.status(500).json({ error: fallbackMsg });
}

export function parseBody(req) {
  if (!req?.body) return {};
  if (typeof req.body === 'string') {
    try {
      return JSON.parse(req.body || '{}');
    } catch {
      return {};
    }
  }
  return req.body;
}

export async function requireAdmin(req, res) {
  const supabaseAdmin = getSupabaseAdmin();
  if (!supabaseAdmin) {
    res.status(500).json({
      error:
        'Server Supabase credentials (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY) are not configured.',
    });
    return null;
  }

  const authHeader = req.headers?.authorization || req.headers?.Authorization || '';
  const match = String(authHeader).match(/^Bearer\s+(.+)$/i);
  if (!match) {
    res.status(401).json({ error: 'Missing Authorization Bearer token.' });
    return null;
  }

  const token = match[1].trim();
  const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(token);
  if (userErr || !userData?.user) {
    res.status(401).json({ error: 'Invalid or expired staff session.' });
    return null;
  }

  const caller = userData.user;
  const metaRole = String(caller.app_metadata?.role || '').toLowerCase();

  const { data: profileRow, error: profileErr } = await supabaseAdmin
    .from('profiles')
    .select('id, role, full_name, email, is_active')
    .eq('id', caller.id)
    .maybeSingle();

  if (profileErr) {
    sendServerError(res, '[adminAuth] verify admin profile error:', profileErr, 'Failed to verify admin profile.');
    return null;
  }

  if (profileRow && profileRow.is_active === false) {
    res.status(403).json({ error: 'Admin account is deactivated.' });
    return null;
  }

  const resolvedRole = String(profileRow?.role || metaRole || '').toLowerCase();
  if (resolvedRole !== 'admin') {
    res.status(403).json({ error: 'Forbidden: Clinic Administrator role required.' });
    return null;
  }

  return { supabaseAdmin, caller, callerProfile: profileRow };
}

export async function logAdminAudit(
  supabaseAdmin,
  { caller, callerProfile, branch_id = null, action, entity_type = null, entity_id = null, summary = '', reason = '', metadata = {} }
) {
  try {
    await supabaseAdmin.from('audit_logs').insert({
      branch_id,
      actor_id: caller?.id || null,
      actor_email: caller?.email || null,
      actor_name: callerProfile?.full_name || caller?.email || 'Admin',
      action,
      entity_type,
      entity_id: entity_id ? String(entity_id) : null,
      summary,
      reason: reason || summary,
      metadata,
    });
  } catch {
    // Non-blocking if audit_logs schema differs
  }
}

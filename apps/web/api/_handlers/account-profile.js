import { getSupabaseAdmin, parseBody, logAdminAudit } from './_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'PATCH') {
    res.setHeader('Allow', 'PATCH');
    return res.status(405).json({ error: 'Method not allowed. Use PATCH.' });
  }

  const supabaseAdmin = getSupabaseAdmin();
  if (!supabaseAdmin) {
    return res.status(500).json({
      error: 'Server Supabase credentials are not configured.',
    });
  }

  try {
    const authHeader = req.headers?.authorization || req.headers?.Authorization || '';
    const match = String(authHeader).match(/^Bearer\s+(.+)$/i);
    if (!match) {
      return res.status(401).json({ error: 'Missing Authorization Bearer token.' });
    }

    const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(match[1].trim());
    if (userErr || !userData?.user) {
      return res.status(401).json({ error: 'Invalid or expired session.' });
    }

    const user = userData.user;

    const { data: profileRow, error: profileErr } = await supabaseAdmin
      .from('profiles')
      .select('is_active')
      .eq('id', user.id)
      .maybeSingle();

    if (profileErr) {
      return res.status(500).json({ error: `Failed to verify profile status: ${profileErr.message}` });
    }
    if (profileRow?.is_active === false) {
      return res.status(403).json({ error: 'Account is deactivated.' });
    }

    const body = parseBody(req);

    // Non-admins can ONLY update safe personal fields (never role, branch_id, or is_active)
    const patch = {
      updated_at: new Date().toISOString(),
    };
    if (body.full_name !== undefined) patch.full_name = String(body.full_name).trim();
    if (body.prc_license_number !== undefined) {
      patch.prc_license_number = String(body.prc_license_number || '').trim() || null;
    }
    if (body.prc_expiry_date !== undefined) {
      patch.prc_expiry_date = body.prc_expiry_date || null;
    }
    if (body.must_change_password !== undefined) {
      patch.must_change_password = Boolean(body.must_change_password);
    }

    const { data: updated, error: updErr } = await supabaseAdmin
      .from('profiles')
      .update(patch)
      .eq('id', user.id)
      .select()
      .single();

    if (updErr) return res.status(500).json({ error: updErr.message });

    const passwordChanged = body.password_changed === true || body.must_change_password === false;
    await logAdminAudit(supabaseAdmin, {
      caller: user,
      callerProfile: updated,
      branch_id: updated.branch_id || null,
      action: passwordChanged ? 'STAFF_PASSWORD_CHANGED' : 'PROFILE_UPDATED',
      entity_type: 'profiles',
      entity_id: user.id,
      summary: passwordChanged
        ? `${updated.full_name || user.email} updated their account password`
        : `${updated.full_name || user.email} updated their profile details`,
    });

    return res.status(200).json({ ok: true, profile: updated });
  } catch (err) {
    return res.status(500).json({ error: err?.message || 'Failed to update account profile.' });
  }
}

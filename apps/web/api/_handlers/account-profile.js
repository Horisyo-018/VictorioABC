import { getSupabaseAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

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
      return sendServerError(res, '[account-profile] verify profile status error:', profileErr, 'Failed to verify profile status.');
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

    let passwordChanged = false;
    if (body.new_password !== undefined) {
      if (
        typeof body.new_password !== 'string' ||
        body.new_password.length < 8 ||
        body.new_password.length > 128
      ) {
        return res.status(400).json({
          error: 'New password must be a string between 8 and 128 characters.',
        });
      }

      const { error: pwErr } = await supabaseAdmin.auth.admin.updateUserById(user.id, {
        password: body.new_password,
      });
      if (pwErr) {
        return sendServerError(res, '[account-profile] updateUserById error:', pwErr, 'Failed to update password.');
      }

      patch.must_change_password = false;
      passwordChanged = true;
    }

    const { data: updated, error: updErr } = await supabaseAdmin
      .from('profiles')
      .update(patch)
      .eq('id', user.id)
      .select()
      .single();

    if (updErr) {
      return sendServerError(res, '[account-profile] update profile error:', updErr, 'Failed to update account profile.');
    }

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
    return sendServerError(res, '[account-profile] handler error:', err, 'Failed to update account profile.');
  }
}

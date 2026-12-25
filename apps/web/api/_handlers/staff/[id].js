import { requireAdmin, parseBody, logAdminAudit, sendServerError } from '../_adminAuth.js';

const ALLOWED_ROLES = ['admin', 'doctor', 'nurse'];

export default async function handler(req, res) {
  if (req.method !== 'PATCH') {
    res.setHeader('Allow', 'PATCH');
    return res.status(405).json({ error: 'Method not allowed. Use PATCH.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  try {
    const id = String(req.query?.id || '').trim();
    if (!id) return res.status(400).json({ error: 'Staff profile ID is required.' });

    const body = parseBody(req);
    const { data: existing, error: findErr } = await supabaseAdmin
      .from('profiles')
      .select('*')
      .eq('id', id)
      .maybeSingle();

    if (findErr) return sendServerError(res, '[staff/[id]] find error:', findErr, 'Failed to load staff profile.');
    if (!existing) return res.status(404).json({ error: 'Staff profile not found.' });

    const nextRole = body.role ? String(body.role).trim().toLowerCase() : existing.role;
    if (!ALLOWED_ROLES.includes(nextRole)) {
      return res.status(400).json({ error: 'Invalid staff role.' });
    }

    const nextBranchId =
      nextRole === 'admin'
        ? null
        : body.branch_id !== undefined
          ? body.branch_id || null
          : existing.branch_id;

    const updatePayload = {
      full_name: body.full_name !== undefined ? String(body.full_name).trim() : existing.full_name,
      role: nextRole,
      branch_id: nextBranchId,
      prc_license_number:
        body.prc_license_number !== undefined
          ? String(body.prc_license_number || '').trim() || null
          : existing.prc_license_number,
      prc_expiry_date:
        body.prc_expiry_date !== undefined ? body.prc_expiry_date || null : existing.prc_expiry_date,
      is_active:
        body.is_active !== undefined ? Boolean(body.is_active) : existing.is_active !== false,
      updated_at: new Date().toISOString(),
    };

    const { data: updated, error: updErr } = await supabaseAdmin
      .from('profiles')
      .update(updatePayload)
      .eq('id', id)
      .select()
      .single();

    if (updErr) return sendServerError(res, '[staff/[id]] update error:', updErr, 'Failed to update staff profile.');

    const nextIsActive = updated.is_active !== false;
    await supabaseAdmin.auth.admin.updateUserById(id, {
      app_metadata: {
        role: updated.role,
        branch_id: updated.branch_id ?? null,
      },
      ban_duration: nextIsActive ? 'none' : '876000h',
    });

    if (!nextIsActive) {
      try {
        await supabaseAdmin.auth.admin.signOut(id, 'global');
      } catch {
        // Non-blocking if user has no active sessions
      }
    }

    const statusChanged = existing.is_active !== updatePayload.is_active;
    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: updated.branch_id,
      action: statusChanged ? 'STAFF_STATUS_CHANGED' : 'STAFF_UPDATED',
      entity_type: 'profiles',
      entity_id: id,
      summary: statusChanged
        ? `Changed ${updated.full_name} active status to ${updated.is_active}`
        : `Updated ${updated.full_name} (${updated.role}, branch: ${updated.branch_id || 'Global'})`,
      metadata: updatePayload,
    });

    return res.status(200).json({ ok: true, staff: updated });
  } catch (err) {
    return sendServerError(res, '[staff/[id]] PATCH error:', err, 'Failed to update staff profile.');
  }
}

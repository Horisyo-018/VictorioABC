import crypto from 'node:crypto';
import { requireAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

const ALLOWED_ROLES = ['nurse', 'doctor', 'franchise'];

function getStaffLoginUrl() {
  return (process.env.PUBLIC_APP_URL || 'https://victorioabc-coral.vercel.app').replace(/\/+$/, '') + '/staff-login';
}

function generateTempPassword() {
  const part1 = crypto.randomBytes(2).toString('hex').toUpperCase();
  const part2 = crypto.randomBytes(2).toString('hex').toUpperCase();
  return `VABC-${part1}-${part2}`;
}

async function sendApprovalEmailIfConfigured({ to, fullName, role, branchName, defaultPassword }) {
  const resendApiKey = (process.env.RESEND_API_KEY || '').trim();
  const fromEmail = (process.env.RESEND_FROM_EMAIL || 'Victorio ABC <onboarding@resend.dev>').trim();
  if (!resendApiKey) return { sent: false, provider: null };

  try {
    const resp = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [to],
        subject: 'Victorio Animal Bite Center — Partner Application Approved',
        text: [
          `Hello ${fullName},`,
          '',
          `Congratulations! Your Victorio Animal Bite Center ${role.toUpperCase()} partnership application has been approved.`,
          '',
          'Your Default Staff Portal Login Credentials:',
          `Portal URL: ${getStaffLoginUrl()}`,
          `Email: ${to}`,
          `Temporary Password: ${defaultPassword}`,
          `Assigned Branch: ${branchName || 'Assigned by Administration'}`,
          '',
          'Important: Please sign in and immediately change your temporary password inside Dashboard -> Settings.',
          '',
          '— Victorio Animal Bite Center Administration',
        ].join('\n'),
      }),
    });
    return { sent: resp.ok, provider: 'resend' };
  } catch {
    return { sent: false, provider: 'resend' };
  }
}

export default async function handler(req, res) {
  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  const id = req.query?.id ? String(req.query.id).trim() : null;
  const action = req.query?.action ? String(req.query.action).trim().toLowerCase() : null;

  // ---------------- GET /api/v1/admin/partner-applications ----------------
  if (req.method === 'GET' && !id) {
    try {
      const statusFilter = String(req.query?.status || 'all').trim().toLowerCase();
      let query = supabaseAdmin
        .from('partner_applications')
        .select('*')
        .order('created_at', { ascending: false });

      if (statusFilter && statusFilter !== 'all') {
        query = query.eq('status', statusFilter);
      }

      const [appsRes, branchesRes] = await Promise.all([
        query,
        supabaseAdmin.from('branches').select('id, short_name, name'),
      ]);

      if (appsRes.error) {
        return sendServerError(res, '[partner-applications] load apps error:', appsRes.error, 'Failed to load partner requests.');
      }

      const branchMap = new Map(
        (branchesRes.data || []).map((b) => [b.id, b.short_name || b.name])
      );
      const rows = (appsRes.data || []).map((app) => ({
        ...app,
        preferred_branch_name: app.preferred_branch_id
          ? branchMap.get(app.preferred_branch_id) || app.preferred_branch_id
          : null,
      }));
      const pendingCount = rows.filter((r) => r.status === 'pending').length;

      return res.status(200).json({ data: rows, pendingCount });
    } catch (err) {
      return sendServerError(res, '[partner-applications] GET error:', err, 'Failed to load partner requests.');
    }
  }

  // ---------------- POST /api/v1/admin/partner-applications/:id/approve ----------------
  if (req.method === 'POST' && id && action === 'approve') {
    try {
      const body = parseBody(req);
      const { data: app, error: findErr } = await supabaseAdmin
        .from('partner_applications')
        .select('*')
        .eq('id', id)
        .maybeSingle();

      if (findErr) {
        return sendServerError(res, '[partner-applications] find app error:', findErr, 'Failed to look up partner application.');
      }
      if (!app) return res.status(404).json({ error: 'Partner application not found.' });
      if (app.status !== 'pending') {
        return res.status(400).json({ error: `Application is already ${app.status}.` });
      }

      const assignedRole = String(body.role || app.partner_type || 'nurse').trim().toLowerCase();
      if (!ALLOWED_ROLES.includes(assignedRole)) {
        return res.status(400).json({ error: 'Role must be nurse, doctor, or franchise.' });
      }

      const assignedBranchId = body.branch_id
        ? String(body.branch_id).trim()
        : app.preferred_branch_id || null;
      if ((assignedRole === 'nurse' || assignedRole === 'doctor') && !assignedBranchId) {
        return res.status(400).json({
          error: 'Please assign a clinic branch for Nurse or Doctor accounts.',
        });
      }

      const defaultPassword = String(body.default_password || '').trim() || generateTempPassword();
      if (defaultPassword.length < 8) {
        return res.status(400).json({ error: 'Default password must be at least 8 characters.' });
      }

      // 1. Create auto-confirmed Supabase Auth user
      const { data: createdAuth, error: authErr } = await supabaseAdmin.auth.admin.createUser({
        email: app.gmail.toLowerCase(),
        password: defaultPassword,
        email_confirm: true,
        user_metadata: {
          full_name: app.full_name,
          role: assignedRole,
          branch_id: assignedBranchId,
          prc_license_number: app.prc_license_number || null,
          must_change_password: true,
        },
        app_metadata: {
          role: assignedRole,
          branch_id: assignedBranchId,
        },
      });

      if (authErr || !createdAuth?.user?.id) {
        return res.status(400).json({
          error: authErr?.message || 'Failed to create Supabase Auth user for applicant.',
        });
      }

      const newUserId = createdAuth.user.id;

      // 2. Upsert matching public.profiles row (rollback Auth user if profiles fails)
      const { error: profileErr } = await supabaseAdmin.from('profiles').upsert(
        {
          id: newUserId,
          email: app.gmail.toLowerCase(),
          full_name: app.full_name,
          role: assignedRole,
          branch_id: assignedBranchId,
          prc_license_number: app.prc_license_number || null,
          is_active: true,
          must_change_password: true,
        },
        { onConflict: 'id' }
      );

      if (profileErr) {
        await supabaseAdmin.auth.admin.deleteUser(newUserId).catch(() => {});
        return sendServerError(res, '[partner-applications] profile upsert error:', profileErr, 'Profile setup failed (Auth user rolled back).');
      }

      // 3. Mark application approved
      const { data: updatedApp, error: updErr } = await supabaseAdmin
        .from('partner_applications')
        .update({
          status: 'approved',
          review_notes: body.review_notes ? String(body.review_notes).trim() : null,
          reviewed_by: caller.id,
          reviewed_at: new Date().toISOString(),
          created_user_id: newUserId,
        })
        .eq('id', id)
        .select()
        .single();

      if (updErr) {
        return sendServerError(res, '[partner-applications] approve update error:', updErr, 'Failed to mark application approved.');
      }

      const { data: branchRow } = assignedBranchId
        ? await supabaseAdmin
            .from('branches')
            .select('short_name, name')
            .eq('id', assignedBranchId)
            .maybeSingle()
        : { data: null };
      const branchName = branchRow?.short_name || branchRow?.name || assignedBranchId || 'Global / Pending Branch';

      const emailResult = await sendApprovalEmailIfConfigured({
        to: app.gmail.toLowerCase(),
        fullName: app.full_name,
        role: assignedRole,
        branchName,
        defaultPassword,
      });

      await logAdminAudit(supabaseAdmin, {
        caller,
        callerProfile,
        branch_id: assignedBranchId,
        action: 'PARTNER_APPLICATION_APPROVED',
        entity_type: 'partner_applications',
        entity_id: id,
        summary: `Approved ${assignedRole} application for ${app.full_name} (${app.gmail})`,
        metadata: { created_user_id: newUserId, role: assignedRole, branch_id: assignedBranchId },
      });

      const staffLoginUrl = getStaffLoginUrl();
      const gmailSubject = 'Victorio Animal Bite Center — Your Partner Account Is Approved';
      const gmailBody = [
        `Hello ${app.full_name},`,
        '',
        `Your Victorio Animal Bite Center ${assignedRole.toUpperCase()} partnership application has been approved!`,
        '',
        `Login URL: ${staffLoginUrl}`,
        `Gmail Login: ${app.gmail.toLowerCase()}`,
        'Temporary Password: Your temporary password will be shared separately by Administration.',
        `Assigned Branch: ${branchName}`,
        '',
        'Please sign in and update your temporary password right away inside Dashboard -> Settings.',
        '',
        '— Victorio Animal Bite Center Administration',
      ].join('\n');

      const gmailComposeUrl = `https://mail.google.com/mail/?view=cm&fs=1&to=${encodeURIComponent(
        app.gmail.toLowerCase()
      )}&su=${encodeURIComponent(gmailSubject)}&body=${encodeURIComponent(gmailBody)}`;

      return res.status(200).json({
        ok: true,
        application: updatedApp,
        credentials: {
          email: app.gmail.toLowerCase(),
          password: defaultPassword,
          role: assignedRole,
          branchName,
          loginUrl: staffLoginUrl,
          gmailComposeUrl,
          emailSentAutomatically: emailResult.sent,
        },
      });
    } catch (err) {
      return sendServerError(res, '[partner-applications] approve error:', err, 'Approval failed.');
    }
  }

  // ---------------- POST /api/v1/admin/partner-applications/:id/reject ----------------
  if (req.method === 'POST' && id && action === 'reject') {
    try {
      const body = parseBody(req);
      const reviewNotes = body.review_notes ? String(body.review_notes).trim() : null;

      const { data: updated, error: updErr } = await supabaseAdmin
        .from('partner_applications')
        .update({
          status: 'rejected',
          review_notes: reviewNotes,
          reviewed_by: caller.id,
          reviewed_at: new Date().toISOString(),
        })
        .eq('id', id)
        .select()
        .maybeSingle();

      if (updErr) {
        return sendServerError(res, '[partner-applications] reject update error:', updErr, 'Rejection failed.');
      }
      if (!updated) return res.status(404).json({ error: 'Application not found.' });

      await logAdminAudit(supabaseAdmin, {
        caller,
        callerProfile,
        action: 'PARTNER_APPLICATION_REJECTED',
        entity_type: 'partner_applications',
        entity_id: id,
        summary: `Rejected partner application for ${updated.full_name} (${updated.gmail})`,
        reason: reviewNotes || 'Rejected by Administration',
      });

      return res.status(200).json({ ok: true, application: updated });
    } catch (err) {
      return sendServerError(res, '[partner-applications] reject error:', err, 'Rejection failed.');
    }
  }

  res.setHeader('Allow', 'GET, POST');
  return res.status(405).json({ error: 'Method not allowed.' });
}

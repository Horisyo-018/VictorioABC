import { requireAdmin, parseBody, logAdminAudit, sendServerError } from './_adminAuth.js';

const ALLOWED_STAFF_ROLES = ['admin', 'doctor', 'nurse'];

function computePrcStatus(expiryDateStr) {
  if (!expiryDateStr) return 'missing';
  const exp = new Date(expiryDateStr);
  if (Number.isNaN(exp.getTime())) return 'missing';
  const now = new Date();
  const daysLeft = Math.ceil((exp.getTime() - now.getTime()) / 86400000);
  if (daysLeft < 0) return 'expired';
  if (daysLeft <= 60) return 'expiring_soon';
  return 'active';
}

export default async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'POST') {
    res.setHeader('Allow', 'GET, POST');
    return res.status(405).json({ error: 'Method not allowed. Use GET or POST.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin, caller, callerProfile } = ctx;

  // ---------------- GET /api/v1/admin/staff ----------------
  if (req.method === 'GET') {
    try {
      const thirtyDaysAgo = new Date(Date.now() - 30 * 86400000).toISOString();
      const [profilesRes, branchesRes, casesRes, dosesRes] = await Promise.all([
        supabaseAdmin
          .from('profiles')
          .select('id, email, full_name, role, branch_id, prc_license_number, prc_expiry_date, shift_schedule, is_active, created_at')
          .in('role', ['admin', 'doctor', 'nurse'])
          .order('role', { ascending: true })
          .order('full_name', { ascending: true }),
        supabaseAdmin.from('branches').select('id, name, short_name'),
        supabaseAdmin
          .from('clinical_cases')
          .select('id, assigned_staff_id')
          .gte('created_at', thirtyDaysAgo),
        supabaseAdmin
          .from('pep_doses')
          .select('id, administered_by')
          .gte('created_at', thirtyDaysAgo),
      ]);

      if (profilesRes.error) {
        return sendServerError(res, '[staff] list profiles error:', profilesRes.error, 'Failed to load staff directory.');
      }

      const branchMap = new Map((branchesRes.data || []).map((b) => [b.id, b.short_name || b.name]));
      const cases = casesRes.data || [];
      const doses = dosesRes.data || [];

      const staff = (profilesRes.data || []).map((p) => {
        const cases30d =
          cases.filter((c) => c.assigned_staff_id === p.id).length +
          doses.filter((d) => d.administered_by === p.id).length;
        return {
          ...p,
          branch_name: p.branch_id ? branchMap.get(p.branch_id) || p.branch_id : 'All Branches (Global)',
          cases_30d: cases30d,
          prc_status: p.prc_license_number ? computePrcStatus(p.prc_expiry_date) : 'missing',
        };
      });

      const activeStaff = staff.filter((s) => s.is_active !== false);
      const adminsCount = activeStaff.filter((s) => s.role === 'admin').length;
      const doctorsCount = activeStaff.filter((s) => s.role === 'doctor').length;
      const nursesCount = activeStaff.filter((s) => s.role === 'nurse').length;
      const prcCompliant = activeStaff.filter((s) => s.prc_status === 'active' || s.prc_status === 'expiring_soon').length;
      const prcCompliancePct =
        activeStaff.length > 0 ? Math.round((prcCompliant / activeStaff.length) * 100) : 0;
      const nurseCasesTotal = activeStaff
        .filter((s) => s.role === 'nurse')
        .reduce((sum, s) => sum + s.cases_30d, 0);
      const casesPerNurse = nursesCount > 0 ? Math.round(nurseCasesTotal / nursesCount) : 0;

      return res.status(200).json({
        data: {
          kpis: {
            activeStaff: activeStaff.length,
            adminsCount,
            doctorsCount,
            nursesCount,
            prcCompliancePct,
            casesPerNurse,
          },
          staff,
        },
      });
    } catch (err) {
      return sendServerError(res, '[staff] GET error:', err, 'Failed to load staff directory.');
    }
  }

  // ---------------- POST /api/v1/admin/staff ----------------
  try {
    const body = parseBody(req);
    const fullName = String(body.full_name || '').trim();
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');
    const role = String(body.role || 'nurse').trim().toLowerCase();
    const rawBranchId = body.branch_id ? String(body.branch_id).trim() : null;
    const prcLicenseNumber = String(body.prc_license_number || '').trim() || null;
    const prcExpiryDate = String(body.prc_expiry_date || '').trim() || null;

    if (!fullName) return res.status(400).json({ error: 'Full name is required.' });
    if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return res.status(400).json({ error: 'A valid staff email address is required.' });
    }
    if (!password || password.length < 8) {
      return res.status(400).json({ error: 'Temporary password must be at least 8 characters long.' });
    }
    if (!ALLOWED_STAFF_ROLES.includes(role)) {
      return res.status(400).json({ error: 'Role must be one of: admin, doctor, nurse.' });
    }

    const resolvedBranchId = role === 'admin' ? null : rawBranchId;
    if (role !== 'admin' && !resolvedBranchId) {
      return res.status(400).json({ error: 'Assigned branch is required for Nurse and Doctor accounts.' });
    }

    const { data: createdAuth, error: authErr } = await supabaseAdmin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: {
        full_name: fullName,
        role,
        branch_id: resolvedBranchId,
        prc_license_number: prcLicenseNumber,
        prc_expiry_date: prcExpiryDate,
      },
      app_metadata: {
        role,
        branch_id: resolvedBranchId,
      },
    });

    if (authErr || !createdAuth?.user?.id) {
      return res.status(400).json({ error: authErr?.message || 'Failed to create Auth user.' });
    }

    const newUserId = createdAuth.user.id;
    const profilePayload = {
      id: newUserId,
      email,
      full_name: fullName,
      role,
      branch_id: resolvedBranchId,
      prc_license_number: prcLicenseNumber,
      prc_expiry_date: prcExpiryDate,
      is_active: true,
    };

    const { data: upsertedProfile, error: profileErr } = await supabaseAdmin
      .from('profiles')
      .upsert(profilePayload, { onConflict: 'id' })
      .select()
      .maybeSingle();

    if (profileErr) {
      await supabaseAdmin.auth.admin.deleteUser(newUserId).catch(() => {});
      return sendServerError(res, '[staff] profile upsert error:', profileErr, 'Failed to save staff profile.');
    }

    await logAdminAudit(supabaseAdmin, {
      caller,
      callerProfile,
      branch_id: resolvedBranchId,
      action: 'STAFF_CREATED',
      entity_type: 'profiles',
      entity_id: newUserId,
      summary: `Created ${role} account for ${fullName} (${email})`,
      metadata: profilePayload,
    });

    return res.status(201).json({ ok: true, staff: upsertedProfile || profilePayload });
  } catch (err) {
    return sendServerError(res, '[staff] POST error:', err, 'Unexpected error creating staff account.');
  }
}

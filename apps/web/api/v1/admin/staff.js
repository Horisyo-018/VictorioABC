import { createClient } from '@supabase/supabase-js';

const ALLOWED_STAFF_ROLES = ['admin', 'doctor', 'nurse'];

function getSupabaseAdmin() {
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

async function verifyAdminCaller(supabaseAdmin, req) {
  const authHeader = req.headers?.authorization || req.headers?.Authorization || '';
  const match = String(authHeader).match(/^Bearer\s+(.+)$/i);
  if (!match) {
    return { ok: false, status: 401, error: 'Missing Authorization Bearer token.' };
  }

  const token = match[1].trim();
  const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(token);
  if (userErr || !userData?.user) {
    return { ok: false, status: 401, error: 'Invalid or expired staff session.' };
  }

  const caller = userData.user;
  const metaRole = String(
    caller.app_metadata?.role || caller.user_metadata?.role || ''
  ).toLowerCase();

  let profileRole = '';
  const { data: profileRow } = await supabaseAdmin
    .from('profiles')
    .select('id, role, full_name, email, is_active')
    .eq('id', caller.id)
    .maybeSingle();

  if (profileRow) {
    if (profileRow.is_active === false) {
      return { ok: false, status: 403, error: 'Admin account is inactive.' };
    }
    profileRole = String(profileRow.role || '').toLowerCase();
  }

  if (profileRole !== 'admin' && metaRole !== 'admin') {
    return { ok: false, status: 403, error: 'Only Clinic Administrators can create staff accounts.' };
  }

  return { ok: true, caller, callerProfile: profileRow };
}

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed. Use POST.' });
  }

  const supabaseAdmin = getSupabaseAdmin();
  if (!supabaseAdmin) {
    return res.status(500).json({
      error:
        'Server Supabase admin credentials (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY) are not configured in Vercel Environment Variables.',
    });
  }

  try {
    const authCheck = await verifyAdminCaller(supabaseAdmin, req);
    if (!authCheck.ok) {
      return res.status(authCheck.status).json({ error: authCheck.error });
    }

    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body || {};
    const fullName = String(body.full_name || '').trim();
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');
    const role = String(body.role || 'nurse').trim().toLowerCase();
    const rawBranchId = body.branch_id ? String(body.branch_id).trim() : null;
    const prcLicenseNumber = String(body.prc_license_number || '').trim() || null;
    const prcExpiryDate = String(body.prc_expiry_date || '').trim() || null;

    if (!fullName) {
      return res.status(400).json({ error: 'Full name is required.' });
    }
    if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return res.status(400).json({ error: 'A valid staff email address is required.' });
    }
    if (!password || password.length < 8) {
      return res
        .status(400)
        .json({ error: 'Temporary password must be at least 8 characters long.' });
    }
    if (!ALLOWED_STAFF_ROLES.includes(role)) {
      return res
        .status(400)
        .json({ error: 'Role must be one of: admin, doctor, nurse.' });
    }

    const resolvedBranchId = role === 'admin' ? null : rawBranchId;
    if (role !== 'admin' && !resolvedBranchId) {
      return res
        .status(400)
        .json({ error: 'Assigned branch is required for Nurse and Doctor accounts.' });
    }

    // 1. Create Supabase Auth user with auto-confirmed email
    const { data: createdAuth, error: authErr } =
      await supabaseAdmin.auth.admin.createUser({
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
      return res.status(400).json({
        error: authErr?.message || 'Failed to create Supabase Auth user.',
      });
    }

    const newUserId = createdAuth.user.id;

    // 2. Upsert matching record into public.profiles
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
      // Roll back Auth user so no orphaned Auth account remains
      await supabaseAdmin.auth.admin.deleteUser(newUserId).catch(() => {});
      return res.status(500).json({
        error: `Failed to save staff profile: ${profileErr.message}`,
      });
    }

    // 3. Log STAFF_CREATED in public.audit_logs (non-blocking if table schema varies)
    try {
      await supabaseAdmin.from('audit_logs').insert({
        actor_id: authCheck.caller.id,
        actor_email: authCheck.caller.email,
        actor_name: authCheck.callerProfile?.full_name || authCheck.caller.email,
        action: 'STAFF_CREATED',
        summary: `Created ${role} account for ${fullName} (${email})${resolvedBranchId ? ` at branch ${resolvedBranchId}` : ' (Global Admin)'}`,
        metadata: {
          created_user_id: newUserId,
          email,
          role,
          branch_id: resolvedBranchId,
          prc_license_number: prcLicenseNumber,
        },
      });
    } catch {
      // Ignore audit log write errors if table has custom columns or is not yet created
    }

    return res.status(201).json({
      ok: true,
      staff: upsertedProfile || profilePayload,
    });
  } catch (err) {
    return res.status(500).json({
      error: err?.message || 'Unexpected server error while creating staff account.',
    });
  }
}

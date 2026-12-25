import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const STAFF_ROLES = new Set(["admin", "doctor", "nurse", "franchise"]);

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function extractBearerJwt(req: Request): string | null {
  const authHeader = req.headers.get("authorization")?.trim() ?? "";
  if (!authHeader.toLowerCase().startsWith("bearer ")) {
    return null;
  }
  const jwt = authHeader.slice(7).trim();
  return jwt.length > 0 ? jwt : null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return jsonResponse({ ok: false, error: "Method not allowed" }, 405);
  }

  const jwt = extractBearerJwt(req);
  if (!jwt) {
    return jsonResponse(
      { ok: false, error: "Missing Authorization Bearer token" },
      401,
    );
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")?.trim() ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      { ok: false, error: "Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY" },
      500,
    );
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: userError } = await supabaseAdmin.auth.getUser(
    jwt,
  );
  if (userError || !userData?.user) {
    return jsonResponse(
      { ok: false, error: "Invalid or expired JWT" },
      401,
    );
  }

  const user = userData.user;

  const { data: profileRow, error: profileError } = await supabaseAdmin
    .from("profiles")
    .select("role")
    .eq("id", user.id)
    .maybeSingle();

  if (profileError) {
    return jsonResponse(
      { ok: false, error: `Failed to verify profile role: ${profileError.message}` },
      500,
    );
  }

  const profileRole = String(profileRow?.role ?? "patient").trim().toLowerCase();
  const appMetaRole = String(user.app_metadata?.role ?? "").trim().toLowerCase();
  if (STAFF_ROLES.has(profileRole) || STAFF_ROLES.has(appMetaRole)) {
    return jsonResponse(
      {
        ok: false,
        error: "Staff accounts must be deactivated by an administrator.",
      },
      403,
    );
  }

  const { error: auditError } = await supabaseAdmin.from("audit_logs").insert({
    action: "patient_account_deleted",
    entity_type: "patient",
    entity_id: user.id,
    summary: "Patient self-deleted account under RA 10173 right to erasure",
    metadata: { source: "edge_function" },
  });

  if (auditError) {
    return jsonResponse(
      { ok: false, error: `Failed to record audit log: ${auditError.message}` },
      500,
    );
  }

  // Clean up user-owned records before deleting auth user.
  await supabaseAdmin.from("device_tokens").delete().eq("user_id", user.id);
  await supabaseAdmin.from("reminder_dispatches").delete().eq("user_id", user.id);
  await supabaseAdmin.from("patient_notifications").delete().eq("user_id", user.id);
  await supabaseAdmin.from("appointments").delete().eq("user_id", user.id);
  await supabaseAdmin.from("patient_dependents").delete().eq("guardian_user_id", user.id);

  const { error: patientsErr } = await supabaseAdmin
    .from("patients")
    .delete()
    .eq("user_id", user.id);
  if (patientsErr) {
    return jsonResponse(
      { ok: false, error: `Failed to delete patient record: ${patientsErr.message}` },
      500,
    );
  }

  const { error: profilesErr } = await supabaseAdmin
    .from("profiles")
    .delete()
    .eq("id", user.id);
  if (profilesErr) {
    return jsonResponse(
      { ok: false, error: `Failed to delete profile record: ${profilesErr.message}` },
      500,
    );
  }

  const { error: deleteUserErr } = await supabaseAdmin.auth.admin.deleteUser(
    user.id,
  );
  if (deleteUserErr) {
    return jsonResponse(
      { ok: false, error: `Failed to delete auth user: ${deleteUserErr.message}` },
      500,
    );
  }

  return jsonResponse({
    ok: true,
    deleted_at: new Date().toISOString(),
  });
});

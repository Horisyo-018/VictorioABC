import { supabase } from './supabase';

function unwrapRpc(data, error, fallbackMsg) {
  if (error) {
    throw new Error(error.message || fallbackMsg);
  }
  if (data && typeof data === 'object' && data.ok === false) {
    throw new Error(data.error || fallbackMsg);
  }
  return data;
}

export function subscribeBranchClinicalRealtime(branchId, onChange) {
  if (!branchId || typeof onChange !== 'function') {
    return () => {};
  }
  const channel = supabase
    .channel(`clinical-branch-${branchId}`)
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'clinical_cases', filter: `branch_id=eq.${branchId}` },
      () => onChange()
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'pep_doses', filter: `branch_id=eq.${branchId}` },
      () => onChange()
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'vaccine_inventory', filter: `branch_id=eq.${branchId}` },
      () => onChange()
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'reconstituted_vials', filter: `branch_id=eq.${branchId}` },
      () => onChange()
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'patients', filter: `branch_id=eq.${branchId}` },
      () => onChange()
    )
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}

// ============================================================================
// Phase 5A RPC Wrappers
// ============================================================================

export async function getBranchDashboardSummary(branchId) {
  const { data, error } = await supabase.rpc('get_branch_dashboard_summary', {
    p_branch_id: branchId,
  });
  return unwrapRpc(data, error, 'Failed to load branch dashboard summary.');
}

export async function openVaccineVial(branchId, inventoryId, totalDoses = 5, expiryHours = 6) {
  const { data, error } = await supabase.rpc('open_vaccine_vial', {
    p_branch_id: branchId,
    p_inventory_id: inventoryId,
    p_total_doses: totalDoses,
    p_expiry_hours: expiryHours,
  });
  return unwrapRpc(data, error, 'Failed to open vaccine vial.');
}

export async function administerPepDose(doseId, vialId = null, notes = '') {
  const { data, error } = await supabase.rpc('administer_pep_dose', {
    p_dose_id: doseId,
    p_vial_id: vialId,
    p_notes: notes,
  });
  return unwrapRpc(data, error, 'Failed to administer PEP dose.');
}

export async function rescheduleOrMissPepDose(doseId, status, scheduledDate = null) {
  const { data, error } = await supabase.rpc('reschedule_or_miss_pep_dose', {
    p_dose_id: doseId,
    p_status: status,
    p_scheduled_date: scheduledDate,
  });
  return unwrapRpc(data, error, 'Failed to update PEP dose status.');
}

export async function recordColdChainLog(branchId, temperatureC, notes = '') {
  const { data, error } = await supabase.rpc('record_cold_chain_log', {
    p_branch_id: branchId,
    p_temperature_c: Number(temperatureC),
    p_notes: notes,
  });
  return unwrapRpc(data, error, 'Failed to record cold-chain reading.');
}

export async function logDefaulterCall(branchId, caseId, outcome) {
  const { data, error } = await supabase.rpc('log_defaulter_call', {
    p_branch_id: branchId,
    p_case_id: caseId,
    p_outcome: outcome,
  });
  return unwrapRpc(data, error, 'Failed to log defaulter callback.');
}

export async function verifyAiTriage(submissionId, verifiedCategory, status = 'verified') {
  const { data, error } = await supabase.rpc('verify_ai_triage', {
    p_submission_id: submissionId,
    p_verified_category: verifiedCategory,
    p_status: status,
  });
  return unwrapRpc(data, error, 'Failed to verify AI triage.');
}

export async function signoffDosingOrder(
  caseId,
  exposureCategory = null,
  serviceType = null,
  status = 'active',
  details = {}
) {
  const { data, error } = await supabase.rpc('signoff_dosing_order', {
    p_case_id: caseId,
    p_exposure_category: exposureCategory,
    p_service_type: serviceType,
    p_status: status,
    p_patient_weight_kg:
      details?.patient_weight_kg != null ? Number(details.patient_weight_kg) : null,
    p_anatomical_site: details?.anatomical_site ?? null,
    p_allergies: details?.allergies ?? null,
    p_prior_pep_within_3_months:
      typeof details?.prior_pep_within_3_months === 'boolean'
        ? details.prior_pep_within_3_months
        : null,
    p_is_pregnant:
      typeof details?.is_pregnant === 'boolean' ? details.is_pregnant : null,
    p_erig_hrig_type: details?.erig_hrig_type ?? null,
    p_erig_hrig_iu:
      details?.erig_hrig_iu != null ? Number(details.erig_hrig_iu) : null,
    p_erig_hrig_ml:
      details?.erig_hrig_ml != null ? Number(details.erig_hrig_ml) : null,
    p_regimen_type: details?.regimen_type ?? null,
    p_philhealth_abtp_validated:
      typeof details?.philhealth_abtp_validated === 'boolean'
        ? details.philhealth_abtp_validated
        : null,
  });
  return unwrapRpc(data, error, 'Failed to sign off dosing order.');
}

export async function recordAefiReport(branchId, caseId, severity, notes) {
  const { data, error } = await supabase.rpc('record_aefi_report', {
    p_branch_id: branchId,
    p_case_id: caseId,
    p_severity: severity,
    p_notes: notes,
  });
  return unwrapRpc(data, error, 'Failed to record AEFI report.');
}

export async function triageCheckIn(
  branchId,
  patientId,
  exposureCategory = 'Category II',
  serviceType = 'PEP'
) {
  const { data, error } = await supabase.rpc('triage_check_in', {
    p_branch_id: branchId,
    p_patient_id: patientId,
    p_exposure_category: exposureCategory,
    p_service_type: serviceType,
  });
  return unwrapRpc(data, error, 'Failed to check in patient.');
}

export async function updateMyProfilePreferences(themePreference = null, notificationPrefs = null) {
  const { data, error } = await supabase.rpc('update_my_profile_preferences', {
    p_theme_preference: themePreference,
    p_notification_prefs: notificationPrefs,
  });
  return unwrapRpc(data, error, 'Failed to update profile preferences.');
}

// ============================================================================
// Direct Supabase Table Queries & CRUD
// ============================================================================

export async function fetchNotifications() {
  const { data, error } = await supabase
    .from('patient_notifications')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(50);
  if (error) throw new Error(error.message);
  return data || [];
}

export async function fetchBranchInventory(branchId, { availableOnly = false } = {}) {
  let q = supabase
    .from('vaccine_inventory')
    .select('*')
    .order('expiry_date', { ascending: true });
  if (branchId) q = q.eq('branch_id', branchId);
  if (availableOnly) q = q.gt('quantity_vials', 0);
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  return (data || []).map((item, idx) => ({
    ...item,
    category: /erig|hrig/i.test(item.vaccine_type || item.vaccine_name || '')
      ? 'erig'
      : /tetanus/i.test(item.vaccine_type || item.vaccine_name || '')
        ? 'tetanus'
        : 'vaccine',
    item_type: /erig|hrig/i.test(item.vaccine_type || item.vaccine_name || '')
      ? 'erig'
      : /tetanus/i.test(item.vaccine_type || item.vaccine_name || '')
        ? 'tetanus'
        : 'anti_rabies',
    isRecommendedFefo: idx === 0 && Number(item.quantity_vials) > 0,
  }));
}

export async function addInventoryBatch(branchId, payload) {
  const { data, error } = await supabase
    .from('vaccine_inventory')
    .insert({
      branch_id: branchId,
      vaccine_name: payload.vaccine_name || 'PVRV (Verorab)',
      vaccine_type: payload.vaccine_type || payload.item_type || 'anti_rabies',
      lot_number: payload.lot_number,
      quantity_vials: Number(payload.quantity_vials ?? 0),
      unit_cost_php: Number(payload.unit_cost_php ?? 0),
      expiry_date: payload.expiry_date,
    })
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function updateInventoryBatch(id, payload) {
  const { data, error } = await supabase
    .from('vaccine_inventory')
    .update({ ...payload, updated_at: new Date().toISOString() })
    .eq('id', id)
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function deleteInventoryBatch(id) {
  const { error } = await supabase.from('vaccine_inventory').delete().eq('id', id);
  if (error) throw new Error(error.message);
}

export async function fetchBranchPatients(branchId, { search = '' } = {}) {
  let q = supabase
    .from('patients')
    .select('*')
    .order('created_at', { ascending: false });
  if (branchId) q = q.eq('branch_id', branchId);
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  const list = data || [];
  if (!search.trim()) return list;
  const term = search.trim().toLowerCase();
  return list.filter(
    (p) =>
      String(p.full_name || '').toLowerCase().includes(term) ||
      String(p.patient_uid || '').toLowerCase().includes(term) ||
      String(p.phone || '').toLowerCase().includes(term)
  );
}

export async function fetchPatientDetail(id) {
  const { data, error } = await supabase
    .from('patients')
    .select('*, clinical_cases(*)')
    .eq('id', id)
    .maybeSingle();
  if (error) throw new Error(error.message);
  return data;
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const PATIENT_UID_RE = /^[A-Za-z0-9_-]{3,64}$/;

export async function findPatientByQr(qrToken) {
  const cleaned = String(qrToken || '').trim();
  const isUuid = UUID_RE.test(cleaned);
  const isUid = PATIENT_UID_RE.test(cleaned);
  if (!isUuid && !isUid) {
    return null;
  }

  const query = supabase.from('patients').select('*');
  const { data, error } = await (isUuid ? query.eq('id', cleaned) : query.eq('patient_uid', cleaned)).maybeSingle();
  if (error) throw new Error(error.message);
  return data;
}

export async function createPatientRecord(branchId, payload) {
  const { data, error } = await supabase
    .from('patients')
    .insert({
      branch_id: branchId || payload.registered_branch_id || null,
      full_name: payload.full_name,
      phone: payload.phone || null,
      email: payload.email || null,
      date_of_birth: payload.birthdate || payload.date_of_birth || null,
      age_years: payload.age ? Number(payload.age) : payload.age_years || null,
      sex: payload.gender || payload.sex || null,
      barangay: payload.barangay || null,
      municipality: payload.municipality || null,
    })
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function updatePatientRecord(id, payload) {
  const { data, error } = await supabase
    .from('patients')
    .update({
      full_name: payload.full_name,
      phone: payload.phone || null,
      date_of_birth: payload.birthdate || payload.date_of_birth || null,
      sex: payload.gender || payload.sex || null,
      barangay: payload.barangay || null,
      municipality: payload.municipality || null,
      updated_at: new Date().toISOString(),
    })
    .eq('id', id)
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function fetchBranchCases(branchId) {
  let q = supabase
    .from('clinical_cases')
    .select('*, patient:patients(id, full_name, phone, patient_uid, age_years, sex, weight_kg)')
    .order('created_at', { ascending: false });
  if (branchId) q = q.eq('branch_id', branchId);
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  return (data || []).map((c) => ({
    ...c,
    case_number: c.id.slice(0, 8).toUpperCase(),
  }));
}

export async function createClinicalCaseRecord(branchId, payload) {
  const { data, error } = await supabase
    .from('clinical_cases')
    .insert({
      branch_id: branchId,
      patient_id: payload.patient_id,
      exposure_category: payload.exposure_category || 'Category II',
      service_type: payload.service_type || 'PEP',
      status: payload.status || 'pending_triage',
    })
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function updateClinicalCaseRecord(id, payload) {
  const updateBody = {};
  if (payload.status !== undefined) updateBody.status = payload.status;
  if (payload.exposure_category !== undefined) updateBody.exposure_category = payload.exposure_category;
  if (payload.service_type !== undefined) updateBody.service_type = payload.service_type;
  if (payload.assigned_staff_id !== undefined) updateBody.assigned_staff_id = payload.assigned_staff_id;

  const { data, error } = await supabase
    .from('clinical_cases')
    .update(updateBody)
    .eq('id', id)
    .select()
    .single();
  if (error) throw new Error(error.message);
  return data;
}

export async function fetchBranchDoses(branchId, { status, doseNumber, search } = {}) {
  let q = supabase
    .from('pep_doses')
    .select('*, clinical_case:clinical_cases(id, exposure_category, service_type, status, patient:patients(id, full_name, phone, patient_uid))')
    .order('scheduled_date', { ascending: true });
  if (branchId) q = q.eq('branch_id', branchId);
  if (status && status !== 'ALL') q = q.eq('status', status.toLowerCase());
  if (doseNumber && doseNumber !== 'ALL') {
    const num = Number(String(doseNumber).replace(/\D/g, ''));
    if (!Number.isNaN(num)) q = q.eq('dose_day', num);
  }
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  const mapped = (data || []).map((d) => ({
    ...d,
    patient: d.clinical_case?.patient || null,
    dose_number: `Day ${d.dose_day}`,
    bite_case: d.clinical_case || null,
  }));
  if (!search || !search.trim()) return mapped;
  const term = search.trim().toLowerCase();
  return mapped.filter((d) =>
    String(d.patient?.full_name || '').toLowerCase().includes(term)
  );
}

export async function fetchNurseWorkspace(branchId) {
  const [summary, inventory, cases, doses, vialsRes, coldRes, callsRes] = await Promise.all([
    getBranchDashboardSummary(branchId),
    fetchBranchInventory(branchId),
    fetchBranchCases(branchId),
    fetchBranchDoses(branchId),
    supabase
      .from('reconstituted_vials')
      .select('*')
      .eq('branch_id', branchId)
      .eq('status', 'open')
      .order('expires_at', { ascending: true }),
    supabase
      .from('cold_chain_logs')
      .select('*')
      .eq('branch_id', branchId)
      .order('recorded_at', { ascending: false })
      .limit(20),
    supabase
      .from('defaulter_call_logs')
      .select('*')
      .eq('branch_id', branchId)
      .order('called_at', { ascending: false })
      .limit(20),
  ]);

  if (vialsRes.error) {
    throw new Error(vialsRes.error.message || 'Failed to load open reconstituted vials.');
  }
  if (coldRes.error) {
    throw new Error(coldRes.error.message || 'Failed to load cold-chain logs.');
  }
  if (callsRes.error) {
    throw new Error(callsRes.error.message || 'Failed to load defaulter call logs.');
  }

  const todayStr = new Date().toISOString().slice(0, 10);

  return {
    kpis: summary,
    triageQueue: cases.filter((c) => c.status === 'pending_triage' || c.status === 'pending_doctor'),
    dueDoses: doses.filter((d) => d.status !== 'administered' && d.scheduled_date <= todayStr),
    activeVials: vialsRes.data || [],
    fefoInventory: inventory,
    coldChainLogs: coldRes.data || [],
    defaulters: doses.filter((d) => d.status === 'missed' || (d.status === 'scheduled' && d.scheduled_date < todayStr)),
    callLogs: callsRes.data || [],
  };
}

export async function fetchDoctorWorkspace(branchId) {
  const [summary, cases, aiRes, aefiRes] = await Promise.all([
    getBranchDashboardSummary(branchId),
    fetchBranchCases(branchId),
    supabase
      .from('ai_triage_submissions')
      .select('*')
      .eq('branch_id', branchId)
      .order('created_at', { ascending: false })
      .limit(50),
    supabase
      .from('aefi_reports')
      .select('*')
      .eq('branch_id', branchId)
      .order('created_at', { ascending: false })
      .limit(50),
  ]);

  if (aiRes.error) {
    throw new Error(aiRes.error.message || 'Failed to load AI triage submissions.');
  }
  if (aefiRes.error) {
    throw new Error(aefiRes.error.message || 'Failed to load AEFI reports.');
  }

  return {
    kpis: summary,
    aiSubmissions: (aiRes.data || []).map((s) => ({
      ...s,
      ai_predicted_category: s.predicted_category,
    })),
    cases,
    aefiReports: aefiRes.data || [],
  };
}

// ============================================================================
// Phase 10: Staff Login/Logout Audit, Self-Service Profile & Staff-to-Admin Reports
// ============================================================================

export async function logStaffSessionEvent(eventType, metadata = {}) {
  try {
    const { data, error } = await supabase.rpc('log_staff_session_event', {
      p_event_type: eventType,
      p_metadata: {
        user_agent: typeof navigator !== 'undefined' ? navigator.userAgent : 'unknown',
        ...metadata,
      },
    });
    if (error) return null;
    return data;
  } catch {
    return null;
  }
}

export async function updateMyStaffProfile(fields = {}) {
  const { data, error } = await supabase.rpc('update_my_staff_profile', {
    p_full_name: fields.full_name ?? null,
    p_contact_number: fields.contact_number ?? null,
    p_avatar_color: fields.avatar_color ?? null,
    p_prc_license_number: fields.prc_license_number ?? null,
    p_prc_expiry_date: fields.prc_expiry_date || null,
    p_theme_preference: fields.theme_preference ?? null,
    p_table_density: fields.table_density ?? null,
    p_notification_prefs: fields.notification_prefs ?? null,
    p_must_change_password: null,
  });
  return unwrapRpc(data, error, 'Failed to update staff profile.');
}

export async function submitStaffAdminReport({
  branchId,
  submittedBy,
  reportType,
  priority = 'normal',
  title,
  message,
  payload = {},
}) {
  const { data, error } = await supabase
    .from('staff_admin_reports')
    .insert({
      branch_id: branchId,
      submitted_by: submittedBy,
      report_type: reportType,
      priority,
      title: String(title || '').trim(),
      message: String(message || '').trim(),
      payload,
      status: 'pending',
    })
    .select()
    .single();
  if (error) throw new Error(error.message || 'Failed to submit report to Admin.');
  return data;
}

export async function fetchBranchStaffReports(branchId) {
  if (!branchId) return [];
  const { data, error } = await supabase
    .from('staff_admin_reports')
    .select('*')
    .eq('branch_id', branchId)
    .order('created_at', { ascending: false })
    .limit(50);
  if (error) throw new Error(error.message || 'Failed to load branch submissions.');
  return data || [];
}

export async function fetchAllStaffAdminReports({
  branchId = 'all',
  reportType = 'all',
  priority = 'all',
  status = 'all',
} = {}) {
  let query = supabase
    .from('staff_admin_reports')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(150);

  if (branchId && branchId !== 'all') query = query.eq('branch_id', branchId);
  if (reportType && reportType !== 'all') query = query.eq('report_type', reportType);
  if (priority && priority !== 'all') query = query.eq('priority', priority);
  if (status && status !== 'all') query = query.eq('status', status);

  let pendingCountQuery = supabase
    .from('staff_admin_reports')
    .select('id', { count: 'exact', head: true })
    .eq('status', 'pending');
  if (branchId && branchId !== 'all') {
    pendingCountQuery = pendingCountQuery.eq('branch_id', branchId);
  }

  const [reportsRes, profilesRes, branchesRes, pendingCountRes] = await Promise.all([
    query,
    supabase.from('profiles').select('id, full_name, email, role'),
    supabase.from('branches').select('id, short_name, name'),
    pendingCountQuery,
  ]);
  if (reportsRes.error) {
    throw new Error(reportsRes.error.message || 'Failed to load Staff Reports inbox.');
  }
  if (pendingCountRes.error) {
    throw new Error(pendingCountRes.error.message || 'Failed to load pending staff reports count.');
  }

  const profileMap = new Map((profilesRes.data || []).map((p) => [p.id, p]));
  const branchMap = new Map((branchesRes.data || []).map((b) => [b.id, b.short_name || b.name]));

  const rows = (reportsRes.data || []).map((r) => {
    const sender = profileMap.get(r.submitted_by);
    const reviewer = r.reviewed_by ? profileMap.get(r.reviewed_by) : null;
    return {
      ...r,
      branch_name: branchMap.get(r.branch_id) || r.branch_id,
      sender_name: sender?.full_name || sender?.email || 'Branch Staff',
      sender_role: sender?.role || 'staff',
      reviewer_name: reviewer?.full_name || reviewer?.email || null,
    };
  });

  const pendingCount = pendingCountRes.count ?? 0;
  return { rows, pendingCount };
}

export async function reviewStaffAdminReport(reportId, { status, adminResponse, reviewedBy }) {
  const { data, error } = await supabase
    .from('staff_admin_reports')
    .update({
      status,
      admin_response: String(adminResponse || '').trim() || null,
      reviewed_by: reviewedBy || null,
      reviewed_at: new Date().toISOString(),
      updated_at: new Date().toISOString(),
    })
    .eq('id', reportId)
    .select()
    .single();
  if (error) throw new Error(error.message || 'Failed to update staff report.');
  return data;
}

export function subscribeStaffAdminReportsRealtime(onChange) {
  if (typeof onChange !== 'function') return () => {};
  const channel = supabase
    .channel('staff-admin-reports-live')
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'staff_admin_reports' },
      () => onChange()
    )
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}

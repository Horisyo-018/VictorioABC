-- ============================================================================
-- Victorio Animal Bite Center — Phase 6 DB Advisors & Public Rate Limiting
-- 1. public.public_rate_limits table + check_public_rate_limit() RPC
-- 2. 25 missing foreign key indexes across admin & partner tables
-- 3. Consolidated single-policy-per-command RLS (eliminates
--    multiple_permissive_policies warnings while preserving anon CMS reads)
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Public Rate Limits Table & Service-Only RPC
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.public_rate_limits (
  bucket TEXT NOT NULL,
  key_hash TEXT NOT NULL,
  window_started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  request_count INT NOT NULL DEFAULT 1,
  PRIMARY KEY (bucket, key_hash)
);

ALTER TABLE public.public_rate_limits ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.check_public_rate_limit(
  p_bucket TEXT,
  p_key_hash TEXT,
  p_limit INT,
  p_window_secs INT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_now TIMESTAMPTZ := NOW();
  v_limit INT := GREATEST(COALESCE(p_limit, 5), 1);
  v_window INT := GREATEST(COALESCE(p_window_secs, 3600), 1);
  v_count INT;
  v_started TIMESTAMPTZ;
  v_reset_at TIMESTAMPTZ;
BEGIN
  IF COALESCE(p_bucket, '') = '' OR COALESCE(p_key_hash, '') = '' THEN
    RETURN jsonb_build_object(
      'allowed', FALSE,
      'remaining', 0,
      'reset_at', v_now + make_interval(secs => v_window)
    );
  END IF;

  INSERT INTO public.public_rate_limits AS rl (
    bucket,
    key_hash,
    window_started_at,
    request_count
  )
  VALUES (
    p_bucket,
    p_key_hash,
    v_now,
    1
  )
  ON CONFLICT (bucket, key_hash) DO UPDATE
  SET
    window_started_at = CASE
      WHEN rl.window_started_at + make_interval(secs => v_window) <= v_now
        THEN v_now
      ELSE rl.window_started_at
    END,
    request_count = CASE
      WHEN rl.window_started_at + make_interval(secs => v_window) <= v_now
        THEN 1
      ELSE rl.request_count + 1
    END
  RETURNING rl.request_count, rl.window_started_at
  INTO v_count, v_started;

  v_reset_at := v_started + make_interval(secs => v_window);

  RETURN jsonb_build_object(
    'allowed', v_count <= v_limit,
    'remaining', GREATEST(v_limit - v_count, 0),
    'reset_at', v_reset_at
  );
END;
$$;

REVOKE ALL ON FUNCTION public.check_public_rate_limit(TEXT, TEXT, INT, INT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.check_public_rate_limit(TEXT, TEXT, INT, INT) TO service_role;

-- ----------------------------------------------------------------------------
-- 2. 25 Missing Foreign Key Indexes
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_profiles_branch_id
  ON public.profiles (branch_id);

CREATE INDEX IF NOT EXISTS idx_clinical_cases_branch_id
  ON public.clinical_cases (branch_id);
CREATE INDEX IF NOT EXISTS idx_clinical_cases_assigned_staff_id
  ON public.clinical_cases (assigned_staff_id);

CREATE INDEX IF NOT EXISTS idx_pep_doses_branch_id
  ON public.pep_doses (branch_id);
CREATE INDEX IF NOT EXISTS idx_pep_doses_administered_by
  ON public.pep_doses (administered_by);

CREATE INDEX IF NOT EXISTS idx_vaccine_inventory_branch_id
  ON public.vaccine_inventory (branch_id);

CREATE INDEX IF NOT EXISTS idx_reconstituted_vials_branch_id
  ON public.reconstituted_vials (branch_id);

CREATE INDEX IF NOT EXISTS idx_cold_chain_logs_branch_id
  ON public.cold_chain_logs (branch_id);
CREATE INDEX IF NOT EXISTS idx_cold_chain_logs_recorded_by
  ON public.cold_chain_logs (recorded_by);

CREATE INDEX IF NOT EXISTS idx_billing_transactions_branch_id
  ON public.billing_transactions (branch_id);
CREATE INDEX IF NOT EXISTS idx_billing_transactions_case_id
  ON public.billing_transactions (case_id);

CREATE INDEX IF NOT EXISTS idx_appointments_patient_id
  ON public.appointments (patient_id);

CREATE INDEX IF NOT EXISTS idx_ai_triage_submissions_branch_id
  ON public.ai_triage_submissions (branch_id);
CREATE INDEX IF NOT EXISTS idx_ai_triage_submissions_overridden_by
  ON public.ai_triage_submissions (overridden_by);

CREATE INDEX IF NOT EXISTS idx_aefi_reports_branch_id
  ON public.aefi_reports (branch_id);
CREATE INDEX IF NOT EXISTS idx_aefi_reports_case_id
  ON public.aefi_reports (case_id);

CREATE INDEX IF NOT EXISTS idx_defaulter_call_logs_branch_id
  ON public.defaulter_call_logs (branch_id);
CREATE INDEX IF NOT EXISTS idx_defaulter_call_logs_case_id
  ON public.defaulter_call_logs (case_id);

CREATE INDEX IF NOT EXISTS idx_stock_transfers_from_branch_id
  ON public.stock_transfers (from_branch_id);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_to_branch_id
  ON public.stock_transfers (to_branch_id);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_dispatched_by
  ON public.stock_transfers (dispatched_by);

CREATE INDEX IF NOT EXISTS idx_audit_logs_branch_id
  ON public.audit_logs (branch_id);

CREATE INDEX IF NOT EXISTS idx_partner_applications_preferred_branch_id
  ON public.partner_applications (preferred_branch_id);
CREATE INDEX IF NOT EXISTS idx_partner_applications_reviewed_by
  ON public.partner_applications (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_partner_applications_created_user_id
  ON public.partner_applications (created_user_id);

-- ----------------------------------------------------------------------------
-- 3. Consolidate Multiple Permissive RLS Policies into Single Per-Command Policies
--    Note: Public CMS SELECT policies retain public.is_vabc_admin() so
--    is_vabc_admin() EXECUTE remains granted to anon/authenticated.
-- ----------------------------------------------------------------------------

-- branches
DROP POLICY IF EXISTS "Admin full access on branches" ON public.branches;
DROP POLICY IF EXISTS "Admin can insert branches" ON public.branches;
DROP POLICY IF EXISTS "Admin insert branches" ON public.branches;
CREATE POLICY "Admin insert branches"
  ON public.branches FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can update branches" ON public.branches;
DROP POLICY IF EXISTS "Admin update branches" ON public.branches;
CREATE POLICY "Admin update branches"
  ON public.branches FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can delete branches" ON public.branches;
DROP POLICY IF EXISTS "Admin delete branches" ON public.branches;
CREATE POLICY "Admin delete branches"
  ON public.branches FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- site_faqs
DROP POLICY IF EXISTS "Admin full access on site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Admin can insert site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Admin insert site_faqs" ON public.site_faqs;
CREATE POLICY "Admin insert site_faqs"
  ON public.site_faqs FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can update site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Admin update site_faqs" ON public.site_faqs;
CREATE POLICY "Admin update site_faqs"
  ON public.site_faqs FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can delete site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Admin delete site_faqs" ON public.site_faqs;
CREATE POLICY "Admin delete site_faqs"
  ON public.site_faqs FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- site_partners
DROP POLICY IF EXISTS "Admin full access on site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Admin can insert site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Admin insert site_partners" ON public.site_partners;
CREATE POLICY "Admin insert site_partners"
  ON public.site_partners FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can update site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Admin update site_partners" ON public.site_partners;
CREATE POLICY "Admin update site_partners"
  ON public.site_partners FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can delete site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Admin delete site_partners" ON public.site_partners;
CREATE POLICY "Admin delete site_partners"
  ON public.site_partners FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- site_settings
DROP POLICY IF EXISTS "Admin full access on site_settings" ON public.site_settings;
DROP POLICY IF EXISTS "Admin can insert site_settings" ON public.site_settings;
DROP POLICY IF EXISTS "Admin insert site_settings" ON public.site_settings;
CREATE POLICY "Admin insert site_settings"
  ON public.site_settings FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can update site_settings" ON public.site_settings;
DROP POLICY IF EXISTS "Admin update site_settings" ON public.site_settings;
CREATE POLICY "Admin update site_settings"
  ON public.site_settings FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admin can delete site_settings" ON public.site_settings;
DROP POLICY IF EXISTS "Admin delete site_settings" ON public.site_settings;
CREATE POLICY "Admin delete site_settings"
  ON public.site_settings FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- patients (already has single SELECT/INSERT/UPDATE/DELETE policies)
DROP POLICY IF EXISTS "Admin full access on patients" ON public.patients;

-- profiles (consolidate INSERT, keep single SELECT & UPDATE, add DELETE)
DROP POLICY IF EXISTS "Admin full access on profiles" ON public.profiles;
DROP POLICY IF EXISTS "Patients can insert own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users or admins insert profiles" ON public.profiles;
CREATE POLICY "Users or admins insert profiles"
  ON public.profiles FOR INSERT TO authenticated
  WITH CHECK (
    public.is_vabc_admin()
    OR (
      (select auth.uid()) = id
      AND role = 'patient'
      AND is_active = TRUE
    )
  );
DROP POLICY IF EXISTS "Admins delete profiles" ON public.profiles;
CREATE POLICY "Admins delete profiles"
  ON public.profiles FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- clinical_cases (already has "Patients read own clinical cases" SELECT)
DROP POLICY IF EXISTS "Admin full access on clinical_cases" ON public.clinical_cases;
DROP POLICY IF EXISTS "Admins insert clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins insert clinical cases"
  ON public.clinical_cases FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins update clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins update clinical cases"
  ON public.clinical_cases FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins delete clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins delete clinical cases"
  ON public.clinical_cases FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- pep_doses (already has "Patients read own pep doses" SELECT)
DROP POLICY IF EXISTS "Admin full access on pep_doses" ON public.pep_doses;
DROP POLICY IF EXISTS "Admins insert pep doses" ON public.pep_doses;
CREATE POLICY "Admins insert pep doses"
  ON public.pep_doses FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins update pep doses" ON public.pep_doses;
CREATE POLICY "Admins update pep doses"
  ON public.pep_doses FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins delete pep doses" ON public.pep_doses;
CREATE POLICY "Admins delete pep doses"
  ON public.pep_doses FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- partner_applications (consolidate INSERT, add SELECT/UPDATE/DELETE for admin)
DROP POLICY IF EXISTS "Admin full access on partner_applications" ON public.partner_applications;
DROP POLICY IF EXISTS "Public can submit partner application" ON public.partner_applications;
CREATE POLICY "Public can submit partner application"
  ON public.partner_applications FOR INSERT
  WITH CHECK (status = 'pending' OR public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins select partner applications" ON public.partner_applications;
CREATE POLICY "Admins select partner applications"
  ON public.partner_applications FOR SELECT TO authenticated
  USING (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins update partner applications" ON public.partner_applications;
CREATE POLICY "Admins update partner applications"
  ON public.partner_applications FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());
DROP POLICY IF EXISTS "Admins delete partner applications" ON public.partner_applications;
CREATE POLICY "Admins delete partner applications"
  ON public.partner_applications FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

NOTIFY pgrst, 'reload schema';

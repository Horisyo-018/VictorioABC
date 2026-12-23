-- ============================================================================
-- Victorio Animal Bite Center — Phase 7 Clinical Dashboards & Branch RLS
-- 1. Branch-scoped SECURITY DEFINER helpers (current_staff_branch_id,
--    is_branch_staff, is_branch_doctor)
-- 2. Consolidated single-policy-per-command RLS for all clinical tables
-- 3. Transactional RPCs for Nurse, Doctor, Triage, Schedules, Orders, and
--    Profile Preferences
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Staff & Branch Scope Helper Functions
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.current_staff_branch_id()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p.branch_id
  FROM public.profiles p
  WHERE p.id = (select auth.uid())
    AND p.is_active = TRUE
    AND lower(COALESCE(p.role, '')) IN ('admin', 'doctor', 'nurse', 'franchise')
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.is_branch_staff(p_branch_id TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF public.is_vabc_admin() THEN
    RETURN TRUE;
  END IF;

  IF p_branch_id IS NULL THEN
    RETURN FALSE;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = (select auth.uid())
      AND p.is_active = TRUE
      AND lower(COALESCE(p.role, '')) IN ('nurse', 'doctor', 'franchise')
      AND p.branch_id = p_branch_id
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.is_branch_doctor(p_branch_id TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF public.is_vabc_admin() THEN
    RETURN TRUE;
  END IF;

  IF p_branch_id IS NULL THEN
    RETURN FALSE;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = (select auth.uid())
      AND p.is_active = TRUE
      AND lower(COALESCE(p.role, '')) = 'doctor'
      AND p.branch_id = p_branch_id
  );
END;
$$;

REVOKE ALL ON FUNCTION public.current_staff_branch_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_staff_branch_id() TO authenticated;

REVOKE ALL ON FUNCTION public.is_branch_staff(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_branch_staff(TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.is_branch_doctor(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_branch_doctor(TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. Consolidated Single-Policy-Per-Command RLS Across Clinical Tables
-- ----------------------------------------------------------------------------

-- patients
DROP POLICY IF EXISTS "Admin full access on patients" ON public.patients;
DROP POLICY IF EXISTS "Patients select own record" ON public.patients;
CREATE POLICY "Patients select own record"
  ON public.patients FOR SELECT TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Patients insert own record" ON public.patients;
CREATE POLICY "Patients insert own record"
  ON public.patients FOR INSERT TO authenticated
  WITH CHECK ((select auth.uid()) = user_id OR public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Patients update own record" ON public.patients;
CREATE POLICY "Patients update own record"
  ON public.patients FOR UPDATE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_branch_staff(branch_id))
  WITH CHECK ((select auth.uid()) = user_id OR public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Patients delete own record" ON public.patients;
CREATE POLICY "Patients delete own record"
  ON public.patients FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- clinical_cases
DROP POLICY IF EXISTS "Admin full access on clinical_cases" ON public.clinical_cases;
DROP POLICY IF EXISTS "Patients read own clinical cases" ON public.clinical_cases;
CREATE POLICY "Patients read own clinical cases"
  ON public.clinical_cases FOR SELECT TO authenticated
  USING (
    public.is_branch_staff(branch_id)
    OR EXISTS (
      SELECT 1 FROM public.patients pt
      WHERE pt.id = clinical_cases.patient_id
        AND pt.user_id = (select auth.uid())
    )
  );

DROP POLICY IF EXISTS "Admins insert clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins insert clinical cases"
  ON public.clinical_cases FOR INSERT TO authenticated
  WITH CHECK (public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Admins update clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins update clinical cases"
  ON public.clinical_cases FOR UPDATE TO authenticated
  USING (public.is_branch_staff(branch_id))
  WITH CHECK (public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Admins delete clinical cases" ON public.clinical_cases;
CREATE POLICY "Admins delete clinical cases"
  ON public.clinical_cases FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- pep_doses
DROP POLICY IF EXISTS "Admin full access on pep_doses" ON public.pep_doses;
DROP POLICY IF EXISTS "Patients read own pep doses" ON public.pep_doses;
CREATE POLICY "Patients read own pep doses"
  ON public.pep_doses FOR SELECT TO authenticated
  USING (
    public.is_branch_staff(branch_id)
    OR EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      JOIN public.patients pt ON pt.id = cc.patient_id
      WHERE cc.id = pep_doses.case_id
        AND pt.user_id = (select auth.uid())
    )
  );

DROP POLICY IF EXISTS "Admins insert pep doses" ON public.pep_doses;
CREATE POLICY "Admins insert pep doses"
  ON public.pep_doses FOR INSERT TO authenticated
  WITH CHECK (public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Admins update pep doses" ON public.pep_doses;
CREATE POLICY "Admins update pep doses"
  ON public.pep_doses FOR UPDATE TO authenticated
  USING (public.is_branch_staff(branch_id))
  WITH CHECK (public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Admins delete pep doses" ON public.pep_doses;
CREATE POLICY "Admins delete pep doses"
  ON public.pep_doses FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- appointments (allow branch staff to check-in/complete branch appointments)
DROP POLICY IF EXISTS "Patients select own appointments" ON public.appointments;
CREATE POLICY "Patients select own appointments"
  ON public.appointments FOR SELECT TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_branch_staff(branch_id));

DROP POLICY IF EXISTS "Patients update own appointments" ON public.appointments;
CREATE POLICY "Patients update own appointments"
  ON public.appointments FOR UPDATE TO authenticated
  USING (((select auth.uid()) = user_id AND status = 'Booked') OR public.is_branch_staff(branch_id))
  WITH CHECK (((select auth.uid()) = user_id AND status = 'Cancelled') OR public.is_branch_staff(branch_id));

CREATE OR REPLACE FUNCTION public.enforce_appointments_patient_cancel_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF (select auth.role()) = 'authenticated' AND NOT public.is_branch_staff(OLD.branch_id) THEN
    IF OLD.status IS DISTINCT FROM 'Booked' OR NEW.status IS DISTINCT FROM 'Cancelled' THEN
      RAISE EXCEPTION 'Patients may only cancel Booked appointments.'
        USING ERRCODE = '42501';
    END IF;

    IF NEW.user_id IS DISTINCT FROM OLD.user_id
      OR NEW.patient_id IS DISTINCT FROM OLD.patient_id
      OR NEW.branch_id IS DISTINCT FROM OLD.branch_id
      OR NEW.seat_no IS DISTINCT FROM OLD.seat_no
      OR NEW.slot_range IS DISTINCT FROM OLD.slot_range
      OR NEW.scheduled_date IS DISTINCT FROM OLD.scheduled_date
      OR NEW.scheduled_for IS DISTINCT FROM OLD.scheduled_for
      OR NEW.time_slot IS DISTINCT FROM OLD.time_slot
      OR NEW.visit_type IS DISTINCT FROM OLD.visit_type
    THEN
      RAISE EXCEPTION 'Patients cannot modify booking details when cancelling an appointment.'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- Branch-scoped operational tables
DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'vaccine_inventory',
    'reconstituted_vials',
    'cold_chain_logs',
    'ai_triage_submissions',
    'aefi_reports',
    'defaulter_call_logs',
    'billing_transactions'
  ]
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS "Admin full access on %I" ON public.%I', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "Branch staff select %I" ON public.%I', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "Branch staff select %I" ON public.%I FOR SELECT TO authenticated USING (public.is_branch_staff(branch_id))',
      tbl, tbl
    );
    EXECUTE format('DROP POLICY IF EXISTS "Branch staff insert %I" ON public.%I', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "Branch staff insert %I" ON public.%I FOR INSERT TO authenticated WITH CHECK (public.is_branch_staff(branch_id))',
      tbl, tbl
    );
    EXECUTE format('DROP POLICY IF EXISTS "Branch staff update %I" ON public.%I', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "Branch staff update %I" ON public.%I FOR UPDATE TO authenticated USING (public.is_branch_staff(branch_id)) WITH CHECK (public.is_branch_staff(branch_id))',
      tbl, tbl
    );
    EXECUTE format('DROP POLICY IF EXISTS "Admins delete %I" ON public.%I', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "Admins delete %I" ON public.%I FOR DELETE TO authenticated USING (public.is_vabc_admin())',
      tbl, tbl
    );
  END LOOP;
END $$;

-- stock_transfers (visible to source or destination branch staff)
DROP POLICY IF EXISTS "Admin full access on stock_transfers" ON public.stock_transfers;
DROP POLICY IF EXISTS "Branch staff select stock_transfers" ON public.stock_transfers;
CREATE POLICY "Branch staff select stock_transfers"
  ON public.stock_transfers FOR SELECT TO authenticated
  USING (public.is_branch_staff(from_branch_id) OR public.is_branch_staff(to_branch_id));

DROP POLICY IF EXISTS "Branch staff insert stock_transfers" ON public.stock_transfers;
CREATE POLICY "Branch staff insert stock_transfers"
  ON public.stock_transfers FOR INSERT TO authenticated
  WITH CHECK (public.is_branch_staff(from_branch_id));

DROP POLICY IF EXISTS "Branch staff update stock_transfers" ON public.stock_transfers;
CREATE POLICY "Branch staff update stock_transfers"
  ON public.stock_transfers FOR UPDATE TO authenticated
  USING (public.is_branch_staff(from_branch_id) OR public.is_branch_staff(to_branch_id))
  WITH CHECK (public.is_branch_staff(from_branch_id) OR public.is_branch_staff(to_branch_id));

DROP POLICY IF EXISTS "Admins delete stock_transfers" ON public.stock_transfers;
CREATE POLICY "Admins delete stock_transfers"
  ON public.stock_transfers FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- audit_logs
DROP POLICY IF EXISTS "Admin full access on audit_logs" ON public.audit_logs;
DROP POLICY IF EXISTS "Staff select audit_logs" ON public.audit_logs;
CREATE POLICY "Staff select audit_logs"
  ON public.audit_logs FOR SELECT TO authenticated
  USING (public.is_vabc_admin() OR (branch_id IS NOT NULL AND public.is_branch_staff(branch_id)));

DROP POLICY IF EXISTS "Staff insert audit_logs" ON public.audit_logs;
CREATE POLICY "Staff insert audit_logs"
  ON public.audit_logs FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin() OR (branch_id IS NOT NULL AND public.is_branch_staff(branch_id)));

DROP POLICY IF EXISTS "Admins update audit_logs" ON public.audit_logs;
CREATE POLICY "Admins update audit_logs"
  ON public.audit_logs FOR UPDATE TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admins delete audit_logs" ON public.audit_logs;
CREATE POLICY "Admins delete audit_logs"
  ON public.audit_logs FOR DELETE TO authenticated
  USING (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 3. Transactional Clinical & Preference RPCs
-- ----------------------------------------------------------------------------

-- 3A. Branch Dashboard Summary
CREATE OR REPLACE FUNCTION public.get_branch_dashboard_summary(p_branch_id TEXT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Manila')::date;
  v_total_patients INT := 0;
  v_total_cases INT := 0;
  v_active_cases INT := 0;
  v_nurse_queue INT := 0;
  v_doctor_queue INT := 0;
  v_completed_cases INT := 0;
  v_today_due_doses INT := 0;
  v_today_completed_doses INT := 0;
  v_missed_doses INT := 0;
  v_low_stock_count INT := 0;
  v_active_staff_count INT := 0;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*)::INT INTO v_total_patients
  FROM public.patients WHERE branch_id = p_branch_id;

  SELECT
    COUNT(*)::INT,
    COUNT(*) FILTER (WHERE status = 'active')::INT,
    COUNT(*) FILTER (WHERE status IN ('pending_nurse', 'triage'))::INT,
    COUNT(*) FILTER (WHERE status = 'pending_doctor')::INT,
    COUNT(*) FILTER (WHERE status = 'completed')::INT
  INTO v_total_cases, v_active_cases, v_nurse_queue, v_doctor_queue, v_completed_cases
  FROM public.clinical_cases
  WHERE branch_id = p_branch_id;

  SELECT
    COUNT(*) FILTER (WHERE scheduled_date = v_today AND administered_at IS NULL AND status IN ('scheduled', 'pending', 'due'))::INT,
    COUNT(*) FILTER (WHERE (administered_at AT TIME ZONE 'Asia/Manila')::date = v_today)::INT,
    COUNT(*) FILTER (WHERE (status = 'missed' OR (scheduled_date < v_today AND administered_at IS NULL AND status IN ('scheduled', 'pending', 'due', 'overdue'))))::INT
  INTO v_today_due_doses, v_today_completed_doses, v_missed_doses
  FROM public.pep_doses
  WHERE branch_id = p_branch_id;

  SELECT COUNT(*)::INT INTO v_low_stock_count
  FROM public.vaccine_inventory
  WHERE branch_id = p_branch_id AND quantity_vials <= 10;

  SELECT COUNT(*)::INT INTO v_active_staff_count
  FROM public.profiles
  WHERE branch_id = p_branch_id
    AND is_active = TRUE
    AND lower(COALESCE(role, '')) IN ('nurse', 'doctor', 'franchise');

  RETURN jsonb_build_object(
    'totalPatients', v_total_patients,
    'totalCases', v_total_cases,
    'activeCases', v_active_cases,
    'nurseQueue', v_nurse_queue,
    'doctorQueue', v_doctor_queue,
    'completedCases', v_completed_cases,
    'todayDueDoses', v_today_due_doses,
    'todayCompletedDoses', v_today_completed_doses,
    'missedDoses', v_missed_doses,
    'lowStockCount', v_low_stock_count,
    'activeStaffCount', v_active_staff_count
  );
END;
$$;

-- 3B. Open Multi-Dose Vaccine Vial (Atomic Inventory Decrement)
CREATE OR REPLACE FUNCTION public.open_vaccine_vial(
  p_branch_id TEXT,
  p_inventory_id UUID,
  p_total_doses INT DEFAULT 5,
  p_expiry_hours INT DEFAULT 6
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_inv RECORD;
  v_vial RECORD;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.vaccine_inventory
  SET
    quantity_vials = quantity_vials - 1,
    updated_at = NOW()
  WHERE id = p_inventory_id
    AND branch_id = p_branch_id
    AND quantity_vials > 0
  RETURNING * INTO v_inv;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Insufficient vial stock in selected batch.');
  END IF;

  INSERT INTO public.reconstituted_vials (
    branch_id,
    vaccine_name,
    lot_number,
    total_doses,
    doses_used,
    doses_wasted,
    opened_at,
    expires_at,
    status
  ) VALUES (
    p_branch_id,
    v_inv.vaccine_name,
    v_inv.lot_number,
    GREATEST(COALESCE(p_total_doses, 5), 1),
    0,
    0,
    NOW(),
    NOW() + make_interval(hours => GREATEST(COALESCE(p_expiry_hours, 6), 1)),
    'open'
  )
  RETURNING * INTO v_vial;

  RETURN jsonb_build_object('ok', TRUE, 'vial', to_jsonb(v_vial));
END;
$$;

-- 3C. Administer PEP Dose
CREATE OR REPLACE FUNCTION public.administer_pep_dose(
  p_dose_id UUID,
  p_vial_id UUID DEFAULT NULL,
  p_notes TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_dose RECORD;
  v_updated RECORD;
BEGIN
  SELECT * INTO v_dose FROM public.pep_doses WHERE id = p_dose_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'PEP dose not found.');
  END IF;

  IF NOT public.is_branch_staff(v_dose.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.pep_doses
  SET
    status = 'administered',
    administered_at = NOW(),
    administered_by = (select auth.uid())
  WHERE id = p_dose_id
  RETURNING * INTO v_updated;

  IF p_vial_id IS NOT NULL THEN
    UPDATE public.reconstituted_vials
    SET
      doses_used = doses_used + 1,
      status = CASE
        WHEN doses_used + 1 >= total_doses THEN 'depleted'
        ELSE status
      END
    WHERE id = p_vial_id
      AND branch_id = v_dose.branch_id
      AND status = 'open';
  END IF;

  RETURN jsonb_build_object('ok', TRUE, 'dose', to_jsonb(v_updated));
END;
$$;

-- 3D. Reschedule or Mark PEP Dose Missed
CREATE OR REPLACE FUNCTION public.reschedule_or_miss_pep_dose(
  p_dose_id UUID,
  p_status TEXT,
  p_scheduled_date DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_dose RECORD;
  v_updated RECORD;
BEGIN
  SELECT * INTO v_dose FROM public.pep_doses WHERE id = p_dose_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'PEP dose not found.');
  END IF;

  IF NOT public.is_branch_staff(v_dose.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  IF p_status NOT IN ('missed', 'rescheduled', 'scheduled', 'overdue', 'pending', 'due') THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid PEP dose status.');
  END IF;

  UPDATE public.pep_doses
  SET
    status = p_status,
    scheduled_date = COALESCE(p_scheduled_date, scheduled_date)
  WHERE id = p_dose_id
  RETURNING * INTO v_updated;

  RETURN jsonb_build_object('ok', TRUE, 'dose', to_jsonb(v_updated));
END;
$$;

-- 3E. Record Cold Chain Temperature Log
CREATE OR REPLACE FUNCTION public.record_cold_chain_log(
  p_branch_id TEXT,
  p_temperature_c NUMERIC,
  p_notes TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_log RECORD;
  v_breach BOOLEAN;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.cold_chain_logs (
    branch_id,
    temperature_c,
    recorded_by,
    notes,
    recorded_at
  ) VALUES (
    p_branch_id,
    p_temperature_c,
    (select auth.uid()),
    COALESCE(p_notes, ''),
    NOW()
  )
  RETURNING * INTO v_log;

  v_breach := (p_temperature_c < 2.0 OR p_temperature_c > 8.0);

  RETURN jsonb_build_object('ok', TRUE, 'log', to_jsonb(v_log), 'is_breach', v_breach);
END;
$$;

-- 3F. Log Defaulter Follow-up Call
CREATE OR REPLACE FUNCTION public.log_defaulter_call(
  p_branch_id TEXT,
  p_case_id UUID,
  p_outcome TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_log RECORD;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.defaulter_call_logs (
    branch_id,
    case_id,
    outcome,
    called_at
  ) VALUES (
    p_branch_id,
    p_case_id,
    COALESCE(NULLIF(trim(p_outcome), ''), 'Attempted'),
    NOW()
  )
  RETURNING * INTO v_log;

  RETURN jsonb_build_object('ok', TRUE, 'log', to_jsonb(v_log));
END;
$$;

-- 3G. Verify AI Triage (Doctor Only)
CREATE OR REPLACE FUNCTION public.verify_ai_triage(
  p_submission_id UUID,
  p_verified_category TEXT,
  p_status TEXT DEFAULT 'verified'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_sub RECORD;
  v_updated RECORD;
BEGIN
  SELECT * INTO v_sub FROM public.ai_triage_submissions WHERE id = p_submission_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'AI triage submission not found.');
  END IF;

  IF NOT public.is_branch_doctor(v_sub.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch physician access required.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.ai_triage_submissions
  SET
    verified_category = COALESCE(NULLIF(trim(p_verified_category), ''), verified_category),
    overridden_by = (select auth.uid()),
    status = COALESCE(NULLIF(trim(p_status), ''), 'verified')
  WHERE id = p_submission_id
  RETURNING * INTO v_updated;

  RETURN jsonb_build_object('ok', TRUE, 'submission', to_jsonb(v_updated));
END;
$$;

-- 3H. Sign-Off Dosing Order (Doctor Only + Generate Day 0/3/7/28 Doses)
CREATE OR REPLACE FUNCTION public.signoff_dosing_order(
  p_case_id UUID,
  p_exposure_category TEXT DEFAULT NULL,
  p_service_type TEXT DEFAULT NULL,
  p_status TEXT DEFAULT 'active'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_case RECORD;
  v_updated RECORD;
  v_existing_doses INT := 0;
  v_doses_created INT := 0;
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Manila')::date;
  v_day INT;
BEGIN
  SELECT * INTO v_case FROM public.clinical_cases WHERE id = p_case_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Clinical case not found.');
  END IF;

  IF NOT public.is_branch_doctor(v_case.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch physician access required.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.clinical_cases
  SET
    exposure_category = COALESCE(NULLIF(trim(p_exposure_category), ''), exposure_category),
    service_type = COALESCE(NULLIF(trim(p_service_type), ''), service_type),
    status = COALESCE(NULLIF(trim(p_status), ''), 'active'),
    assigned_staff_id = COALESCE(assigned_staff_id, (select auth.uid()))
  WHERE id = p_case_id
  RETURNING * INTO v_updated;

  SELECT COUNT(*)::INT INTO v_existing_doses
  FROM public.pep_doses WHERE case_id = p_case_id;

  IF v_existing_doses = 0 THEN
    FOREACH v_day IN ARRAY ARRAY[0, 3, 7, 28] LOOP
      INSERT INTO public.pep_doses (
        branch_id,
        case_id,
        dose_day,
        scheduled_date,
        status
      ) VALUES (
        v_case.branch_id,
        p_case_id,
        v_day,
        v_today + v_day,
        'scheduled'
      );
      v_doses_created := v_doses_created + 1;
    END LOOP;
  END IF;

  RETURN jsonb_build_object(
    'ok', TRUE,
    'case', to_jsonb(v_updated),
    'doses_created', v_doses_created
  );
END;
$$;

-- 3I. Record AEFI Report (Doctor Only)
CREATE OR REPLACE FUNCTION public.record_aefi_report(
  p_branch_id TEXT,
  p_case_id UUID,
  p_severity TEXT,
  p_notes TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_report RECORD;
BEGIN
  IF NOT public.is_branch_doctor(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch physician access required.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.aefi_reports (
    branch_id,
    case_id,
    severity,
    notes
  ) VALUES (
    p_branch_id,
    p_case_id,
    COALESCE(NULLIF(trim(p_severity), ''), 'mild'),
    COALESCE(p_notes, '')
  )
  RETURNING * INTO v_report;

  RETURN jsonb_build_object('ok', TRUE, 'report', to_jsonb(v_report));
END;
$$;

-- 3J. Triage Check-In
CREATE OR REPLACE FUNCTION public.triage_check_in(
  p_branch_id TEXT,
  p_patient_id UUID,
  p_exposure_category TEXT DEFAULT 'Category II',
  p_service_type TEXT DEFAULT 'PEP'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_case RECORD;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.clinical_cases (
    branch_id,
    patient_id,
    assigned_staff_id,
    exposure_category,
    service_type,
    status
  ) VALUES (
    p_branch_id,
    p_patient_id,
    (select auth.uid()),
    COALESCE(NULLIF(trim(p_exposure_category), ''), 'Category II'),
    COALESCE(NULLIF(trim(p_service_type), ''), 'PEP'),
    'active'
  )
  RETURNING * INTO v_case;

  RETURN jsonb_build_object('ok', TRUE, 'case', to_jsonb(v_case));
END;
$$;

-- 3K. Update Own Profile Preferences (Theme + Notifications Only)
CREATE OR REPLACE FUNCTION public.update_my_profile_preferences(
  p_theme_preference TEXT DEFAULT NULL,
  p_notification_prefs JSONB DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID := (select auth.uid());
  v_profile RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Authentication required.');
  END IF;

  UPDATE public.profiles
  SET
    theme_preference = COALESCE(NULLIF(trim(p_theme_preference), ''), theme_preference),
    notification_prefs = COALESCE(p_notification_prefs, notification_prefs),
    updated_at = NOW()
  WHERE id = v_uid
  RETURNING * INTO v_profile;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Profile not found.');
  END IF;

  RETURN jsonb_build_object('ok', TRUE, 'profile', to_jsonb(v_profile));
END;
$$;

REVOKE ALL ON FUNCTION public.get_branch_dashboard_summary(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_branch_dashboard_summary(TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.open_vaccine_vial(TEXT, UUID, INT, INT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.open_vaccine_vial(TEXT, UUID, INT, INT) TO authenticated;

REVOKE ALL ON FUNCTION public.administer_pep_dose(UUID, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.administer_pep_dose(UUID, UUID, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.reschedule_or_miss_pep_dose(UUID, TEXT, DATE) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reschedule_or_miss_pep_dose(UUID, TEXT, DATE) TO authenticated;

REVOKE ALL ON FUNCTION public.record_cold_chain_log(TEXT, NUMERIC, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_cold_chain_log(TEXT, NUMERIC, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.log_defaulter_call(TEXT, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.log_defaulter_call(TEXT, UUID, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.verify_ai_triage(UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.verify_ai_triage(UUID, TEXT, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.signoff_dosing_order(UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.signoff_dosing_order(UUID, TEXT, TEXT, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.record_aefi_report(TEXT, UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_aefi_report(TEXT, UUID, TEXT, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.triage_check_in(TEXT, UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.triage_check_in(TEXT, UUID, TEXT, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.update_my_profile_preferences(TEXT, JSONB) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_my_profile_preferences(TEXT, JSONB) TO authenticated;

NOTIFY pgrst, 'reload schema';

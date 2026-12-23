-- ============================================================================
-- Victorio Animal Bite Center — Phase 8 Re-Audit Security Fixes
-- 1. Profile-first public.is_vabc_admin() (blocks demoted/deactivated admins
--    even with stale JWT app_metadata)
-- 2. Admin-only INSERT on public.partner_applications (closes direct PostgREST
--    bypass of Turnstile, Zod, and rate limiting)
-- 3. Doctor-only INSERT/UPDATE RLS on ai_triage_submissions & aefi_reports
-- 4. Cross-branch case_id ownership checks on log_defaulter_call,
--    record_aefi_report, and defaulter_call_logs / aefi_reports RLS
-- 5. Per-user active booking cap (12) & duplicate slot guard in book_clinic_slot
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Profile-First public.is_vabc_admin() (u008 High)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_vabc_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID;
  v_profile RECORD;
  v_jwt_role TEXT;
BEGIN
  v_uid := (select auth.uid());
  IF v_uid IS NULL THEN
    RETURN FALSE;
  END IF;

  IF to_regclass('public.profiles') IS NOT NULL THEN
    SELECT p.role, p.is_active
    INTO v_profile
    FROM public.profiles p
    WHERE p.id = v_uid
    LIMIT 1;

    IF FOUND THEN
      RETURN COALESCE(v_profile.is_active, FALSE) = TRUE
        AND lower(COALESCE(v_profile.role, '')) = 'admin';
    END IF;
  END IF;

  v_jwt_role := COALESCE(
    (select auth.jwt()) -> 'app_metadata' ->> 'role',
    ''
  );
  RETURN lower(v_jwt_role) = 'admin';
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Close Direct PostgREST INSERT on public.partner_applications (u010/u011)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Public can submit partner application" ON public.partner_applications;
DROP POLICY IF EXISTS "Admins insert partner applications" ON public.partner_applications;
CREATE POLICY "Admins insert partner applications"
  ON public.partner_applications
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 3 & 4. Doctor-Only RLS + Cross-Branch case_id Ownership (u011)
-- ----------------------------------------------------------------------------
-- ai_triage_submissions (doctor-only INSERT/UPDATE)
DROP POLICY IF EXISTS "Branch staff insert ai_triage_submissions" ON public.ai_triage_submissions;
DROP POLICY IF EXISTS "Branch doctors insert ai_triage_submissions" ON public.ai_triage_submissions;
CREATE POLICY "Branch doctors insert ai_triage_submissions"
  ON public.ai_triage_submissions
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_branch_doctor(branch_id));

DROP POLICY IF EXISTS "Branch staff update ai_triage_submissions" ON public.ai_triage_submissions;
DROP POLICY IF EXISTS "Branch doctors update ai_triage_submissions" ON public.ai_triage_submissions;
CREATE POLICY "Branch doctors update ai_triage_submissions"
  ON public.ai_triage_submissions
  FOR UPDATE
  TO authenticated
  USING (public.is_branch_doctor(branch_id))
  WITH CHECK (public.is_branch_doctor(branch_id));

-- aefi_reports (doctor-only INSERT/UPDATE + case_id belongs to branch_id)
DROP POLICY IF EXISTS "Branch staff insert aefi_reports" ON public.aefi_reports;
DROP POLICY IF EXISTS "Branch doctors insert aefi_reports" ON public.aefi_reports;
CREATE POLICY "Branch doctors insert aefi_reports"
  ON public.aefi_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_branch_doctor(branch_id)
    AND EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      WHERE cc.id = aefi_reports.case_id
        AND cc.branch_id = aefi_reports.branch_id
    )
  );

DROP POLICY IF EXISTS "Branch staff update aefi_reports" ON public.aefi_reports;
DROP POLICY IF EXISTS "Branch doctors update aefi_reports" ON public.aefi_reports;
CREATE POLICY "Branch doctors update aefi_reports"
  ON public.aefi_reports
  FOR UPDATE
  TO authenticated
  USING (public.is_branch_doctor(branch_id))
  WITH CHECK (
    public.is_branch_doctor(branch_id)
    AND EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      WHERE cc.id = aefi_reports.case_id
        AND cc.branch_id = aefi_reports.branch_id
    )
  );

-- defaulter_call_logs (branch staff + case_id belongs to branch_id)
DROP POLICY IF EXISTS "Branch staff insert defaulter_call_logs" ON public.defaulter_call_logs;
CREATE POLICY "Branch staff insert defaulter_call_logs"
  ON public.defaulter_call_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_branch_staff(branch_id)
    AND EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      WHERE cc.id = defaulter_call_logs.case_id
        AND cc.branch_id = defaulter_call_logs.branch_id
    )
  );

DROP POLICY IF EXISTS "Branch staff update defaulter_call_logs" ON public.defaulter_call_logs;
CREATE POLICY "Branch staff update defaulter_call_logs"
  ON public.defaulter_call_logs
  FOR UPDATE
  TO authenticated
  USING (public.is_branch_staff(branch_id))
  WITH CHECK (
    public.is_branch_staff(branch_id)
    AND EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      WHERE cc.id = defaulter_call_logs.case_id
        AND cc.branch_id = defaulter_call_logs.branch_id
    )
  );

-- Cross-branch case_id ownership in log_defaulter_call() & record_aefi_report()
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

  IF NOT EXISTS (
    SELECT 1
    FROM public.clinical_cases cc
    WHERE cc.id = p_case_id
      AND cc.branch_id = p_branch_id
  ) THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'Clinical case does not belong to the selected branch.'
    );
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

  IF NOT EXISTS (
    SELECT 1
    FROM public.clinical_cases cc
    WHERE cc.id = p_case_id
      AND cc.branch_id = p_branch_id
  ) THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'Clinical case does not belong to the selected branch.'
    );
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

-- ----------------------------------------------------------------------------
-- 5. Per-User Active Booking Cap & Duplicate Slot Guard in book_clinic_slot()
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.book_clinic_slot(
  p_branch_id TEXT,
  p_visit_type TEXT,
  p_date DATE,
  p_slot_label TEXT,
  p_starts_at TIMESTAMPTZ,
  p_ends_at TIMESTAMPTZ,
  p_dependent_name TEXT DEFAULT '',
  p_visit_note TEXT DEFAULT '',
  p_auto_schedule_pep BOOLEAN DEFAULT FALSE
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_user_id UUID;
  v_patient_id UUID;
  v_active_bookings INT := 0;
  v_branch RECORD;
  v_branch_code TEXT;
  v_sched RECORD;
  v_exc RECORD;
  v_opens_at TIME := TIME '08:00';
  v_closes_at TIME := TIME '17:00';
  v_slot_minutes SMALLINT := 30;
  v_is_open BOOLEAN := TRUE;
  v_capacity INT := 4;
  v_slot_time TIME;
  v_slot_range TSTZRANGE;
  v_seat INT;
  v_assigned_seat INT := NULL;
  v_appt_code TEXT;
  v_remaining_seats INT := 0;
  v_pep_series_id UUID := NULL;
  v_pep_day_offset SMALLINT := NULL;
  v_follow_up_codes TEXT[] := ARRAY[]::TEXT[];
  v_fu_offset INT;
  v_fu_date DATE;
  v_fu_starts_at TIMESTAMPTZ;
  v_fu_ends_at TIMESTAMPTZ;
  v_fu_range TSTZRANGE;
  v_fu_open BOOLEAN;
  v_fu_cap INT;
  v_fu_code TEXT;
  v_fu_seat INT;
BEGIN
  v_user_id := (select auth.uid());
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Authentication required.');
  END IF;

  IF p_branch_id IS NULL OR p_date IS NULL OR p_starts_at IS NULL OR p_ends_at IS NULL OR p_ends_at <= p_starts_at THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid booking parameters.');
  END IF;

  IF p_date < (now() AT TIME ZONE 'Asia/Manila')::date THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Cannot book appointments in the past.');
  END IF;

  IF (p_starts_at AT TIME ZONE 'Asia/Manila')::date <> p_date THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Slot start time must match the selected date.');
  END IF;

  v_slot_time := (p_starts_at AT TIME ZONE 'Asia/Manila')::time;
  IF v_slot_time NOT IN (
    TIME '08:30',
    TIME '10:00',
    TIME '11:00',
    TIME '13:30',
    TIME '15:00',
    TIME '16:00'
  ) THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid clinic time slot.');
  END IF;

  SELECT COUNT(*)::INT INTO v_active_bookings
  FROM public.appointments a
  WHERE a.user_id = v_user_id
    AND a.status = 'Booked';

  IF v_active_bookings >= 12 THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'Maximum active bookings (12) reached. Please cancel or complete an existing appointment.'
    );
  END IF;

  v_slot_range := tstzrange(p_starts_at, p_ends_at, '[)');

  IF EXISTS (
    SELECT 1
    FROM public.appointments a
    WHERE a.user_id = v_user_id
      AND a.branch_id = p_branch_id
      AND a.status IN ('Booked', 'CheckedIn')
      AND a.slot_range IS NOT NULL
      AND a.slot_range && v_slot_range
  ) THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'You already have an active booking for this branch and time slot.'
    );
  END IF;

  SELECT id, name, short_name, is_active
  INTO v_branch
  FROM public.branches
  WHERE id = p_branch_id
  LIMIT 1;

  IF NOT FOUND OR NOT v_branch.is_active THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Selected branch is unavailable.');
  END IF;

  v_branch_code := upper(left(regexp_replace(v_branch.id, '[^a-zA-Z0-9]', '', 'g'), 6));

  -- Resolve schedule & exceptions for primary date
  SELECT s.opens_at, s.closes_at, s.slot_minutes, s.capacity, s.is_open
  INTO v_sched
  FROM public.branch_schedules s
  WHERE s.branch_id = p_branch_id
    AND s.weekday = EXTRACT(DOW FROM p_date)::SMALLINT
  LIMIT 1;

  IF FOUND THEN
    v_opens_at := COALESCE(v_sched.opens_at, TIME '08:00');
    v_closes_at := COALESCE(v_sched.closes_at, TIME '17:00');
    v_slot_minutes := GREATEST(COALESCE(v_sched.slot_minutes, 30), 5);
    v_capacity := COALESCE(v_sched.capacity, 4);
    v_is_open := COALESCE(v_sched.is_open, TRUE);
  END IF;

  IF v_slot_time < v_opens_at OR v_slot_time >= v_closes_at THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Selected time slot is outside clinic operating hours.');
  END IF;

  IF (p_ends_at - p_starts_at) <> make_interval(mins => v_slot_minutes) THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid slot duration.');
  END IF;

  SELECT e.is_closed, e.override_capacity
  INTO v_exc
  FROM public.branch_exceptions e
  WHERE e.branch_id = p_branch_id
    AND e.exception_date = p_date
  LIMIT 1;

  IF FOUND THEN
    IF v_exc.is_closed THEN
      v_is_open := FALSE;
      v_capacity := 0;
    ELSE
      v_is_open := TRUE;
      IF v_exc.override_capacity IS NOT NULL THEN
        v_capacity := GREATEST(v_exc.override_capacity, 0);
      END IF;
    END IF;
  END IF;

  IF NOT v_is_open OR v_capacity <= 0 THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Clinic is closed on the selected date.');
  END IF;

  SELECT p.id INTO v_patient_id
  FROM public.patients p
  WHERE p.user_id = v_user_id
  LIMIT 1;

  v_appt_code := 'VABC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));

  IF COALESCE(p_auto_schedule_pep, FALSE) THEN
    v_pep_series_id := gen_random_uuid();
    v_pep_day_offset := 0;
  END IF;

  -- Atomic race-free seat assignment via btree_gist exclusion constraint
  FOR v_seat IN 1..v_capacity LOOP
    BEGIN
      INSERT INTO public.appointments (
        appointment_code,
        user_id,
        patient_id,
        branch_id,
        branch_code,
        branch_name,
        visit_type,
        scheduled_date,
        scheduled_for,
        time_slot,
        slot_range,
        seat_no,
        dependent_name,
        visit_note,
        status,
        pep_series_id,
        pep_day_offset
      ) VALUES (
        v_appt_code,
        v_user_id,
        v_patient_id,
        p_branch_id,
        v_branch_code,
        v_branch.name,
        COALESCE(NULLIF(trim(p_visit_type), ''), 'Rabies Vaccination'),
        to_char(p_date, 'YYYY-MM-DD'),
        p_date,
        COALESCE(p_slot_label, ''),
        v_slot_range,
        v_seat,
        COALESCE(p_dependent_name, ''),
        COALESCE(p_visit_note, ''),
        'Booked',
        v_pep_series_id,
        v_pep_day_offset
      );
      v_assigned_seat := v_seat;
      EXIT;
    EXCEPTION
      WHEN exclusion_violation THEN
        CONTINUE;
    END;
  END LOOP;

  IF v_assigned_seat IS NULL THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'This time slot is now full. Please choose another slot.'
    );
  END IF;

  -- Compute remaining seats for the primary slot
  SELECT GREATEST(v_capacity - COUNT(*)::INT, 0)
  INTO v_remaining_seats
  FROM public.appointments a
  WHERE a.branch_id = p_branch_id
    AND a.status IN ('Booked', 'CheckedIn')
    AND a.slot_range IS NOT NULL
    AND a.slot_range && v_slot_range;

  -- Optionally auto-schedule linked Day 3 (+3d), Day 7 (+7d), Day 28 (+28d) PEP follow-ups
  IF v_pep_series_id IS NOT NULL THEN
    FOREACH v_fu_offset IN ARRAY ARRAY[3, 7, 28] LOOP
      v_fu_date := p_date + v_fu_offset;
      v_fu_starts_at := p_starts_at + make_interval(days => v_fu_offset);
      v_fu_ends_at := p_ends_at + make_interval(days => v_fu_offset);
      v_fu_range := tstzrange(v_fu_starts_at, v_fu_ends_at, '[)');

      v_fu_open := TRUE;
      v_fu_cap := 4;

      SELECT s.capacity, s.is_open
      INTO v_sched
      FROM public.branch_schedules s
      WHERE s.branch_id = p_branch_id
        AND s.weekday = EXTRACT(DOW FROM v_fu_date)::SMALLINT
      LIMIT 1;

      IF FOUND THEN
        v_fu_cap := COALESCE(v_sched.capacity, 4);
        v_fu_open := COALESCE(v_sched.is_open, TRUE);
      END IF;

      SELECT e.is_closed, e.override_capacity
      INTO v_exc
      FROM public.branch_exceptions e
      WHERE e.branch_id = p_branch_id
        AND e.exception_date = v_fu_date
      LIMIT 1;

      IF FOUND THEN
        IF v_exc.is_closed THEN
          v_fu_open := FALSE;
          v_fu_cap := 0;
        ELSE
          v_fu_open := TRUE;
          IF v_exc.override_capacity IS NOT NULL THEN
            v_fu_cap := GREATEST(v_exc.override_capacity, 0);
          END IF;
        END IF;
      END IF;

      IF v_fu_open AND v_fu_cap > 0 THEN
        v_fu_code := 'VABC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
        FOR v_fu_seat IN 1..v_fu_cap LOOP
          BEGIN
            INSERT INTO public.appointments (
              appointment_code,
              user_id,
              patient_id,
              branch_id,
              branch_code,
              branch_name,
              visit_type,
              scheduled_date,
              scheduled_for,
              time_slot,
              slot_range,
              seat_no,
              dependent_name,
              visit_note,
              status,
              pep_series_id,
              pep_day_offset
            ) VALUES (
              v_fu_code,
              v_user_id,
              v_patient_id,
              p_branch_id,
              v_branch_code,
              v_branch.name,
              'PEP Follow-Up (Day ' || v_fu_offset || ')',
              to_char(v_fu_date, 'YYYY-MM-DD'),
              v_fu_date,
              COALESCE(p_slot_label, ''),
              v_fu_range,
              v_fu_seat,
              COALESCE(p_dependent_name, ''),
              'Auto-scheduled PEP Day ' || v_fu_offset || ' follow-up',
              'Booked',
              v_pep_series_id,
              v_fu_offset::SMALLINT
            );
            v_follow_up_codes := array_append(v_follow_up_codes, v_fu_code);
            EXIT;
          EXCEPTION
            WHEN exclusion_violation THEN
              CONTINUE;
          END;
        END LOOP;
      END IF;
    END LOOP;
  END IF;

  RETURN jsonb_build_object(
    'ok', TRUE,
    'appointment_code', v_appt_code,
    'seat_no', v_assigned_seat,
    'remaining_seats', v_remaining_seats,
    'pep_series_id', v_pep_series_id,
    'follow_up_codes', to_jsonb(v_follow_up_codes)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) TO authenticated;

NOTIFY pgrst, 'reload schema';

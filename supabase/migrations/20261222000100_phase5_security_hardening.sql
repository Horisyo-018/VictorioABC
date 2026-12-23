-- ============================================================================
-- Victorio Animal Bite Center — Phase 5 Security Hardening Migration
-- 1. Strict cancel-only RLS + BEFORE UPDATE trigger on public.appointments
-- 2. Server-side date/slot/duration validation in public.book_clinic_slot()
-- 3. Dual-source staff guard (profiles.role + app_metadata.role) in
--    public.delete_my_patient_account()
-- 4. Hardened (select auth.uid()) policies on public.profiles
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Appointments RLS + Cancel-Only Trigger (F-9dce575e1c)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Patients insert own appointments" ON public.appointments;
DROP POLICY IF EXISTS "Admins insert appointments" ON public.appointments;
CREATE POLICY "Admins insert appointments"
  ON public.appointments
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients delete own appointments" ON public.appointments;
DROP POLICY IF EXISTS "Admins delete appointments" ON public.appointments;
CREATE POLICY "Admins delete appointments"
  ON public.appointments
  FOR DELETE
  TO authenticated
  USING (public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients update own appointments" ON public.appointments;
CREATE POLICY "Patients update own appointments"
  ON public.appointments
  FOR UPDATE
  TO authenticated
  USING (((select auth.uid()) = user_id AND status = 'Booked') OR public.is_vabc_admin())
  WITH CHECK (((select auth.uid()) = user_id AND status = 'Cancelled') OR public.is_vabc_admin());

CREATE OR REPLACE FUNCTION public.enforce_appointments_patient_cancel_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF (select auth.role()) = 'authenticated' AND NOT public.is_vabc_admin() THEN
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

DROP TRIGGER IF EXISTS trg_appointments_patient_cancel_only ON public.appointments;
CREATE TRIGGER trg_appointments_patient_cancel_only
  BEFORE UPDATE ON public.appointments
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_appointments_patient_cancel_only();

-- ----------------------------------------------------------------------------
-- 2. Harden public.book_clinic_slot (F-f0ef4ded4d)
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

  v_slot_range := tstzrange(p_starts_at, p_ends_at, '[)');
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

-- ----------------------------------------------------------------------------
-- 3. Harden public.delete_my_patient_account() (X-9a48ce13ad)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.delete_my_patient_account()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
  v_uid UUID;
  v_role TEXT;
  v_jwt_role TEXT;
BEGIN
  v_uid := (select auth.uid());
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Authentication required.');
  END IF;

  IF to_regclass('public.profiles') IS NOT NULL THEN
    SELECT p.role
    INTO v_role
    FROM public.profiles p
    WHERE p.id = v_uid
    LIMIT 1;
  END IF;

  v_jwt_role := COALESCE((select auth.jwt()) -> 'app_metadata' ->> 'role', '');

  IF lower(COALESCE(v_role, 'patient')) IN ('admin', 'doctor', 'nurse', 'franchise')
    OR lower(v_jwt_role) IN ('admin', 'doctor', 'nurse', 'franchise')
  THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'Staff accounts must be deactivated by an administrator.'
    );
  END IF;

  IF to_regclass('public.audit_logs') IS NOT NULL THEN
    INSERT INTO public.audit_logs (
      action,
      entity_type,
      entity_id,
      summary,
      metadata
    ) VALUES (
      'patient_account_deleted',
      'patient',
      v_uid::text,
      'Patient self-deleted account under RA 10173 right to erasure',
      jsonb_build_object('source', 'mobile_app')
    );
  END IF;

  IF to_regclass('public.device_tokens') IS NOT NULL THEN
    DELETE FROM public.device_tokens WHERE user_id = v_uid;
  END IF;

  IF to_regclass('public.reminder_dispatches') IS NOT NULL THEN
    DELETE FROM public.reminder_dispatches WHERE user_id = v_uid;
  END IF;

  IF to_regclass('public.patient_notifications') IS NOT NULL THEN
    DELETE FROM public.patient_notifications WHERE user_id = v_uid;
  END IF;

  IF to_regclass('public.appointments') IS NOT NULL THEN
    DELETE FROM public.appointments WHERE user_id = v_uid;
  END IF;

  IF to_regclass('public.patients') IS NOT NULL THEN
    DELETE FROM public.patients WHERE user_id = v_uid;
  END IF;

  IF to_regclass('public.profiles') IS NOT NULL THEN
    DELETE FROM public.profiles WHERE id = v_uid;
  END IF;

  IF to_regclass('auth.sessions') IS NOT NULL THEN
    DELETE FROM auth.sessions WHERE user_id = v_uid;
  END IF;

  IF to_regclass('auth.refresh_tokens') IS NOT NULL THEN
    DELETE FROM auth.refresh_tokens WHERE user_id = v_uid::text;
  END IF;

  DELETE FROM auth.users WHERE id = v_uid;

  RETURN jsonb_build_object(
    'ok', TRUE,
    'deleted_at', NOW()
  );
END;
$$;

REVOKE ALL ON FUNCTION public.delete_my_patient_account() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_patient_account() TO authenticated;

-- ----------------------------------------------------------------------------
-- 4. Profiles RLS Hardening with (select auth.uid())
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can read own profile" ON public.profiles;
CREATE POLICY "Users can read own profile"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING ((select auth.uid()) = id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Users can update own safe profile fields" ON public.profiles;
CREATE POLICY "Users can update own safe profile fields"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING ((select auth.uid()) = id OR public.is_vabc_admin())
  WITH CHECK (
    public.is_vabc_admin()
    OR (
      (select auth.uid()) = id
      AND role = (SELECT p.role FROM public.profiles p WHERE p.id = (select auth.uid()))
      AND branch_id IS NOT DISTINCT FROM (SELECT p.branch_id FROM public.profiles p WHERE p.id = (select auth.uid()))
      AND is_active = (SELECT p.is_active FROM public.profiles p WHERE p.id = (select auth.uid()))
    )
  );

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Victorio Animal Bite Center — Phase 12 DB Advisors & Booking Fixes
-- Covers: F-73, F-74, F-27, F-28, F-29, F-31, F-54, F-55, F-56
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. F-73: Live Realtime Publication (Idempotent)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_tbl TEXT;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    FOREACH v_tbl IN ARRAY ARRAY[
      'clinical_cases',
      'pep_doses',
      'vaccine_inventory',
      'reconstituted_vials',
      'patients',
      'staff_admin_reports'
    ] LOOP
      IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
          AND schemaname = 'public'
          AND tablename = v_tbl
      ) THEN
        EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', v_tbl);
      END IF;
    END LOOP;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 2. F-74: clinical_cases Dosing / PRC Signoff Columns + signoff_dosing_order
-- ----------------------------------------------------------------------------
ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS patient_weight_kg NUMERIC(5,2);

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS anatomical_site TEXT;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS allergies TEXT;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS prior_pep_within_3_months BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS is_pregnant BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS erig_hrig_type TEXT;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS erig_hrig_iu INTEGER;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS erig_hrig_ml NUMERIC(6,2);

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS regimen_type TEXT;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS philhealth_abtp_validated BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS doctor_prc_signoff_license TEXT;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS doctor_signed_off_at TIMESTAMPTZ;

ALTER TABLE public.clinical_cases
  ADD COLUMN IF NOT EXISTS doctor_signed_off_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_clinical_cases_doctor_signed_off_by
  ON public.clinical_cases (doctor_signed_off_by);

DROP FUNCTION IF EXISTS public.signoff_dosing_order(UUID, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.signoff_dosing_order(
  p_case_id UUID,
  p_exposure_category TEXT DEFAULT NULL,
  p_service_type TEXT DEFAULT NULL,
  p_status TEXT DEFAULT 'active',
  p_patient_weight_kg NUMERIC DEFAULT NULL,
  p_anatomical_site TEXT DEFAULT NULL,
  p_allergies TEXT DEFAULT NULL,
  p_prior_pep_within_3_months BOOLEAN DEFAULT NULL,
  p_is_pregnant BOOLEAN DEFAULT NULL,
  p_erig_hrig_type TEXT DEFAULT NULL,
  p_erig_hrig_iu INTEGER DEFAULT NULL,
  p_erig_hrig_ml NUMERIC DEFAULT NULL,
  p_regimen_type TEXT DEFAULT NULL,
  p_philhealth_abtp_validated BOOLEAN DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID := (SELECT auth.uid());
  v_case RECORD;
  v_updated RECORD;
  v_prc_license TEXT;
  v_existing_doses INT := 0;
  v_doses_created INT := 0;
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Manila')::date;
  v_day INT;
  v_schedule INT[];
BEGIN
  SELECT * INTO v_case FROM public.clinical_cases WHERE id = p_case_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Clinical case not found.');
  END IF;

  IF NOT public.is_branch_doctor(v_case.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch physician access required.' USING ERRCODE = '42501';
  END IF;

  IF p_patient_weight_kg IS NOT NULL AND (p_patient_weight_kg < 1 OR p_patient_weight_kg > 300) THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Patient weight must be between 1 and 300 kg.');
  END IF;

  IF p_erig_hrig_iu IS NOT NULL AND p_erig_hrig_iu < 0 THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'ERIG/HRIG IU cannot be negative.');
  END IF;

  IF p_erig_hrig_ml IS NOT NULL AND p_erig_hrig_ml < 0 THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'ERIG/HRIG mL cannot be negative.');
  END IF;

  SELECT p.prc_license_number
  INTO v_prc_license
  FROM public.profiles p
  WHERE p.id = v_uid
  LIMIT 1;

  UPDATE public.clinical_cases
  SET
    exposure_category = COALESCE(NULLIF(trim(p_exposure_category), ''), exposure_category),
    service_type = COALESCE(NULLIF(trim(p_service_type), ''), service_type),
    status = COALESCE(NULLIF(trim(p_status), ''), 'active'),
    assigned_staff_id = COALESCE(assigned_staff_id, v_uid),
    patient_weight_kg = COALESCE(p_patient_weight_kg, patient_weight_kg),
    anatomical_site = CASE
      WHEN p_anatomical_site IS NOT NULL THEN NULLIF(trim(p_anatomical_site), '')
      ELSE anatomical_site
    END,
    allergies = CASE
      WHEN p_allergies IS NOT NULL THEN NULLIF(trim(p_allergies), '')
      ELSE allergies
    END,
    prior_pep_within_3_months = COALESCE(p_prior_pep_within_3_months, prior_pep_within_3_months),
    is_pregnant = COALESCE(p_is_pregnant, is_pregnant),
    erig_hrig_type = CASE
      WHEN p_erig_hrig_type IS NOT NULL THEN NULLIF(trim(p_erig_hrig_type), '')
      ELSE erig_hrig_type
    END,
    erig_hrig_iu = COALESCE(p_erig_hrig_iu, erig_hrig_iu),
    erig_hrig_ml = COALESCE(p_erig_hrig_ml, erig_hrig_ml),
    regimen_type = CASE
      WHEN p_regimen_type IS NOT NULL THEN NULLIF(trim(p_regimen_type), '')
      ELSE regimen_type
    END,
    philhealth_abtp_validated = COALESCE(p_philhealth_abtp_validated, philhealth_abtp_validated),
    doctor_prc_signoff_license = NULLIF(trim(COALESCE(v_prc_license, '')), ''),
    doctor_signed_off_by = v_uid,
    doctor_signed_off_at = NOW()
  WHERE id = p_case_id
  RETURNING * INTO v_updated;

  SELECT COUNT(*)::INT INTO v_existing_doses
  FROM public.pep_doses WHERE case_id = p_case_id;

  IF v_existing_doses = 0 THEN
    IF COALESCE(p_prior_pep_within_3_months, FALSE) THEN
      v_schedule := ARRAY[0, 3];
    ELSE
      v_schedule := ARRAY[0, 3, 7, 28];
    END IF;

    FOREACH v_day IN ARRAY v_schedule LOOP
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

REVOKE ALL ON FUNCTION public.signoff_dosing_order(UUID, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, BOOLEAN, BOOLEAN, TEXT, INTEGER, NUMERIC, TEXT, BOOLEAN) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.signoff_dosing_order(UUID, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, BOOLEAN, BOOLEAN, TEXT, INTEGER, NUMERIC, TEXT, BOOLEAN) TO authenticated;

-- ----------------------------------------------------------------------------
-- 3. F-27: enforce_max_five_dependents Advisory Lock (Race Condition Fix)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.enforce_max_five_dependents()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_count INT := 0;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(NEW.guardian_user_id::text));

  SELECT COUNT(*)::INT
  INTO v_count
  FROM public.patient_dependents d
  WHERE d.guardian_user_id = NEW.guardian_user_id;

  IF v_count >= 5 THEN
    RAISE EXCEPTION 'Maximum of 5 family or dependent profiles allowed per account.'
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 4. F-28 & F-29: SET search_path = '' on Remaining 4 SECURITY DEFINER RPCs
--    + book_clinic_slot Dependent & Follow-Up Operating Hours Fixes
-- ----------------------------------------------------------------------------

-- 4A. public.get_branch_slot_availability
CREATE OR REPLACE FUNCTION public.get_branch_slot_availability(
  p_branch_id TEXT,
  p_date DATE
)
RETURNS TABLE (
  slot_label TEXT,
  starts_at TIMESTAMPTZ,
  ends_at TIMESTAMPTZ,
  total_capacity INT,
  booked_count INT,
  remaining_seats INT,
  is_available BOOLEAN
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_branch_active BOOLEAN := FALSE;
  v_weekday SMALLINT;
  v_opens_at TIME := TIME '08:00';
  v_closes_at TIME := TIME '17:00';
  v_slot_minutes SMALLINT := 30;
  v_capacity INT := 4;
  v_is_open BOOLEAN := TRUE;
  v_exc RECORD;
  v_sched RECORD;
BEGIN
  IF p_branch_id IS NULL OR p_date IS NULL THEN
    RETURN;
  END IF;

  SELECT b.is_active INTO v_branch_active
  FROM public.branches b
  WHERE b.id = p_branch_id;

  IF NOT COALESCE(v_branch_active, FALSE) THEN
    v_is_open := FALSE;
    v_capacity := 0;
  ELSE
    v_weekday := EXTRACT(DOW FROM p_date)::SMALLINT;

    SELECT s.opens_at, s.closes_at, s.slot_minutes, s.capacity, s.is_open
    INTO v_sched
    FROM public.branch_schedules s
    WHERE s.branch_id = p_branch_id
      AND s.weekday = v_weekday
    LIMIT 1;

    IF FOUND THEN
      v_opens_at := v_sched.opens_at;
      v_closes_at := v_sched.closes_at;
      v_slot_minutes := GREATEST(COALESCE(v_sched.slot_minutes, 30), 5);
      v_capacity := COALESCE(v_sched.capacity, 4);
      v_is_open := COALESCE(v_sched.is_open, TRUE);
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
  END IF;

  RETURN QUERY
  WITH clinical_blocks(ord, blk_label, blk_time) AS (
    VALUES
      (1, '08:30 AM', TIME '08:30'),
      (2, '10:00 AM', TIME '10:00'),
      (3, '11:00 AM', TIME '11:00'),
      (4, '01:30 PM', TIME '13:30'),
      (5, '03:00 PM', TIME '15:00'),
      (6, '04:00 PM', TIME '16:00')
  ),
  computed AS (
    SELECT
      cb.ord,
      cb.blk_label,
      ((p_date::timestamp + cb.blk_time) AT TIME ZONE 'Asia/Manila') AS s_at,
      ((p_date::timestamp + cb.blk_time) AT TIME ZONE 'Asia/Manila')
        + make_interval(mins => v_slot_minutes) AS e_at,
      CASE
        WHEN v_is_open AND cb.blk_time >= v_opens_at AND cb.blk_time < v_closes_at
          THEN GREATEST(v_capacity, 0)
        ELSE 0
      END AS eff_cap
    FROM clinical_blocks cb
  )
  SELECT
    c.blk_label::TEXT AS slot_label,
    c.s_at AS starts_at,
    c.e_at AS ends_at,
    c.eff_cap::INT AS total_capacity,
    COALESCE((
      SELECT COUNT(*)::INT
      FROM public.appointments a
      WHERE a.branch_id = p_branch_id
        AND a.status IN ('Booked', 'CheckedIn')
        AND (
          (a.slot_range IS NOT NULL AND a.slot_range && tstzrange(c.s_at, c.e_at, '[)'))
          OR (
            a.slot_range IS NULL
            AND COALESCE(a.scheduled_for, CASE WHEN a.scheduled_date ~ '^\d{4}-\d{2}-\d{2}$' THEN a.scheduled_date::DATE END) = p_date
            AND a.time_slot = c.blk_label
          )
        )
    ), 0) AS booked_count,
    GREATEST(
      c.eff_cap - COALESCE((
        SELECT COUNT(*)::INT
        FROM public.appointments a
        WHERE a.branch_id = p_branch_id
          AND a.status IN ('Booked', 'CheckedIn')
          AND (
            (a.slot_range IS NOT NULL AND a.slot_range && tstzrange(c.s_at, c.e_at, '[)'))
            OR (
              a.slot_range IS NULL
              AND COALESCE(a.scheduled_for, CASE WHEN a.scheduled_date ~ '^\d{4}-\d{2}-\d{2}$' THEN a.scheduled_date::DATE END) = p_date
              AND a.time_slot = c.blk_label
            )
          )
      ), 0),
      0
    )::INT AS remaining_seats,
    (
      c.eff_cap > 0
      AND (
        c.eff_cap - COALESCE((
          SELECT COUNT(*)::INT
          FROM public.appointments a
          WHERE a.branch_id = p_branch_id
            AND a.status IN ('Booked', 'CheckedIn')
            AND (
              (a.slot_range IS NOT NULL AND a.slot_range && tstzrange(c.s_at, c.e_at, '[)'))
              OR (
                a.slot_range IS NULL
                AND COALESCE(a.scheduled_for, CASE WHEN a.scheduled_date ~ '^\d{4}-\d{2}-\d{2}$' THEN a.scheduled_date::DATE END) = p_date
                AND a.time_slot = c.blk_label
              )
            )
        ), 0)
      ) > 0
    ) AS is_available
  FROM computed c
  ORDER BY c.ord;
END;
$$;

REVOKE ALL ON FUNCTION public.get_branch_slot_availability(TEXT, DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_branch_slot_availability(TEXT, DATE) TO anon, authenticated;

-- 4B. public.get_due_pep_reminders
CREATE OR REPLACE FUNCTION public.get_due_pep_reminders(
  p_now TIMESTAMPTZ DEFAULT NOW()
)
RETURNS TABLE (
  source_type TEXT,
  source_id UUID,
  user_id UUID,
  patient_id UUID,
  patient_uid TEXT,
  full_name TEXT,
  email TEXT,
  phone TEXT,
  branch_code TEXT,
  branch_name TEXT,
  visit_label TEXT,
  scheduled_date DATE,
  time_slot TEXT,
  reminder_window TEXT,
  is_urgent BOOLEAN,
  active_push_tokens TEXT[]
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_now_pht TIMESTAMP;
  v_today_pht DATE;
  v_hour_pht INT;
BEGIN
  v_now_pht := COALESCE(p_now, NOW()) AT TIME ZONE 'Asia/Manila';
  v_today_pht := v_now_pht::DATE;
  v_hour_pht := EXTRACT(HOUR FROM v_now_pht)::INT;

  RETURN QUERY
  WITH raw_candidates AS (
    -- A. Unadministered PEP doses within [-3d, +1d]
    SELECT
      'pep_dose'::TEXT AS source_type,
      d.id AS source_id,
      p.user_id,
      p.id AS patient_id,
      COALESCE(p.patient_uid, '')::TEXT AS patient_uid,
      COALESCE(p.full_name, 'Patient')::TEXT AS full_name,
      COALESCE(p.email, '')::TEXT AS email,
      COALESCE(p.phone, '')::TEXT AS phone,
      COALESCE(
        NULLIF(b.branch_code, ''),
        upper(left(regexp_replace(COALESCE(b.id, ''), '[^a-zA-Z0-9]', '', 'g'), 6)),
        ''
      )::TEXT AS branch_code,
      COALESCE(b.name, '')::TEXT AS branch_name,
      ('PEP Day ' || d.dose_day || ' Dose')::TEXT AS visit_label,
      d.scheduled_date AS due_date,
      '08:30 AM'::TEXT AS time_slot,
      8::INT AS slot_hour,
      COALESCE(p.reminder_lead_time, '3h')::TEXT AS reminder_lead_time
    FROM public.pep_doses d
    JOIN public.clinical_cases cc ON cc.id = d.case_id
    JOIN public.patients p ON p.id = cc.patient_id
    LEFT JOIN public.branches b ON b.id = COALESCE(d.branch_id, cc.branch_id, p.branch_id)
    WHERE d.administered_at IS NULL
      AND d.status IN ('scheduled', 'pending', 'due', 'overdue')
      AND d.scheduled_date IS NOT NULL
      AND d.scheduled_date BETWEEN (v_today_pht - 3) AND (v_today_pht + 1)
      AND p.pep_reminders_enabled = TRUE
      AND p.user_id IS NOT NULL

    UNION ALL

    -- B. Booked clinic appointments within [-1d, +1d]
    SELECT
      'appointment'::TEXT AS source_type,
      a.id AS source_id,
      p.user_id,
      p.id AS patient_id,
      COALESCE(p.patient_uid, '')::TEXT AS patient_uid,
      COALESCE(p.full_name, 'Patient')::TEXT AS full_name,
      COALESCE(p.email, '')::TEXT AS email,
      COALESCE(p.phone, '')::TEXT AS phone,
      COALESCE(NULLIF(a.branch_code, ''), NULLIF(b.branch_code, ''), '')::TEXT AS branch_code,
      COALESCE(NULLIF(a.branch_name, ''), NULLIF(b.name, ''), '')::TEXT AS branch_name,
      COALESCE(NULLIF(a.visit_type, ''), 'Clinic Appointment')::TEXT AS visit_label,
      a.scheduled_for AS due_date,
      COALESCE(NULLIF(a.time_slot, ''), '08:30 AM')::TEXT AS time_slot,
      CASE
        WHEN trim(COALESCE(a.time_slot, '')) ~* '^\d{1,2}:\d{2}\s*(AM|PM)$'
          THEN EXTRACT(HOUR FROM to_timestamp(trim(a.time_slot), 'HH12:MI AM')::TIME)::INT
        WHEN trim(COALESCE(a.time_slot, '')) ~ '^\d{1,2}:\d{2}'
          THEN EXTRACT(HOUR FROM substring(trim(a.time_slot) FROM '^\d{1,2}:\d{2}')::TIME)::INT
        ELSE 8
      END AS slot_hour,
      COALESCE(p.reminder_lead_time, '3h')::TEXT AS reminder_lead_time
    FROM public.appointments a
    JOIN public.patients p
      ON (p.id = a.patient_id OR (a.patient_id IS NULL AND p.user_id = a.user_id))
    LEFT JOIN public.branches b ON b.id = a.branch_id
    WHERE a.status = 'Booked'
      AND a.scheduled_for IS NOT NULL
      AND a.scheduled_for BETWEEN (v_today_pht - 1) AND (v_today_pht + 1)
      AND p.pep_reminders_enabled = TRUE
      AND p.user_id IS NOT NULL
  ),
  matched_windows AS (
    SELECT
      c.*,
      w.reminder_window
    FROM raw_candidates c
    CROSS JOIN LATERAL (
      SELECT 'daily_7am'::TEXT AS reminder_window
      WHERE v_hour_pht = 7 AND c.due_date = v_today_pht
      UNION ALL
      SELECT 'overdue_followup'::TEXT AS reminder_window
      WHERE v_hour_pht = 8 AND c.due_date < v_today_pht
      UNION ALL
      SELECT 'lead_1d'::TEXT AS reminder_window
      WHERE c.reminder_lead_time = '1d'
        AND c.due_date = (v_today_pht + 1)
        AND v_hour_pht = 8
      UNION ALL
      SELECT 'lead_3h'::TEXT AS reminder_window
      WHERE c.reminder_lead_time = '3h'
        AND c.due_date = v_today_pht
        AND (c.slot_hour - 3) = v_hour_pht
      UNION ALL
      SELECT 'lead_1h'::TEXT AS reminder_window
      WHERE c.reminder_lead_time = '1h'
        AND c.due_date = v_today_pht
        AND (c.slot_hour - 1) = v_hour_pht
    ) w
  )
  SELECT
    mw.source_type,
    mw.source_id,
    mw.user_id,
    mw.patient_id,
    mw.patient_uid,
    mw.full_name,
    mw.email,
    mw.phone,
    mw.branch_code,
    mw.branch_name,
    mw.visit_label,
    mw.due_date AS scheduled_date,
    mw.time_slot,
    mw.reminder_window,
    (mw.reminder_window IN ('daily_7am', 'overdue_followup') OR mw.due_date < v_today_pht) AS is_urgent,
    COALESCE(
      ARRAY_REMOVE(ARRAY_AGG(dt.token) FILTER (WHERE dt.is_active), NULL),
      ARRAY[]::TEXT[]
    ) AS active_push_tokens
  FROM matched_windows mw
  LEFT JOIN public.device_tokens dt
    ON dt.user_id = mw.user_id
    AND dt.is_active = TRUE
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.reminder_dispatches rd
    WHERE rd.source_type = mw.source_type
      AND rd.source_id = mw.source_id
      AND rd.reminder_window = mw.reminder_window
      AND rd.scheduled_for_date = mw.due_date
      AND rd.channel = 'in_app'
      AND rd.status = 'sent'
  )
  GROUP BY
    mw.source_type,
    mw.source_id,
    mw.user_id,
    mw.patient_id,
    mw.patient_uid,
    mw.full_name,
    mw.email,
    mw.phone,
    mw.branch_code,
    mw.branch_name,
    mw.visit_label,
    mw.due_date,
    mw.time_slot,
    mw.reminder_window
  ORDER BY mw.due_date ASC, mw.user_id ASC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_due_pep_reminders(TIMESTAMPTZ) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_due_pep_reminders(TIMESTAMPTZ) TO service_role;

-- 4C. public.book_clinic_slot (with p_dependent_id, PEP cap check, and follow-up hours check)
DROP FUNCTION IF EXISTS public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN);

CREATE OR REPLACE FUNCTION public.book_clinic_slot(
  p_branch_id TEXT,
  p_visit_type TEXT,
  p_date DATE,
  p_slot_label TEXT,
  p_starts_at TIMESTAMPTZ,
  p_ends_at TIMESTAMPTZ,
  p_dependent_name TEXT DEFAULT '',
  p_visit_note TEXT DEFAULT '',
  p_auto_schedule_pep BOOLEAN DEFAULT FALSE,
  p_dependent_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id UUID;
  v_patient_id UUID;
  v_active_bookings INT := 0;
  v_needed_slots INT := 1;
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
  v_fu_time TIME;
  v_fu_range TSTZRANGE;
  v_fu_opens_at TIME;
  v_fu_closes_at TIME;
  v_fu_open BOOLEAN;
  v_fu_cap INT;
  v_fu_code TEXT;
  v_fu_seat INT;
BEGIN
  v_user_id := (SELECT auth.uid());
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Authentication required.');
  END IF;

  IF p_branch_id IS NULL OR p_date IS NULL OR p_starts_at IS NULL OR p_ends_at IS NULL OR p_ends_at <= p_starts_at THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid booking parameters.');
  END IF;

  IF p_date < (NOW() AT TIME ZONE 'Asia/Manila')::date THEN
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

  IF p_dependent_id IS NOT NULL THEN
    IF NOT EXISTS (
      SELECT 1
      FROM public.patient_dependents pd
      WHERE pd.id = p_dependent_id
        AND pd.guardian_user_id = v_user_id
    ) THEN
      RETURN jsonb_build_object('ok', FALSE, 'error', 'Selected dependent profile was not found.');
    END IF;
  END IF;

  IF COALESCE(p_auto_schedule_pep, FALSE) THEN
    v_needed_slots := 4;
  END IF;

  SELECT COUNT(*)::INT INTO v_active_bookings
  FROM public.appointments a
  WHERE a.user_id = v_user_id
    AND a.status = 'Booked';

  IF (v_active_bookings + v_needed_slots) > 12 THEN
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
        dependent_id,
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
        p_dependent_id,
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
      v_fu_time := (v_fu_starts_at AT TIME ZONE 'Asia/Manila')::time;
      v_fu_range := tstzrange(v_fu_starts_at, v_fu_ends_at, '[)');

      v_fu_opens_at := TIME '08:00';
      v_fu_closes_at := TIME '17:00';
      v_fu_open := TRUE;
      v_fu_cap := 4;

      SELECT s.opens_at, s.closes_at, s.capacity, s.is_open
      INTO v_sched
      FROM public.branch_schedules s
      WHERE s.branch_id = p_branch_id
        AND s.weekday = EXTRACT(DOW FROM v_fu_date)::SMALLINT
      LIMIT 1;

      IF FOUND THEN
        v_fu_opens_at := COALESCE(v_sched.opens_at, TIME '08:00');
        v_fu_closes_at := COALESCE(v_sched.closes_at, TIME '17:00');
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

      IF v_fu_time < v_fu_opens_at OR v_fu_time >= v_fu_closes_at THEN
        v_fu_open := FALSE;
      END IF;

      IF v_fu_open AND v_fu_cap > 0 THEN
        v_fu_code := 'VABC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
        FOR v_fu_seat IN 1..v_fu_cap LOOP
          BEGIN
            INSERT INTO public.appointments (
              appointment_code,
              user_id,
              patient_id,
              dependent_id,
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
              p_dependent_id,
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

REVOKE ALL ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN, UUID) TO authenticated;

-- 4D. public.delete_my_patient_account
CREATE OR REPLACE FUNCTION public.delete_my_patient_account()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID;
  v_role TEXT;
  v_jwt_role TEXT;
BEGIN
  v_uid := (SELECT auth.uid());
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

  v_jwt_role := COALESCE((SELECT auth.jwt()) -> 'app_metadata' ->> 'role', '');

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

  IF to_regclass('public.patient_dependents') IS NOT NULL THEN
    DELETE FROM public.patient_dependents WHERE guardian_user_id = v_uid;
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
-- 5. F-31: Advisors 0028 & 0029 (Split Public/Auth Policies & Function Grants)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Public can read active branches" ON public.branches;
DROP POLICY IF EXISTS "Anon can read active branches" ON public.branches;
DROP POLICY IF EXISTS "Authenticated can read active branches" ON public.branches;

CREATE POLICY "Anon can read active branches"
  ON public.branches
  FOR SELECT
  TO anon
  USING (is_active = TRUE);

CREATE POLICY "Authenticated can read active branches"
  ON public.branches
  FOR SELECT
  TO authenticated
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Public can read active site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Anon can read active site_faqs" ON public.site_faqs;
DROP POLICY IF EXISTS "Authenticated can read active site_faqs" ON public.site_faqs;

CREATE POLICY "Anon can read active site_faqs"
  ON public.site_faqs
  FOR SELECT
  TO anon
  USING (is_active = TRUE);

CREATE POLICY "Authenticated can read active site_faqs"
  ON public.site_faqs
  FOR SELECT
  TO authenticated
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Public can read active site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Anon can read active site_partners" ON public.site_partners;
DROP POLICY IF EXISTS "Authenticated can read active site_partners" ON public.site_partners;

CREATE POLICY "Anon can read active site_partners"
  ON public.site_partners
  FOR SELECT
  TO anon
  USING (is_active = TRUE);

CREATE POLICY "Authenticated can read active site_partners"
  ON public.site_partners
  FOR SELECT
  TO authenticated
  USING (is_active = TRUE OR public.is_vabc_admin());

REVOKE ALL ON FUNCTION public.is_vabc_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_vabc_admin() TO authenticated;

REVOKE ALL ON FUNCTION public.log_staff_session_event(TEXT, JSONB) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.log_staff_session_event(TEXT, JSONB) TO authenticated;

REVOKE ALL ON FUNCTION public.trg_audit_staff_admin_report() FROM PUBLIC, anon, authenticated;

-- ----------------------------------------------------------------------------
-- 6. F-54: Harden update_my_staff_profile with Active Staff Role Guard
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_my_staff_profile(
  p_full_name TEXT DEFAULT NULL,
  p_contact_number TEXT DEFAULT NULL,
  p_avatar_color TEXT DEFAULT NULL,
  p_prc_license_number TEXT DEFAULT NULL,
  p_prc_expiry_date DATE DEFAULT NULL,
  p_theme_preference TEXT DEFAULT NULL,
  p_table_density TEXT DEFAULT NULL,
  p_notification_prefs JSONB DEFAULT NULL,
  p_must_change_password BOOLEAN DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID := (SELECT auth.uid());
  v_caller_role TEXT;
  v_caller_active BOOLEAN;
  v_updated public.profiles;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT p.role, p.is_active
  INTO v_caller_role, v_caller_active
  FROM public.profiles p
  WHERE p.id = v_uid
  LIMIT 1;

  IF NOT FOUND
     OR COALESCE(v_caller_active, FALSE) IS NOT TRUE
     OR lower(COALESCE(v_caller_role, '')) NOT IN ('admin', 'doctor', 'nurse', 'franchise')
  THEN
    RAISE EXCEPTION 'Forbidden: active staff account required' USING ERRCODE = '42501';
  END IF;

  UPDATE public.profiles
  SET
    full_name = COALESCE(NULLIF(btrim(p_full_name), ''), full_name),
    contact_number = CASE WHEN p_contact_number IS NOT NULL THEN btrim(p_contact_number) ELSE contact_number END,
    avatar_color = CASE WHEN p_avatar_color IS NOT NULL AND p_avatar_color ~ '^#[0-9A-Fa-f]{6}$' THEN p_avatar_color ELSE avatar_color END,
    prc_license_number = CASE WHEN p_prc_license_number IS NOT NULL THEN NULLIF(btrim(p_prc_license_number), '') ELSE prc_license_number END,
    prc_expiry_date = COALESCE(p_prc_expiry_date, prc_expiry_date),
    theme_preference = CASE WHEN p_theme_preference IN ('light', 'dark') THEN p_theme_preference ELSE theme_preference END,
    table_density = CASE WHEN p_table_density IN ('comfortable', 'compact') THEN p_table_density ELSE table_density END,
    notification_prefs = COALESCE(p_notification_prefs, notification_prefs),
    -- must_change_password = FALSE is cleared strictly server-side by /api/v1/account/profile after auth.admin.updateUserById
    must_change_password = CASE
      WHEN p_must_change_password IS TRUE THEN TRUE
      ELSE must_change_password
    END,
    updated_at = NOW()
  WHERE id = v_uid
  RETURNING * INTO v_updated;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found' USING ERRCODE = 'P0002';
  END IF;

  RETURN to_jsonb(v_updated);
END;
$$;

REVOKE ALL ON FUNCTION public.update_my_staff_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT, TEXT, JSONB, BOOLEAN) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_my_staff_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT, TEXT, JSONB, BOOLEAN) TO authenticated;

-- ----------------------------------------------------------------------------
-- 7. F-55: staff_admin_reports.updated_at BEFORE UPDATE Trigger
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_set_staff_admin_reports_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_staff_admin_reports_updated_at ON public.staff_admin_reports;
CREATE TRIGGER trg_staff_admin_reports_updated_at
  BEFORE UPDATE ON public.staff_admin_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_staff_admin_reports_updated_at();

-- ----------------------------------------------------------------------------
-- 8. F-56: update_my_profile_preferences Theme Allowlist
-- ----------------------------------------------------------------------------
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
  v_uid UUID := (SELECT auth.uid());
  v_profile RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Authentication required.');
  END IF;

  IF p_theme_preference IS NOT NULL AND p_theme_preference NOT IN ('light', 'dark') THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Invalid theme preference. Must be light or dark.');
  END IF;

  UPDATE public.profiles
  SET
    theme_preference = COALESCE(p_theme_preference, theme_preference),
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

REVOKE ALL ON FUNCTION public.update_my_profile_preferences(TEXT, JSONB) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_my_profile_preferences(TEXT, JSONB) TO authenticated;

NOTIFY pgrst, 'reload schema';

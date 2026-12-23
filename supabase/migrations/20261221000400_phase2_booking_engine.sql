-- ============================================================================
-- Victorio Animal Bite Center — Phase 2 Booking Engine Migration
-- Multi-seat btree_gist exclusion, branch schedules/exceptions, strict RLS,
-- and atomic slot availability + booking RPCs.
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;

-- ----------------------------------------------------------------------------
-- 1. Branch Weekly Schedules
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.branch_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT NOT NULL REFERENCES public.branches(id) ON DELETE CASCADE ON UPDATE CASCADE,
  weekday SMALLINT NOT NULL CHECK (weekday BETWEEN 0 AND 6),
  opens_at TIME NOT NULL DEFAULT '08:00',
  closes_at TIME NOT NULL DEFAULT '17:00',
  slot_minutes SMALLINT NOT NULL DEFAULT 30,
  capacity SMALLINT NOT NULL DEFAULT 4 CHECK (capacity BETWEEN 1 AND 30),
  is_open BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE (branch_id, weekday)
);

-- Seed Mon-Sun (0=Sunday .. 6=Saturday) defaults for all existing branches
INSERT INTO public.branch_schedules (branch_id, weekday)
SELECT b.id, d.weekday
FROM public.branches b
CROSS JOIN generate_series(0, 6) AS d(weekday)
ON CONFLICT (branch_id, weekday) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 2. Branch Date Exceptions (Holidays, Closures, Capacity Overrides)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.branch_exceptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT NOT NULL REFERENCES public.branches(id) ON DELETE CASCADE ON UPDATE CASCADE,
  exception_date DATE NOT NULL,
  is_closed BOOLEAN NOT NULL DEFAULT TRUE,
  override_capacity SMALLINT,
  reason TEXT NOT NULL DEFAULT '',
  UNIQUE (branch_id, exception_date)
);

-- ----------------------------------------------------------------------------
-- 3. Extend public.appointments Additively + Exclusion Constraint
-- ----------------------------------------------------------------------------
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS scheduled_for DATE;
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS slot_range TSTZRANGE;
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS seat_no SMALLINT CHECK (seat_no IS NULL OR seat_no >= 1);
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS pep_series_id UUID;
ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS pep_day_offset SMALLINT;

-- Safely replace any existing status CHECK constraint
DO $$
DECLARE
  rec RECORD;
BEGIN
  FOR rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.appointments'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%status%'
  LOOP
    EXECUTE format('ALTER TABLE public.appointments DROP CONSTRAINT %I', rec.conname);
  END LOOP;

  ALTER TABLE public.appointments
    ADD CONSTRAINT appointments_status_check
    CHECK (status IN ('Booked', 'CheckedIn', 'Completed', 'Cancelled', 'NoShow'));
END $$;

CREATE INDEX IF NOT EXISTS idx_appointments_branch_date_status
  ON public.appointments (branch_id, scheduled_for, status);

-- Idempotently add btree_gist multi-seat exclusion constraint
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = 'public.appointments'::regclass
      AND conname = 'appointments_no_double_book_excl'
  ) THEN
    ALTER TABLE public.appointments
      ADD CONSTRAINT appointments_no_double_book_excl
      EXCLUDE USING gist (
        branch_id WITH =,
        seat_no WITH =,
        slot_range WITH &&
      )
      WHERE (
        status IN ('Booked', 'CheckedIn')
        AND branch_id IS NOT NULL
        AND seat_no IS NOT NULL
        AND slot_range IS NOT NULL
      );
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 4. Strict RLS on branch_schedules and branch_exceptions
-- ----------------------------------------------------------------------------
ALTER TABLE public.branch_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.branch_exceptions ENABLE ROW LEVEL SECURITY;

-- branch_schedules policies
DROP POLICY IF EXISTS "Public can read branch schedules" ON public.branch_schedules;
CREATE POLICY "Public can read branch schedules"
  ON public.branch_schedules
  FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Admin can insert branch schedules" ON public.branch_schedules;
CREATE POLICY "Admin can insert branch schedules"
  ON public.branch_schedules
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update branch schedules" ON public.branch_schedules;
CREATE POLICY "Admin can update branch schedules"
  ON public.branch_schedules
  FOR UPDATE
  TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete branch schedules" ON public.branch_schedules;
CREATE POLICY "Admin can delete branch schedules"
  ON public.branch_schedules
  FOR DELETE
  TO authenticated
  USING (public.is_vabc_admin());

-- branch_exceptions policies
DROP POLICY IF EXISTS "Public can read branch exceptions" ON public.branch_exceptions;
CREATE POLICY "Public can read branch exceptions"
  ON public.branch_exceptions
  FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Admin can insert branch exceptions" ON public.branch_exceptions;
CREATE POLICY "Admin can insert branch exceptions"
  ON public.branch_exceptions
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update branch exceptions" ON public.branch_exceptions;
CREATE POLICY "Admin can update branch exceptions"
  ON public.branch_exceptions
  FOR UPDATE
  TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete branch exceptions" ON public.branch_exceptions;
CREATE POLICY "Admin can delete branch exceptions"
  ON public.branch_exceptions
  FOR DELETE
  TO authenticated
  USING (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 5. RPC: public.get_branch_slot_availability
-- ----------------------------------------------------------------------------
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
SET search_path = public, extensions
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

-- ----------------------------------------------------------------------------
-- 6. RPC: public.book_clinic_slot (Atomic Seat Assignment + Optional PEP Series)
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
  v_is_open BOOLEAN := TRUE;
  v_capacity INT := 4;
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
  SELECT s.capacity, s.is_open
  INTO v_sched
  FROM public.branch_schedules s
  WHERE s.branch_id = p_branch_id
    AND s.weekday = EXTRACT(DOW FROM p_date)::SMALLINT
  LIMIT 1;

  IF FOUND THEN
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

-- ----------------------------------------------------------------------------
-- 7. RPC Execute Grants + PostgREST Schema Reload
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.get_branch_slot_availability(TEXT, DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_branch_slot_availability(TEXT, DATE) TO anon, authenticated;

REVOKE ALL ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) TO authenticated;

NOTIFY pgrst, 'reload schema';

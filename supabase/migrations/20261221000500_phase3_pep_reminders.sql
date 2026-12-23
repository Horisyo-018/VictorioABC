-- ============================================================================
-- Victorio Animal Bite Center — Phase 3 PEP Reminders & Push Notifications
-- Security-hardened is_vabc_admin(), patient reminder preferences,
-- device_tokens, reminder_dispatches, get_due_pep_reminders() RPC,
-- and guarded pg_cron + pg_net + Vault hourly schedule.
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Security Fix: Harden public.is_vabc_admin()
--    Never trust user_metadata (editable by end users). Check ONLY
--    app_metadata.role and public.profiles.role using (select auth.uid()).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_vabc_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  jwt_role TEXT;
  profile_role TEXT;
BEGIN
  v_uid := (select auth.uid());
  jwt_role := COALESCE(
    (select auth.jwt()) -> 'app_metadata' ->> 'role',
    ''
  );
  IF lower(jwt_role) = 'admin' THEN
    RETURN TRUE;
  END IF;

  IF to_regclass('public.profiles') IS NOT NULL AND v_uid IS NOT NULL THEN
    SELECT p.role
    INTO profile_role
    FROM public.profiles p
    WHERE p.id = v_uid
    LIMIT 1;

    IF lower(COALESCE(profile_role, '')) = 'admin' THEN
      RETURN TRUE;
    END IF;
  END IF;

  RETURN FALSE;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Patient Reminder Preferences on public.patients
-- ----------------------------------------------------------------------------
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS pep_reminders_enabled BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS reminder_lead_time TEXT NOT NULL DEFAULT '3h'
  CHECK (reminder_lead_time IN ('1h', '3h', '1d'));

ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS reminder_timezone TEXT NOT NULL DEFAULT 'Asia/Manila';

ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS preferred_language TEXT NOT NULL DEFAULT 'en';

-- ----------------------------------------------------------------------------
-- 3. Table: public.device_tokens (FCM / Push Token Registry)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.device_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  patient_id UUID REFERENCES public.patients(id) ON DELETE SET NULL,
  token TEXT NOT NULL,
  platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  device_label TEXT NOT NULL DEFAULT '',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, token)
);

CREATE INDEX IF NOT EXISTS idx_device_tokens_user_active
  ON public.device_tokens (user_id)
  WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_device_tokens_patient_id
  ON public.device_tokens (patient_id);

ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users select own device tokens" ON public.device_tokens;
CREATE POLICY "Users select own device tokens"
  ON public.device_tokens
  FOR SELECT
  TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Users insert own device tokens" ON public.device_tokens;
CREATE POLICY "Users insert own device tokens"
  ON public.device_tokens
  FOR INSERT
  TO authenticated
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Users update own device tokens" ON public.device_tokens;
CREATE POLICY "Users update own device tokens"
  ON public.device_tokens
  FOR UPDATE
  TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin())
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Users delete own device tokens" ON public.device_tokens;
CREATE POLICY "Users delete own device tokens"
  ON public.device_tokens
  FOR DELETE
  TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 4. Table: public.reminder_dispatches (Idempotent Multi-Channel Audit Log)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reminder_dispatches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  patient_id UUID REFERENCES public.patients(id) ON DELETE SET NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('pep_dose', 'appointment')),
  source_id UUID NOT NULL,
  reminder_window TEXT NOT NULL CHECK (
    reminder_window IN ('daily_7am', 'lead_1d', 'lead_3h', 'lead_1h', 'overdue_followup')
  ),
  channel TEXT NOT NULL CHECK (channel IN ('push', 'email', 'sms', 'in_app')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed', 'skipped')),
  provider TEXT NOT NULL DEFAULT '',
  provider_message_id TEXT,
  error_message TEXT,
  scheduled_for_date DATE NOT NULL,
  dispatched_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reminder_dispatches_user_created
  ON public.reminder_dispatches (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reminder_dispatches_source
  ON public.reminder_dispatches (source_type, source_id);

CREATE INDEX IF NOT EXISTS idx_reminder_dispatches_patient_id
  ON public.reminder_dispatches (patient_id);

ALTER TABLE public.reminder_dispatches ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users select own reminder dispatches" ON public.reminder_dispatches;
CREATE POLICY "Users select own reminder dispatches"
  ON public.reminder_dispatches
  FOR SELECT
  TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Admins insert reminder dispatches" ON public.reminder_dispatches;
CREATE POLICY "Admins insert reminder dispatches"
  ON public.reminder_dispatches
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admins update reminder dispatches" ON public.reminder_dispatches;
CREATE POLICY "Admins update reminder dispatches"
  ON public.reminder_dispatches
  FOR UPDATE
  TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admins delete reminder dispatches" ON public.reminder_dispatches;
CREATE POLICY "Admins delete reminder dispatches"
  ON public.reminder_dispatches
  FOR DELETE
  TO authenticated
  USING (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 5. Service-Only RPC: public.get_due_pep_reminders(p_now TIMESTAMPTZ)
-- ----------------------------------------------------------------------------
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
SET search_path = public, extensions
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

-- ----------------------------------------------------------------------------
-- 6. Guarded pg_cron + pg_net + Vault Hourly Schedule
-- ----------------------------------------------------------------------------
-- One-time Vault setup (run manually in Supabase SQL Editor with real values):
--   SELECT vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
--   SELECT vault.create_secret('<random-cron-secret>', 'notify_cron_secret');
--   -- Optional fallback if notify_cron_secret is omitted:
--   -- SELECT vault.create_secret('<service-role-key>', 'service_role_key');

DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'pg_cron extension skipped: %', SQLERRM;
END $$;

DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_net;
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'pg_net extension skipped: %', SQLERRM;
END $$;

DO $$
DECLARE
  v_job RECORD;
BEGIN
  IF to_regclass('cron.job') IS NULL THEN
    RAISE NOTICE 'cron.job unavailable; skipping victorio-notify-vaccine-dose-hourly schedule.';
    RETURN;
  END IF;

  FOR v_job IN
    SELECT jobid
    FROM cron.job
    WHERE jobname = 'victorio-notify-vaccine-dose-hourly'
  LOOP
    PERFORM cron.unschedule(v_job.jobid);
  END LOOP;

  PERFORM cron.schedule(
    'victorio-notify-vaccine-dose-hourly',
    '0 * * * *',
    $cron$
    DO $inner$
    DECLARE
      v_project_url TEXT;
      v_cron_secret TEXT;
    BEGIN
      IF to_regclass('vault.decrypted_secrets') IS NULL THEN
        RAISE NOTICE 'Vault unavailable; skipping notify-vaccine-dose HTTP trigger.';
        RETURN;
      END IF;

      SELECT decrypted_secret
      INTO v_project_url
      FROM vault.decrypted_secrets
      WHERE name = 'project_url'
      LIMIT 1;

      SELECT COALESCE(
        (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'notify_cron_secret' LIMIT 1),
        (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'service_role_key' LIMIT 1)
      )
      INTO v_cron_secret;

      IF COALESCE(v_project_url, '') = '' OR COALESCE(v_cron_secret, '') = '' THEN
        RAISE NOTICE 'Vault secrets project_url or notify_cron_secret/service_role_key not populated; skipping HTTP call.';
        RETURN;
      END IF;

      PERFORM net.http_post(
        url := rtrim(v_project_url, '/') || '/functions/v1/notify-vaccine-dose',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-cron-secret', v_cron_secret
        ),
        body := '{}'::jsonb
      );
    END $inner$;
    $cron$
  );
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'pg_cron schedule skipped: %', SQLERRM;
END $$;

-- ----------------------------------------------------------------------------
-- 7. Live Hardening: Revoke anon on book_clinic_slot & optimize profiles RLS
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF to_regprocedure('public.book_clinic_slot(text,text,date,text,timestamptz,timestamptz,text,text,boolean)') IS NOT NULL THEN
    REVOKE ALL ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) FROM PUBLIC, anon;
    GRANT EXECUTE ON FUNCTION public.book_clinic_slot(TEXT, TEXT, DATE, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, BOOLEAN) TO authenticated;
  END IF;
END $$;

DROP POLICY IF EXISTS "Users can read own profile" ON public.profiles;
CREATE POLICY "Users can read own profile"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING ((select auth.uid()) = id);

NOTIFY pgrst, 'reload schema';

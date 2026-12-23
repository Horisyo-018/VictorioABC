-- ============================================================================
-- Victorio Animal Bite Center — Phase 4 Mobile Hardening Migration
-- Self-service RA 10173 patient account erasure RPC + Realtime publication
-- setup for patient_notifications and appointments.
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. RPC: public.delete_my_patient_account()
--    Authenticated patients can erase their own account and PII.
--    Staff accounts (admin, doctor, nurse, franchise) are blocked.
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

  IF lower(COALESCE(v_role, 'patient')) IN ('admin', 'doctor', 'nurse', 'franchise') THEN
    RETURN jsonb_build_object(
      'ok', FALSE,
      'error', 'Staff accounts must be deactivated by an administrator.'
    );
  END IF;

  -- PII-free compliance audit entry (RA 10173 right to erasure)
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

  -- Remove patient-owned application rows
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

  -- Revoke active sessions and refresh tokens before deleting auth.users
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
-- 2. Supabase Realtime Publication Setup (Idempotent)
-- ----------------------------------------------------------------------------
ALTER TABLE public.patient_notifications REPLICA IDENTITY FULL;
ALTER TABLE public.appointments REPLICA IDENTITY FULL;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    IF NOT EXISTS (
      SELECT 1
      FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'patient_notifications'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.patient_notifications;
    END IF;

    IF NOT EXISTS (
      SELECT 1
      FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'appointments'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.appointments;
    END IF;
  END IF;
END $$;

NOTIFY pgrst, 'reload schema';

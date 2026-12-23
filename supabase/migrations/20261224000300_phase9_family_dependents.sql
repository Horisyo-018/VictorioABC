-- ============================================================================
-- Victorio Animal Bite Center — Phase 9 Family & Dependent Profiles
-- 1. Progressive onboarding columns on public.patients
-- 2. public.patient_dependents table + max-5 BEFORE INSERT trigger
-- 3. public.appointments.dependent_id additive FK + FK indexes
-- 4. Single-policy-per-command RLS on public.patient_dependents
-- 5. Updated public.delete_my_patient_account() cleaning up dependents
-- 100% idempotent and safe to re-run in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Additive Columns on public.patients & public.appointments
-- ----------------------------------------------------------------------------
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS auth_provider TEXT NOT NULL DEFAULT 'email';

ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS profile_completed BOOLEAN NOT NULL DEFAULT FALSE;

-- ----------------------------------------------------------------------------
-- 2. Table: public.patient_dependents (Max 5 per Guardian Account)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.patient_dependents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  guardian_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  primary_patient_id UUID REFERENCES public.patients(id) ON DELETE CASCADE,
  dependent_uid TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  relationship TEXT NOT NULL DEFAULT 'Child'
    CHECK (relationship IN ('Child', 'Spouse', 'Parent', 'Sibling', 'Ward')),
  date_of_birth TEXT NOT NULL DEFAULT '',
  age_years INTEGER,
  sex TEXT NOT NULL DEFAULT '',
  weight_kg NUMERIC,
  blood_type TEXT NOT NULL DEFAULT '',
  allergies JSONB NOT NULL DEFAULT '[]'::jsonb,
  other_allergies_notes TEXT NOT NULL DEFAULT '',
  conditions JSONB NOT NULL DEFAULT '[]'::jsonb,
  current_medications TEXT NOT NULL DEFAULT '',
  has_prior_rabies_vaccine BOOLEAN NOT NULL DEFAULT FALSE,
  last_tetanus_shot TEXT NOT NULL DEFAULT '',
  avatar_color TEXT NOT NULL DEFAULT '#0284C7',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS dependent_id UUID REFERENCES public.patient_dependents(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_patient_dependents_guardian_user_id
  ON public.patient_dependents (guardian_user_id);

CREATE INDEX IF NOT EXISTS idx_patient_dependents_primary_patient_id
  ON public.patient_dependents (primary_patient_id);

CREATE INDEX IF NOT EXISTS idx_appointments_dependent_id
  ON public.appointments (dependent_id);

-- ----------------------------------------------------------------------------
-- 3. Max-5 Dependents Trigger (ERRCODE 23514)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.enforce_max_five_dependents()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_count INT := 0;
BEGIN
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

DROP TRIGGER IF EXISTS trg_patient_dependents_max_five ON public.patient_dependents;
CREATE TRIGGER trg_patient_dependents_max_five
  BEFORE INSERT ON public.patient_dependents
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_max_five_dependents();

-- ----------------------------------------------------------------------------
-- 4. RLS on public.patient_dependents (Single Policy Per Command)
-- ----------------------------------------------------------------------------
ALTER TABLE public.patient_dependents ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Guardians or branch staff select dependents" ON public.patient_dependents;
CREATE POLICY "Guardians or branch staff select dependents"
  ON public.patient_dependents
  FOR SELECT
  TO authenticated
  USING (
    (select auth.uid()) = guardian_user_id
    OR public.is_vabc_admin()
    OR EXISTS (
      SELECT 1
      FROM public.patients pt
      WHERE pt.id = patient_dependents.primary_patient_id
        AND public.is_branch_staff(pt.branch_id)
    )
  );

DROP POLICY IF EXISTS "Guardians insert own dependents" ON public.patient_dependents;
CREATE POLICY "Guardians insert own dependents"
  ON public.patient_dependents
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_vabc_admin()
    OR (
      (select auth.uid()) = guardian_user_id
      AND (
        primary_patient_id IS NULL
        OR EXISTS (
          SELECT 1
          FROM public.patients pt
          WHERE pt.id = patient_dependents.primary_patient_id
            AND pt.user_id = (select auth.uid())
        )
      )
    )
  );

DROP POLICY IF EXISTS "Guardians update own dependents" ON public.patient_dependents;
CREATE POLICY "Guardians update own dependents"
  ON public.patient_dependents
  FOR UPDATE
  TO authenticated
  USING ((select auth.uid()) = guardian_user_id OR public.is_vabc_admin())
  WITH CHECK ((select auth.uid()) = guardian_user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Guardians delete own dependents" ON public.patient_dependents;
CREATE POLICY "Guardians delete own dependents"
  ON public.patient_dependents
  FOR DELETE
  TO authenticated
  USING ((select auth.uid()) = guardian_user_id OR public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 5. Update public.delete_my_patient_account() to Clean Up Dependents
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

NOTIFY pgrst, 'reload schema';

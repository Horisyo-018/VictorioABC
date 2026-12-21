-- ============================================================================
-- Victorio Animal Bite Center — Mobile Patient Backend Migration
-- Idempotent additive schema + strict RLS for Patient Mobile App
-- Safe to run multiple times in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Extend public.patients for Patient Mobile EHR & QR Pass
-- ----------------------------------------------------------------------------
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS user_id UUID UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS patient_uid TEXT UNIQUE;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS email TEXT;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS barangay TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS municipality TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS date_of_birth TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS age_years INTEGER;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS sex TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS weight_kg NUMERIC(5,2);
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS blood_type TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS emergency_contact_name TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS emergency_contact_phone TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS allergies JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS other_allergies_notes TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS has_prior_rabies_vaccine BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS prior_rabies_vaccine_details TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS last_tetanus_shot TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS current_medications TEXT NOT NULL DEFAULT '';
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS conditions JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS consent_version TEXT;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS consent_accepted_at TIMESTAMPTZ;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS marketing_opt_in BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.patients
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE INDEX IF NOT EXISTS idx_patients_user_id ON public.patients (user_id);
CREATE INDEX IF NOT EXISTS idx_patients_branch_id ON public.patients (branch_id);
CREATE INDEX IF NOT EXISTS idx_clinical_cases_patient_id ON public.clinical_cases (patient_id);
CREATE INDEX IF NOT EXISTS idx_pep_doses_case_id ON public.pep_doses (case_id);

-- ----------------------------------------------------------------------------
-- 2. Cross-Branch Patient Appointments
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.appointments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  appointment_code TEXT UNIQUE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  patient_id UUID REFERENCES public.patients(id) ON DELETE SET NULL,
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  branch_code TEXT NOT NULL DEFAULT '',
  branch_name TEXT NOT NULL DEFAULT '',
  visit_type TEXT NOT NULL,
  scheduled_date TEXT NOT NULL,
  time_slot TEXT NOT NULL,
  dependent_name TEXT NOT NULL DEFAULT '',
  visit_note TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'Booked' CHECK (status IN ('Booked', 'Completed', 'Cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_appointments_user_created
  ON public.appointments (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_appointments_branch_id
  ON public.appointments (branch_id);

-- ----------------------------------------------------------------------------
-- 3. Patient Notifications & Dose Reminders
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.patient_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  channels JSONB NOT NULL DEFAULT '["Push"]'::jsonb,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  is_urgent BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_patient_notifications_user_created
  ON public.patient_notifications (user_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 4. Profiles RLS Hardening (Patient Self-Signup + Preferred Branch Update)
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Patients can insert own profile" ON public.profiles;
CREATE POLICY "Patients can insert own profile"
  ON public.profiles
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (select auth.uid()) = id
    AND role = 'patient'
    AND is_active = TRUE
  );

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
      AND is_active = (SELECT p.is_active FROM public.profiles p WHERE p.id = (select auth.uid()))
      AND (
        role = 'patient'
        OR branch_id IS NOT DISTINCT FROM (
          SELECT p.branch_id FROM public.profiles p WHERE p.id = (select auth.uid())
        )
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 5. Patient Row-Level Security Policies (Own Rows Only + Admin Full Access)
-- ----------------------------------------------------------------------------
ALTER TABLE public.patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.patient_notifications ENABLE ROW LEVEL SECURITY;

-- Patients
DROP POLICY IF EXISTS "Patients select own record" ON public.patients;
CREATE POLICY "Patients select own record"
  ON public.patients FOR SELECT TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients insert own record" ON public.patients;
CREATE POLICY "Patients insert own record"
  ON public.patients FOR INSERT TO authenticated
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients update own record" ON public.patients;
CREATE POLICY "Patients update own record"
  ON public.patients FOR UPDATE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin())
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients delete own record" ON public.patients;
CREATE POLICY "Patients delete own record"
  ON public.patients FOR DELETE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

-- Appointments
DROP POLICY IF EXISTS "Patients select own appointments" ON public.appointments;
CREATE POLICY "Patients select own appointments"
  ON public.appointments FOR SELECT TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients insert own appointments" ON public.appointments;
CREATE POLICY "Patients insert own appointments"
  ON public.appointments FOR INSERT TO authenticated
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients update own appointments" ON public.appointments;
CREATE POLICY "Patients update own appointments"
  ON public.appointments FOR UPDATE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin())
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients delete own appointments" ON public.appointments;
CREATE POLICY "Patients delete own appointments"
  ON public.appointments FOR DELETE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

-- Notifications
DROP POLICY IF EXISTS "Patients select own notifications" ON public.patient_notifications;
CREATE POLICY "Patients select own notifications"
  ON public.patient_notifications FOR SELECT TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients insert own notifications" ON public.patient_notifications;
CREATE POLICY "Patients insert own notifications"
  ON public.patient_notifications FOR INSERT TO authenticated
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients update own notifications" ON public.patient_notifications;
CREATE POLICY "Patients update own notifications"
  ON public.patient_notifications FOR UPDATE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin())
  WITH CHECK ((select auth.uid()) = user_id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Patients delete own notifications" ON public.patient_notifications;
CREATE POLICY "Patients delete own notifications"
  ON public.patient_notifications FOR DELETE TO authenticated
  USING ((select auth.uid()) = user_id OR public.is_vabc_admin());

-- Clinical Cases & PEP Doses (Read-only for owning patient)
DROP POLICY IF EXISTS "Patients read own clinical cases" ON public.clinical_cases;
CREATE POLICY "Patients read own clinical cases"
  ON public.clinical_cases FOR SELECT TO authenticated
  USING (
    public.is_vabc_admin()
    OR EXISTS (
      SELECT 1 FROM public.patients pt
      WHERE pt.id = clinical_cases.patient_id
        AND pt.user_id = (select auth.uid())
    )
  );

DROP POLICY IF EXISTS "Patients read own pep doses" ON public.pep_doses;
CREATE POLICY "Patients read own pep doses"
  ON public.pep_doses FOR SELECT TO authenticated
  USING (
    public.is_vabc_admin()
    OR EXISTS (
      SELECT 1
      FROM public.clinical_cases cc
      JOIN public.patients pt ON pt.id = cc.patient_id
      WHERE cc.id = pep_doses.case_id
        AND pt.user_id = (select auth.uid())
    )
  );

-- Reload PostgREST schema cache immediately
NOTIFY pgrst, 'reload schema';

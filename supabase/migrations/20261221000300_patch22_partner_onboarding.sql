-- ============================================================================
-- Victorio Animal Bite Center — Patch 2.2 Migration
-- Partner With Us Applications (`public.partner_applications`) +
-- `franchise` Role Support + `must_change_password` + Profile RLS Hardening
-- Safe & idempotent: can be run multiple times in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Update public.profiles with must_change_password and 'franchise' role support
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS must_change_password BOOLEAN NOT NULL DEFAULT FALSE;

-- Safely update any existing CHECK constraint on public.profiles.role to include 'franchise'
DO $$
DECLARE
  rec RECORD;
BEGIN
  FOR rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.profiles'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%role%'
  LOOP
    EXECUTE format('ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS %I', rec.conname);
  END LOOP;

  ALTER TABLE public.profiles
    ADD CONSTRAINT profiles_role_check
    CHECK (role IN ('admin', 'doctor', 'nurse', 'franchise', 'patient'));
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

-- Ensure authenticated users can SELECT and safely UPDATE their own profile row
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can read own profile" ON public.profiles;
CREATE POLICY "Users can read own profile"
  ON public.profiles
  FOR SELECT
  USING (auth.uid() = id OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Users can update own safe profile fields" ON public.profiles;
CREATE POLICY "Users can update own safe profile fields"
  ON public.profiles
  FOR UPDATE
  USING (auth.uid() = id OR public.is_vabc_admin())
  WITH CHECK (
    public.is_vabc_admin()
    OR (
      auth.uid() = id
      AND role = (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
      AND branch_id IS NOT DISTINCT FROM (SELECT p.branch_id FROM public.profiles p WHERE p.id = auth.uid())
      AND is_active = (SELECT p.is_active FROM public.profiles p WHERE p.id = auth.uid())
    )
  );

-- 2. Create public.partner_applications table
CREATE TABLE IF NOT EXISTS public.partner_applications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name TEXT NOT NULL,
  gmail TEXT NOT NULL,
  phone TEXT NOT NULL,
  partner_type TEXT NOT NULL CHECK (partner_type IN ('nurse', 'doctor', 'franchise')),
  preferred_branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  proposed_location TEXT,
  prc_license_number TEXT,
  message TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  review_notes TEXT,
  reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_partner_applications_gmail_status
  ON public.partner_applications (lower(gmail), status);

ALTER TABLE public.partner_applications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can submit partner application" ON public.partner_applications;
CREATE POLICY "Public can submit partner application"
  ON public.partner_applications
  FOR INSERT
  WITH CHECK (status = 'pending');

DROP POLICY IF EXISTS "Admin full access on partner_applications" ON public.partner_applications;
CREATE POLICY "Admin full access on partner_applications"
  ON public.partner_applications
  FOR ALL
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

-- Reload PostgREST schema cache immediately
NOTIFY pgrst, 'reload schema';

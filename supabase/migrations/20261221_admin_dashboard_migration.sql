-- ============================================================================
-- Victorio Animal Bite Center — Production Admin Dashboard Migration
-- Idempotent native PostgreSQL schema for "Victorio Clinical Operations"
-- Safe to run multiple times in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 0. Admin Role Helper for RLS
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_vabc_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  jwt_role TEXT;
  profile_role TEXT;
BEGIN
  jwt_role := COALESCE(
    auth.jwt() -> 'app_metadata' ->> 'role',
    auth.jwt() -> 'user_metadata' ->> 'role',
    ''
  );
  IF lower(jwt_role) = 'admin' THEN
    RETURN TRUE;
  END IF;

  IF to_regclass('public.profiles') IS NOT NULL AND auth.uid() IS NOT NULL THEN
    EXECUTE 'SELECT role FROM public.profiles WHERE id = $1 LIMIT 1'
      INTO profile_role
      USING auth.uid();
    IF lower(COALESCE(profile_role, '')) = 'admin' THEN
      RETURN TRUE;
    END IF;
  END IF;

  RETURN FALSE;
END;
$$;

-- ----------------------------------------------------------------------------
-- 1. Core Branches & Profiles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.branches (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  short_name TEXT,
  branch_code TEXT,
  area TEXT,
  address TEXT NOT NULL DEFAULT '',
  phone TEXT DEFAULT '',
  hours TEXT DEFAULT 'Open Daily • 8:00 AM – 5:00 PM',
  maps_query TEXT DEFAULT '',
  facebook_url TEXT DEFAULT '',
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  branch_config JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS short_name TEXT;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS branch_code TEXT;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS area TEXT;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS phone TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS hours TEXT DEFAULT 'Open Daily • 8:00 AM – 5:00 PM';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS maps_query TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS facebook_url TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS lat DOUBLE PRECISION;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS lng DOUBLE PRECISION;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS display_order INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS branch_config JSONB NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY,
  email TEXT,
  full_name TEXT,
  role TEXT NOT NULL DEFAULT 'patient',
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  prc_license_number TEXT,
  prc_expiry_date DATE,
  shift_schedule TEXT DEFAULT '8:00 AM – 5:00 PM',
  theme_preference TEXT DEFAULT 'light',
  notification_prefs JSONB DEFAULT '{}'::jsonb,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS prc_license_number TEXT;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS prc_expiry_date DATE;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS shift_schedule TEXT DEFAULT '8:00 AM – 5:00 PM';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- ----------------------------------------------------------------------------
-- 2. Clinical & Financial Operational Tables
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.patients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  full_name TEXT,
  phone TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.clinical_cases (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  patient_id UUID REFERENCES public.patients(id) ON DELETE SET NULL,
  assigned_staff_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  exposure_category TEXT DEFAULT 'II',
  service_type TEXT DEFAULT 'PEP',
  status TEXT DEFAULT 'active',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.pep_doses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  case_id UUID REFERENCES public.clinical_cases(id) ON DELETE SET NULL,
  administered_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  dose_day INTEGER NOT NULL DEFAULT 0,
  scheduled_date DATE,
  administered_at TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'scheduled',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.vaccine_inventory (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  vaccine_name TEXT NOT NULL,
  vaccine_type TEXT NOT NULL DEFAULT 'PVRV',
  lot_number TEXT NOT NULL DEFAULT 'UNSPECIFIED',
  quantity_vials INTEGER NOT NULL DEFAULT 0,
  unit_cost_php NUMERIC(12,2) NOT NULL DEFAULT 0,
  expiry_date DATE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.vaccine_inventory ADD COLUMN IF NOT EXISTS vaccine_type TEXT NOT NULL DEFAULT 'PVRV';
ALTER TABLE public.vaccine_inventory ADD COLUMN IF NOT EXISTS unit_cost_php NUMERIC(12,2) NOT NULL DEFAULT 0;
ALTER TABLE public.vaccine_inventory ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE TABLE IF NOT EXISTS public.reconstituted_vials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  vaccine_name TEXT NOT NULL DEFAULT 'PVRV',
  lot_number TEXT,
  total_doses INTEGER NOT NULL DEFAULT 5,
  doses_used INTEGER NOT NULL DEFAULT 0,
  doses_wasted INTEGER NOT NULL DEFAULT 0,
  opened_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'open'
);

CREATE TABLE IF NOT EXISTS public.cold_chain_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  temperature_c NUMERIC(5,2) NOT NULL,
  recorded_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  notes TEXT,
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.billing_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  case_id UUID REFERENCES public.clinical_cases(id) ON DELETE SET NULL,
  invoice_code TEXT,
  amount_php NUMERIC(12,2) NOT NULL DEFAULT 0,
  cost_php NUMERIC(12,2) NOT NULL DEFAULT 0,
  payment_channel TEXT NOT NULL DEFAULT 'cash',
  service_category TEXT NOT NULL DEFAULT 'pep',
  status TEXT NOT NULL DEFAULT 'paid',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.ai_triage_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  predicted_category TEXT,
  verified_category TEXT,
  overridden_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.aefi_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  case_id UUID REFERENCES public.clinical_cases(id) ON DELETE SET NULL,
  severity TEXT DEFAULT 'mild',
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.defaulter_call_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  case_id UUID REFERENCES public.clinical_cases(id) ON DELETE SET NULL,
  outcome TEXT,
  called_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.stock_transfers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  from_branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  to_branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  vaccine_name TEXT NOT NULL,
  lot_number TEXT NOT NULL DEFAULT 'FEFO-LOT',
  quantity_vials INTEGER NOT NULL CHECK (quantity_vials > 0),
  status TEXT NOT NULL DEFAULT 'in_transit' CHECK (status IN ('in_transit', 'received', 'cancelled')),
  dispatched_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  dispatched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  received_at TIMESTAMPTZ,
  notes TEXT
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE,
  actor_id UUID,
  actor_email TEXT,
  actor_name TEXT,
  action TEXT NOT NULL,
  entity_type TEXT,
  entity_id TEXT,
  summary TEXT,
  reason TEXT,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.audit_logs ADD COLUMN IF NOT EXISTS branch_id TEXT REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE public.audit_logs ADD COLUMN IF NOT EXISTS entity_type TEXT;
ALTER TABLE public.audit_logs ADD COLUMN IF NOT EXISTS entity_id TEXT;
ALTER TABLE public.audit_logs ADD COLUMN IF NOT EXISTS reason TEXT;
ALTER TABLE public.audit_logs ADD COLUMN IF NOT EXISTS metadata JSONB NOT NULL DEFAULT '{}'::jsonb;

-- ----------------------------------------------------------------------------
-- 3. CMS & Site Settings Tables
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  show_partners BOOLEAN NOT NULL DEFAULT FALSE,
  show_faq BOOLEAN NOT NULL DEFAULT FALSE,
  emergency_hotline TEXT NOT NULL DEFAULT '0945 437 8284',
  contact_email TEXT NOT NULL DEFAULT 'care@victorioabc.ph',
  announcement_banner TEXT NOT NULL DEFAULT '',
  hero_subheadline TEXT NOT NULL DEFAULT 'Immediate walk-in Anti-Rabies Vaccination (PEP & PrEP), weight-based Category III ERIG/HRIG wound infiltration, and cross-branch Digital QR Pass continuity across our 10 official clinic branches.',
  service_highlights JSONB NOT NULL DEFAULT '[
    "WHO-Aligned Anti-Rabies PEP & PrEP Vaccination",
    "Category III Weight-Based ERIG / HRIG Infiltration",
    "Tetanus Toxoid (TT) & ATS Wound Care",
    "PhilHealth Animal Bite Treatment Package (ABTP)"
  ]'::jsonb,
  branch_configs JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS show_partners BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS show_faq BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS branch_configs JSONB NOT NULL DEFAULT '{}'::jsonb;

INSERT INTO public.site_settings (id, show_partners, show_faq)
VALUES ('default', FALSE, FALSE)
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.site_partners (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  logo_url TEXT DEFAULT '',
  category TEXT NOT NULL DEFAULT 'Healthcare Partner',
  website_url TEXT DEFAULT '',
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.site_faqs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question TEXT NOT NULL,
  answer TEXT NOT NULL,
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 4. RLS Policies (Admin Full Access; Public Read Only on Active Public Tables)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'branches','profiles','patients','clinical_cases','pep_doses',
    'vaccine_inventory','reconstituted_vials','cold_chain_logs',
    'billing_transactions','ai_triage_submissions','aefi_reports',
    'defaulter_call_logs','stock_transfers','audit_logs',
    'site_settings','site_partners','site_faqs'
  ]
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', tbl);
    EXECUTE format('DROP POLICY IF EXISTS "Admin full access on %I" ON public.%I', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "Admin full access on %I" ON public.%I FOR ALL USING (public.is_vabc_admin()) WITH CHECK (public.is_vabc_admin())',
      tbl, tbl
    );
  END LOOP;
END $$;

DROP POLICY IF EXISTS "Public can read active branches" ON public.branches;
CREATE POLICY "Public can read active branches"
  ON public.branches FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Public can read site_settings" ON public.site_settings;
CREATE POLICY "Public can read site_settings"
  ON public.site_settings FOR SELECT
  USING (TRUE);

DROP POLICY IF EXISTS "Public can read active site_partners" ON public.site_partners;
CREATE POLICY "Public can read active site_partners"
  ON public.site_partners FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Public can read active site_faqs" ON public.site_faqs;
CREATE POLICY "Public can read active site_faqs"
  ON public.site_faqs FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

-- Reload PostgREST schema cache immediately
NOTIFY pgrst, 'reload schema';

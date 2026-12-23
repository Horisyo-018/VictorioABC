-- ============================================================================
-- Victorio Animal Bite Center — Phase 2.4 Migration
-- 10 Default Branches + Safe Branch Deletion + Admin Dynamic CMS Tables
-- Safe & idempotent: can be run multiple times in Supabase SQL Editor.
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
-- 1. Branches Table (Extend & Ensure 10 Official Default Branches)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.branches (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  short_name TEXT,
  area TEXT,
  address TEXT NOT NULL DEFAULT '',
  phone TEXT DEFAULT '',
  hours TEXT DEFAULT 'Open Daily • 8:00 AM – 5:00 PM',
  maps_query TEXT DEFAULT '',
  facebook_url TEXT DEFAULT '',
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  display_order INTEGER DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS short_name TEXT;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS area TEXT;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS phone TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS hours TEXT DEFAULT 'Open Daily • 8:00 AM – 5:00 PM';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS maps_query TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS facebook_url TEXT DEFAULT '';
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS lat DOUBLE PRECISION;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS lng DOUBLE PRECISION;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS display_order INTEGER DEFAULT 0;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE public.branches ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- Ensure any foreign keys referencing public.branches(id) use ON DELETE SET NULL
-- so Admin can safely delete any branch without FK crashes.
DO $$
DECLARE
  rec RECORD;
  col_nullable TEXT;
BEGIN
  FOR rec IN
    SELECT
      tc.table_schema,
      tc.table_name,
      tc.constraint_name,
      kcu.column_name
    FROM information_schema.table_constraints tc
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name
     AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage ccu
      ON ccu.constraint_name = tc.constraint_name
     AND ccu.table_schema = tc.table_schema
    WHERE tc.constraint_type = 'FOREIGN KEY'
      AND tc.table_schema = 'public'
      AND ccu.table_schema = 'public'
      AND ccu.table_name = 'branches'
      AND ccu.column_name = 'id'
  LOOP
    SELECT is_nullable INTO col_nullable
    FROM information_schema.columns
    WHERE table_schema = rec.table_schema
      AND table_name = rec.table_name
      AND column_name = rec.column_name;

    IF col_nullable = 'NO' THEN
      EXECUTE format(
        'ALTER TABLE %I.%I ALTER COLUMN %I DROP NOT NULL',
        rec.table_schema, rec.table_name, rec.column_name
      );
    END IF;

    EXECUTE format(
      'ALTER TABLE %I.%I DROP CONSTRAINT %I',
      rec.table_schema, rec.table_name, rec.constraint_name
    );

    EXECUTE format(
      'ALTER TABLE %I.%I ADD CONSTRAINT %I FOREIGN KEY (%I) REFERENCES public.branches(id) ON DELETE SET NULL ON UPDATE CASCADE',
      rec.table_schema, rec.table_name, rec.constraint_name, rec.column_name
    );
  END LOOP;
END $$;

ALTER TABLE public.branches ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read active branches" ON public.branches;
CREATE POLICY "Public can read active branches"
  ON public.branches
  FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can insert branches" ON public.branches;
CREATE POLICY "Admin can insert branches"
  ON public.branches
  FOR INSERT
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update branches" ON public.branches;
CREATE POLICY "Admin can update branches"
  ON public.branches
  FOR UPDATE
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete branches" ON public.branches;
CREATE POLICY "Admin can delete branches"
  ON public.branches
  FOR DELETE
  USING (public.is_vabc_admin());

-- Seed the 10 Official Default Branches
INSERT INTO public.branches (
  id, name, short_name, area, address, phone, hours, maps_query, facebook_url, lat, lng, display_order, is_active
)
VALUES
  (
    'baliwag',
    'Victorio ABC — Baliwag',
    'Baliwag',
    'Baliwag',
    '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
    '09933269641',
    'Open Daily • 8:00 AM – 5:00 PM',
    '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
    'https://www.facebook.com/profile.php?id=61582587141902',
    14.9556, 120.9009, 1, TRUE
  ),
  (
    'drt',
    'Victorio ABC — DRT',
    'DRT',
    'DRT',
    '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
    '09751861541',
    'Open Daily • 8:00 AM – 5:00 PM',
    '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
    'https://www.facebook.com/p/Victorio-Animal-Bite-Center-DRT-Bulacan-61580980903304/',
    14.9964, 121.0853, 2, TRUE
  ),
  (
    'sto-nino',
    'Victorio ABC — Sto. Niño',
    'Sto. Niño',
    'Sto. Niño',
    'Sto. Niño, Bulacan (Main Highway)',
    '09454378284',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Victorio Animal Bite Center Sto. Nino Bulacan',
    '',
    14.7842, 120.9854, 3, TRUE
  ),
  (
    'poblacion',
    'Victorio ABC — Poblacion',
    'Poblacion',
    'Meycauayan',
    '009 Pacheco Street, Calvario / Poblacion, Meycauayan, 3020 Bulacan',
    '09101909050',
    'Open Daily • 8:00 AM – 5:00 PM',
    '009 Pacheco Street, Calvario, Meycauayan, 3020 Bulacan',
    'https://www.facebook.com/p/VICTORIO-Animal-Bite-Center-POBLACION-MEYCAUAYAN-61572101825058/',
    14.7369, 120.9606, 4, TRUE
  ),
  (
    'sta-maria',
    'Victorio ABC — Sta. Maria',
    'Sta. Maria',
    'Sta. Maria',
    'Santa Maria Bypass Rd, Sta. Maria, Bulacan',
    '09454378284',
    'Open Daily • 8:00 AM – 5:00 PM',
    'RXF3+GR7, Santa Maria Bypass Rd, Santa Maria, Bulacan',
    'https://www.facebook.com/profile.php?id=61590283871799',
    14.8238, 120.9545, 5, TRUE
  ),
  (
    'redsoil',
    'Victorio ABC — Redsoil',
    'Redsoil',
    'Redsoil',
    'Redsoil Commercial Area, Bulacan / North Metro Manila',
    '09517734066',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Victorio Animal Bite Center Redsoil',
    '',
    14.7695, 121.0215, 6, TRUE
  ),
  (
    'mayamot',
    'Victorio ABC — Mayamot',
    'Mayamot',
    'Antipolo',
    'Marcos Highway, Barangay Mayamot, Antipolo, Rizal',
    '09453311310',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Victorio Animal Bite Center Mayamot Antipolo Rizal',
    '',
    14.6238, 121.1162, 7, TRUE
  ),
  (
    'cefels',
    'Victorio ABC — Cefels',
    'Cefels',
    'Caloocan',
    'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
    '09453311310',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
    'https://www.facebook.com/p/Victorio-Animal-Bite-Center-Cefels-Caloocan-61591528577336/',
    14.7566, 121.0445, 8, TRUE
  ),
  (
    'paso-de-blas',
    'Victorio ABC — Paso de Blas',
    'Paso de Blas',
    'Valenzuela',
    'Paso de Blas Road, Barangay Paso de Blas, Valenzuela City, Metro Manila',
    '09517734066',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Victorio Animal Bite Center Paso de Blas Valenzuela City',
    '',
    14.7069, 120.9997, 9, TRUE
  ),
  (
    'jordan-plains',
    'Victorio ABC — Jordan Plains',
    'Jordan Plains',
    'Novaliches',
    'Jordan Plains, Barangay Sta. Monica, Novaliches, Quezon City',
    '09453311310',
    'Open Daily • 8:00 AM – 5:00 PM',
    'Victorio Animal Bite Center Jordan Plains Novaliches Quezon City',
    '',
    14.7289, 121.0378, 10, TRUE
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  short_name = EXCLUDED.short_name,
  area = EXCLUDED.area,
  address = EXCLUDED.address,
  phone = EXCLUDED.phone,
  hours = EXCLUDED.hours,
  maps_query = EXCLUDED.maps_query,
  facebook_url = EXCLUDED.facebook_url,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  display_order = EXCLUDED.display_order,
  updated_at = NOW();

-- ----------------------------------------------------------------------------
-- 2. Site Partners Table (`public.site_partners`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_partners (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  logo_url TEXT DEFAULT '',
  category TEXT DEFAULT 'Healthcare Partner',
  website_url TEXT DEFAULT '',
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.site_partners ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read active site_partners" ON public.site_partners;
CREATE POLICY "Public can read active site_partners"
  ON public.site_partners
  FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can insert site_partners" ON public.site_partners;
CREATE POLICY "Admin can insert site_partners"
  ON public.site_partners
  FOR INSERT
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update site_partners" ON public.site_partners;
CREATE POLICY "Admin can update site_partners"
  ON public.site_partners
  FOR UPDATE
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete site_partners" ON public.site_partners;
CREATE POLICY "Admin can delete site_partners"
  ON public.site_partners
  FOR DELETE
  USING (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 3. Site FAQs Table (`public.site_faqs`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_faqs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question TEXT NOT NULL,
  answer TEXT NOT NULL,
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.site_faqs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read active site_faqs" ON public.site_faqs;
CREATE POLICY "Public can read active site_faqs"
  ON public.site_faqs
  FOR SELECT
  USING (is_active = TRUE OR public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can insert site_faqs" ON public.site_faqs;
CREATE POLICY "Admin can insert site_faqs"
  ON public.site_faqs
  FOR INSERT
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update site_faqs" ON public.site_faqs;
CREATE POLICY "Admin can update site_faqs"
  ON public.site_faqs
  FOR UPDATE
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete site_faqs" ON public.site_faqs;
CREATE POLICY "Admin can delete site_faqs"
  ON public.site_faqs
  FOR DELETE
  USING (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 4. Site Settings Table (`public.site_settings`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  emergency_hotline TEXT NOT NULL DEFAULT '0945 437 8284',
  contact_email TEXT NOT NULL DEFAULT 'care@victorioabc.ph',
  announcement_banner TEXT NOT NULL DEFAULT '',
  hero_subheadline TEXT NOT NULL DEFAULT 'Immediate walk-in Anti-Rabies Vaccination (PEP & PrEP), weight-based Category III ERIG/HRIG wound infiltration, and cross-branch Digital QR Pass continuity across our 10 Bulacan, Rizal, and Metro Manila clinics.',
  service_highlights JSONB NOT NULL DEFAULT '[
    "WHO-Aligned Anti-Rabies PEP & PrEP Vaccination",
    "Category III Weight-Based ERIG / HRIG Infiltration",
    "Tetanus Toxoid (TT) & ATS Wound Care",
    "PhilHealth Animal Bite Treatment Package (ABTP)"
  ]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read site_settings" ON public.site_settings;
CREATE POLICY "Public can read site_settings"
  ON public.site_settings
  FOR SELECT
  USING (TRUE);

DROP POLICY IF EXISTS "Admin can insert site_settings" ON public.site_settings;
CREATE POLICY "Admin can insert site_settings"
  ON public.site_settings
  FOR INSERT
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can update site_settings" ON public.site_settings;
CREATE POLICY "Admin can update site_settings"
  ON public.site_settings
  FOR UPDATE
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "Admin can delete site_settings" ON public.site_settings;
CREATE POLICY "Admin can delete site_settings"
  ON public.site_settings
  FOR DELETE
  USING (public.is_vabc_admin());

INSERT INTO public.site_settings (id)
VALUES ('default')
ON CONFLICT (id) DO NOTHING;

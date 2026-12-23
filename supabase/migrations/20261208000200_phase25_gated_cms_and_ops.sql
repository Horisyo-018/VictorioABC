-- ============================================================================
-- Victorio Animal Bite Center — Phase 2.5 Migration
-- Gated Partners & FAQ Visibility (Default FALSE) + Branch Operations Config
-- Safe & idempotent: can be run multiple times in Supabase SQL Editor.
-- ============================================================================

-- 1. Extend public.site_settings with gated Partners & FAQ visibility flags
ALTER TABLE public.site_settings
  ADD COLUMN IF NOT EXISTS show_partners BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.site_settings
  ADD COLUMN IF NOT EXISTS show_faq BOOLEAN NOT NULL DEFAULT FALSE;

-- Ensure existing default row starts with show_partners = FALSE and show_faq = FALSE
-- if those columns were just added or null
INSERT INTO public.site_settings (id, show_partners, show_faq)
VALUES ('default', FALSE, FALSE)
ON CONFLICT (id) DO NOTHING;

-- 2. Extend public.branches with branch_code and per-clinic branch_config JSONB
-- (stores Vaccine & Service Pricing, POS/HMO Channels, and Owner Alert Thresholds)
ALTER TABLE public.branches
  ADD COLUMN IF NOT EXISTS branch_code TEXT;

ALTER TABLE public.branches
  ADD COLUMN IF NOT EXISTS branch_config JSONB NOT NULL DEFAULT '{
    "pricing": {
      "pvrv_dose": 650,
      "erig_200iu": 1800,
      "tetanus_wash": 350,
      "day28_pep_package": 2400
    },
    "pos_channels": {
      "cash_gcash_qr": true,
      "maya_card_terminal": true,
      "hmo_billing": true,
      "philhealth_abtp": true
    },
    "alert_thresholds": {
      "low_erig_buffer": 10,
      "cold_chain_min_c": 2.0,
      "cold_chain_max_c": 8.0
    }
  }'::jsonb;

-- Backfill concise branch_code values for the 10 default branches where NULL
UPDATE public.branches
SET branch_code = CASE id
  WHEN 'baliwag' THEN 'VABC-BLW'
  WHEN 'drt' THEN 'VABC-DRT'
  WHEN 'sto-nino' THEN 'VABC-STN'
  WHEN 'poblacion' THEN 'VABC-PBL'
  WHEN 'sta-maria' THEN 'VABC-STM'
  WHEN 'redsoil' THEN 'VABC-RDS'
  WHEN 'mayamot' THEN 'VABC-MYM'
  WHEN 'cefels' THEN 'VABC-CFL'
  WHEN 'paso-de-blas' THEN 'VABC-PDB'
  WHEN 'jordan-plains' THEN 'VABC-JDP'
  ELSE upper(left(regexp_replace(id, '[^a-zA-Z0-9]', '', 'g'), 6))
END
WHERE branch_code IS NULL OR btrim(branch_code) = '';

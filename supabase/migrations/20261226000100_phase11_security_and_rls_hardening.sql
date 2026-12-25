-- ============================================================================
-- Phase 11: Security & RLS Hardening
-- Fixes: F-05, F-06, F-07, F-23, F-25, F-51, F-76
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. F-05: Harden triage_check_in to verify patient belongs to target branch
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.triage_check_in(
  p_branch_id TEXT,
  p_patient_id UUID,
  p_exposure_category TEXT DEFAULT 'Category II',
  p_service_type TEXT DEFAULT 'PEP'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_case RECORD;
BEGIN
  IF NOT public.is_branch_staff(p_branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  IF NOT (
    public.is_vabc_admin()
    OR EXISTS (
      SELECT 1
      FROM public.patients pt
      WHERE pt.id = p_patient_id
        AND pt.branch_id = p_branch_id
    )
  ) THEN
    RAISE EXCEPTION 'Forbidden: patient does not belong to target branch.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.clinical_cases (
    branch_id,
    patient_id,
    assigned_staff_id,
    exposure_category,
    service_type,
    status
  ) VALUES (
    p_branch_id,
    p_patient_id,
    (select auth.uid()),
    COALESCE(NULLIF(trim(p_exposure_category), ''), 'Category II'),
    COALESCE(NULLIF(trim(p_service_type), ''), 'PEP'),
    'active'
  )
  RETURNING * INTO v_case;

  RETURN jsonb_build_object('ok', TRUE, 'case', to_jsonb(v_case));
END;
$$;

REVOKE ALL ON FUNCTION public.triage_check_in(TEXT, UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.triage_check_in(TEXT, UUID, TEXT, TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. F-06: Harden patient_dependents UPDATE RLS WITH CHECK to mirror INSERT
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Guardians update own dependents" ON public.patient_dependents;
CREATE POLICY "Guardians update own dependents"
  ON public.patient_dependents
  FOR UPDATE
  TO authenticated
  USING ((select auth.uid()) = guardian_user_id OR public.is_vabc_admin())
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

-- ----------------------------------------------------------------------------
-- 3. F-07: Harden staff_admin_reports INSERT RLS for non-admins
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "staff_admin_reports_insert" ON public.staff_admin_reports;
CREATE POLICY "staff_admin_reports_insert"
  ON public.staff_admin_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (
    submitted_by = (SELECT auth.uid())
    AND (
      public.is_vabc_admin()
      OR (
        public.is_branch_staff(branch_id)
        AND status = 'pending'
        AND reviewed_by IS NULL
        AND reviewed_at IS NULL
        AND admin_response IS NULL
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 4. F-23: Harden update_my_staff_profile so must_change_password cannot be
--          cleared to FALSE via RPC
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
  v_updated public.profiles;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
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
-- 5. F-25: Harden administer_pep_dose with row lock, vial expiry/capacity
--          checks, duplicate-administration guard, and notes persistence
-- ----------------------------------------------------------------------------
ALTER TABLE public.pep_doses ADD COLUMN IF NOT EXISTS notes TEXT;

CREATE OR REPLACE FUNCTION public.administer_pep_dose(
  p_dose_id UUID,
  p_vial_id UUID DEFAULT NULL,
  p_notes TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_dose RECORD;
  v_updated RECORD;
BEGIN
  SELECT * INTO v_dose
  FROM public.pep_doses
  WHERE id = p_dose_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'PEP dose not found.');
  END IF;

  IF NOT public.is_branch_staff(v_dose.branch_id) THEN
    RAISE EXCEPTION 'Forbidden: branch staff access required.' USING ERRCODE = '42501';
  END IF;

  IF v_dose.status = 'administered' OR v_dose.administered_at IS NOT NULL THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'PEP dose has already been administered.');
  END IF;

  IF p_vial_id IS NOT NULL THEN
    UPDATE public.reconstituted_vials
    SET
      doses_used = doses_used + 1,
      status = CASE
        WHEN doses_used + 1 >= total_doses THEN 'depleted'
        ELSE status
      END
    WHERE id = p_vial_id
      AND branch_id = v_dose.branch_id
      AND status = 'open'
      AND expires_at > NOW()
      AND doses_used < total_doses;

    IF NOT FOUND THEN
      RETURN jsonb_build_object('ok', FALSE, 'error', 'Selected vial is unavailable, expired, or depleted.');
    END IF;
  END IF;

  UPDATE public.pep_doses
  SET
    status = 'administered',
    administered_at = NOW(),
    administered_by = (SELECT auth.uid()),
    notes = NULLIF(btrim(COALESCE(p_notes, '')), '')
  WHERE id = p_dose_id
  RETURNING * INTO v_updated;

  RETURN jsonb_build_object('ok', TRUE, 'dose', to_jsonb(v_updated));
END;
$$;

REVOKE ALL ON FUNCTION public.administer_pep_dose(UUID, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.administer_pep_dose(UUID, UUID, TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 6. F-51: Restrict direct audit_logs INSERT to admins only
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Staff insert audit_logs" ON public.audit_logs;
DROP POLICY IF EXISTS "Admins insert audit_logs" ON public.audit_logs;
CREATE POLICY "Admins insert audit_logs"
  ON public.audit_logs FOR INSERT TO authenticated
  WITH CHECK (public.is_vabc_admin());

-- ----------------------------------------------------------------------------
-- 7. F-76: Atomic transfer_vaccine_stock RPC (service_role only)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.transfer_vaccine_stock(
  p_from_branch_id TEXT,
  p_to_branch_id TEXT,
  p_vaccine_name TEXT,
  p_lot_number TEXT,
  p_quantity_vials INT,
  p_dispatched_by UUID,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_src RECORD;
  v_dst RECORD;
  v_transfer RECORD;
  v_lot_clean TEXT := NULLIF(btrim(COALESCE(p_lot_number, '')), '');
  v_name_clean TEXT := COALESCE(NULLIF(btrim(p_vaccine_name), ''), '');
BEGIN
  IF p_from_branch_id IS NULL OR p_to_branch_id IS NULL
     OR btrim(p_from_branch_id) = '' OR btrim(p_to_branch_id) = '' THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Source and destination branches are required.');
  END IF;

  IF p_from_branch_id = p_to_branch_id THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Source and destination branches must be different.');
  END IF;

  IF p_quantity_vials IS NULL OR p_quantity_vials <= 0 THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Quantity must be greater than zero.');
  END IF;

  IF v_lot_clean IS NOT NULL THEN
    SELECT * INTO v_src
    FROM public.vaccine_inventory
    WHERE branch_id = p_from_branch_id
      AND lot_number = v_lot_clean
      AND quantity_vials >= p_quantity_vials
    ORDER BY expiry_date ASC NULLS LAST
    LIMIT 1
    FOR UPDATE;
  ELSE
    SELECT * INTO v_src
    FROM public.vaccine_inventory
    WHERE branch_id = p_from_branch_id
      AND vaccine_name ILIKE '%' || v_name_clean || '%'
      AND quantity_vials >= p_quantity_vials
    ORDER BY expiry_date ASC NULLS LAST
    LIMIT 1
    FOR UPDATE;
  END IF;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', FALSE, 'error', 'Insufficient source vaccine stock for transfer.');
  END IF;

  UPDATE public.vaccine_inventory
  SET
    quantity_vials = quantity_vials - p_quantity_vials,
    updated_at = NOW()
  WHERE id = v_src.id;

  SELECT * INTO v_dst
  FROM public.vaccine_inventory
  WHERE branch_id = p_to_branch_id
    AND vaccine_name = v_src.vaccine_name
    AND lot_number = v_src.lot_number
  LIMIT 1
  FOR UPDATE;

  IF FOUND THEN
    UPDATE public.vaccine_inventory
    SET
      quantity_vials = quantity_vials + p_quantity_vials,
      updated_at = NOW()
    WHERE id = v_dst.id;
  ELSE
    INSERT INTO public.vaccine_inventory (
      branch_id,
      vaccine_name,
      vaccine_type,
      lot_number,
      quantity_vials,
      unit_cost_php,
      expiry_date
    ) VALUES (
      p_to_branch_id,
      v_src.vaccine_name,
      v_src.vaccine_type,
      v_src.lot_number,
      p_quantity_vials,
      v_src.unit_cost_php,
      v_src.expiry_date
    );
  END IF;

  INSERT INTO public.stock_transfers (
    from_branch_id,
    to_branch_id,
    vaccine_name,
    lot_number,
    quantity_vials,
    status,
    dispatched_by,
    notes
  ) VALUES (
    p_from_branch_id,
    p_to_branch_id,
    v_src.vaccine_name,
    v_src.lot_number,
    p_quantity_vials,
    'in_transit',
    p_dispatched_by,
    NULLIF(btrim(COALESCE(p_notes, '')), '')
  )
  RETURNING * INTO v_transfer;

  RETURN jsonb_build_object(
    'ok', TRUE,
    'transfer', to_jsonb(v_transfer),
    'source_lot', jsonb_build_object(
      'vaccine_name', v_src.vaccine_name,
      'lot_number', v_src.lot_number
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.transfer_vaccine_stock(TEXT, TEXT, TEXT, TEXT, INT, UUID, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.transfer_vaccine_stock(TEXT, TEXT, TEXT, TEXT, INT, UUID, TEXT) TO service_role;

NOTIFY pgrst, 'reload schema';

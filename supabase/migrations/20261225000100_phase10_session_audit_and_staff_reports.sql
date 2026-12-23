-- ============================================================================
-- Victorio Animal Bite Center — Phase 10 Production Migration
-- 1. Profile customization fields (contact_number, avatar_color, table_density)
-- 2. Tamper-resistant Staff Login / Logout Audit RPC (log_staff_session_event)
-- 3. Self-service hardened Staff Profile RPC (update_my_staff_profile)
-- 4. Staff-to-Admin Operational Reports Table (public.staff_admin_reports)
--    with advisor-safe RLS, FK indexes, and automatic audit logging
-- 100% idempotent and supabase db lint clean.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Extend public.profiles with Personal Settings & Profile Fields
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS contact_number TEXT;

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS avatar_color TEXT NOT NULL DEFAULT '#118AB2';

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS table_density TEXT NOT NULL DEFAULT 'comfortable';

-- ----------------------------------------------------------------------------
-- 2. Staff Login / Logout Session Audit RPC (Append-Only into public.audit_logs)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.log_staff_session_event(
  p_event_type TEXT,
  p_metadata JSONB DEFAULT '{}'::jsonb
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID := (SELECT auth.uid());
  v_profile RECORD;
  v_event TEXT := upper(btrim(COALESCE(p_event_type, '')));
  v_log_id UUID;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF v_event NOT IN ('STAFF_LOGIN', 'STAFF_LOGOUT') THEN
    RAISE EXCEPTION 'Invalid session event type: %', v_event USING ERRCODE = '22023';
  END IF;

  SELECT id, email, full_name, role, branch_id, is_active
  INTO v_profile
  FROM public.profiles
  WHERE id = v_uid
  LIMIT 1;

  IF NOT FOUND OR v_profile.is_active IS NOT TRUE THEN
    RAISE EXCEPTION 'Active staff profile required' USING ERRCODE = '42501';
  END IF;

  IF lower(COALESCE(v_profile.role, '')) NOT IN ('admin', 'doctor', 'nurse', 'franchise') THEN
    RAISE EXCEPTION 'Staff role required' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.audit_logs (
    branch_id,
    actor_id,
    actor_email,
    actor_name,
    action,
    entity_type,
    entity_id,
    summary,
    reason,
    metadata
  )
  VALUES (
    v_profile.branch_id,
    v_profile.id,
    v_profile.email,
    COALESCE(v_profile.full_name, v_profile.email, 'Staff'),
    v_event,
    'staff_session',
    v_profile.id::text,
    CASE
      WHEN v_event = 'STAFF_LOGIN'
        THEN COALESCE(v_profile.full_name, v_profile.email, 'Staff') || ' signed in (' || v_profile.role || ')'
      ELSE COALESCE(v_profile.full_name, v_profile.email, 'Staff') || ' signed out (' || v_profile.role || ')'
    END,
    CASE
      WHEN v_event = 'STAFF_LOGIN' THEN 'Staff portal sign-in'
      ELSE 'Staff portal sign-out'
    END,
    COALESCE(p_metadata, '{}'::jsonb) || jsonb_build_object(
      'role', v_profile.role,
      'branch_id', v_profile.branch_id
    )
  )
  RETURNING id INTO v_log_id;

  RETURN v_log_id;
END;
$$;

REVOKE ALL ON FUNCTION public.log_staff_session_event(TEXT, JSONB) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.log_staff_session_event(TEXT, JSONB) TO authenticated;

-- ----------------------------------------------------------------------------
-- 3. Self-Service Hardened Staff Profile Update RPC
--    (Never allows non-admins to modify role, branch_id, or is_active)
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
    must_change_password = COALESCE(p_must_change_password, must_change_password),
    updated_at = NOW()
  WHERE id = v_uid
  RETURNING * INTO v_updated;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found' USING ERRCODE = 'P0002';
  END IF;

  RETURN to_jsonb(v_updated);
END;
$$;

REVOKE ALL ON FUNCTION public.update_my_staff_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT, TEXT, JSONB, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_my_staff_profile(TEXT, TEXT, TEXT, TEXT, DATE, TEXT, TEXT, JSONB, BOOLEAN) TO authenticated;

-- ----------------------------------------------------------------------------
-- 4. Staff-to-Admin Operational Reports Table (`public.staff_admin_reports`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.staff_admin_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id TEXT NOT NULL REFERENCES public.branches(id) ON DELETE CASCADE ON UPDATE CASCADE,
  submitted_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  report_type TEXT NOT NULL CHECK (
    report_type IN (
      'shift_summary',
      'restock_request',
      'cold_chain_incident',
      'clinical_escalation',
      'general_notice'
    )
  ),
  priority TEXT NOT NULL DEFAULT 'normal' CHECK (priority IN ('low', 'normal', 'high', 'urgent')),
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'resolved')),
  admin_response TEXT,
  reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_staff_admin_reports_branch_id
  ON public.staff_admin_reports (branch_id);
CREATE INDEX IF NOT EXISTS idx_staff_admin_reports_submitted_by
  ON public.staff_admin_reports (submitted_by);
CREATE INDEX IF NOT EXISTS idx_staff_admin_reports_reviewed_by
  ON public.staff_admin_reports (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_staff_admin_reports_status_created
  ON public.staff_admin_reports (status, created_at DESC);

ALTER TABLE public.staff_admin_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "staff_admin_reports_select" ON public.staff_admin_reports;
CREATE POLICY "staff_admin_reports_select"
  ON public.staff_admin_reports
  FOR SELECT
  TO authenticated
  USING (
    public.is_vabc_admin()
    OR public.is_branch_staff(branch_id)
  );

DROP POLICY IF EXISTS "staff_admin_reports_insert" ON public.staff_admin_reports;
CREATE POLICY "staff_admin_reports_insert"
  ON public.staff_admin_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (
    submitted_by = (SELECT auth.uid())
    AND (
      public.is_vabc_admin()
      OR public.is_branch_staff(branch_id)
    )
  );

DROP POLICY IF EXISTS "staff_admin_reports_update" ON public.staff_admin_reports;
CREATE POLICY "staff_admin_reports_update"
  ON public.staff_admin_reports
  FOR UPDATE
  TO authenticated
  USING (public.is_vabc_admin())
  WITH CHECK (public.is_vabc_admin());

DROP POLICY IF EXISTS "staff_admin_reports_delete" ON public.staff_admin_reports;
CREATE POLICY "staff_admin_reports_delete"
  ON public.staff_admin_reports
  FOR DELETE
  TO authenticated
  USING (public.is_vabc_admin());

-- Automatic Audit Logging Trigger for Staff-to-Admin Reports
CREATE OR REPLACE FUNCTION public.trg_audit_staff_admin_report()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor RECORD;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT id, email, full_name INTO v_actor
    FROM public.profiles
    WHERE id = NEW.submitted_by
    LIMIT 1;

    INSERT INTO public.audit_logs (
      branch_id, actor_id, actor_email, actor_name,
      action, entity_type, entity_id, summary, reason, metadata
    )
    VALUES (
      NEW.branch_id,
      NEW.submitted_by,
      v_actor.email,
      COALESCE(v_actor.full_name, v_actor.email, 'Staff'),
      'STAFF_REPORT_SUBMITTED',
      'staff_admin_reports',
      NEW.id::text,
      'Submitted ' || NEW.report_type || ' report: ' || NEW.title,
      NEW.message,
      jsonb_build_object('priority', NEW.priority, 'report_type', NEW.report_type)
    );
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' AND (OLD.status IS DISTINCT FROM NEW.status OR OLD.admin_response IS DISTINCT FROM NEW.admin_response) THEN
    SELECT id, email, full_name INTO v_actor
    FROM public.profiles
    WHERE id = COALESCE(NEW.reviewed_by, (SELECT auth.uid()))
    LIMIT 1;

    INSERT INTO public.audit_logs (
      branch_id, actor_id, actor_email, actor_name,
      action, entity_type, entity_id, summary, reason, metadata
    )
    VALUES (
      NEW.branch_id,
      COALESCE(NEW.reviewed_by, (SELECT auth.uid())),
      v_actor.email,
      COALESCE(v_actor.full_name, v_actor.email, 'Admin'),
      'STAFF_REPORT_REVIEWED',
      'staff_admin_reports',
      NEW.id::text,
      'Marked staff report "' || NEW.title || '" as ' || NEW.status,
      COALESCE(NEW.admin_response, 'Reviewed by Administration'),
      jsonb_build_object('status', NEW.status, 'report_type', NEW.report_type)
    );
    RETURN NEW;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_staff_admin_reports_audit ON public.staff_admin_reports;
CREATE TRIGGER trg_staff_admin_reports_audit
  AFTER INSERT OR UPDATE ON public.staff_admin_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_audit_staff_admin_report();

NOTIFY pgrst, 'reload schema';

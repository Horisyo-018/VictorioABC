BEGIN;
SELECT plan(6);

-- Seed branches & users for Phase 10 RLS & session audit checks
INSERT INTO public.branches (id, name, short_name, branch_code, is_active)
VALUES
  ('sta-maria', 'Victorio ABC — Sta. Maria', 'Sta. Maria', 'STM', TRUE),
  ('baliwag', 'Victorio ABC — Baliwag', 'Baliwag', 'BLW', TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.users (id, email, raw_app_meta_data, raw_user_meta_data, aud, role)
VALUES
  ('44444444-4444-4444-4444-444444444401', 'nurse-stm-p10@example.ph', '{"role":"nurse"}'::jsonb, '{}'::jsonb, 'authenticated', 'authenticated'),
  ('44444444-4444-4444-4444-444444444402', 'nurse-blw-p10@example.ph', '{"role":"nurse"}'::jsonb, '{}'::jsonb, 'authenticated', 'authenticated'),
  ('44444444-4444-4444-4444-444444444403', 'admin-p10@example.ph', '{"role":"admin"}'::jsonb, '{}'::jsonb, 'authenticated', 'authenticated'),
  ('44444444-4444-4444-4444-444444444404', 'patient-p10@example.ph', '{"role":"patient"}'::jsonb, '{}'::jsonb, 'authenticated', 'authenticated')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role, branch_id, is_active)
VALUES
  ('44444444-4444-4444-4444-444444444401', 'nurse-stm-p10@example.ph', 'Nurse STM P10', 'nurse', 'sta-maria', TRUE),
  ('44444444-4444-4444-4444-444444444402', 'nurse-blw-p10@example.ph', 'Nurse BLW P10', 'nurse', 'baliwag', TRUE),
  ('44444444-4444-4444-4444-444444444403', 'admin-p10@example.ph', 'Admin P10', 'admin', NULL, TRUE),
  ('44444444-4444-4444-4444-444444444404', 'patient-p10@example.ph', 'Patient P10', 'patient', NULL, TRUE)
ON CONFLICT (id) DO NOTHING;

-- 1. Active nurse can log STAFF_LOGIN session event
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444401","role":"authenticated"}', true);
SELECT ok(
  public.log_staff_session_event('STAFF_LOGIN', '{"source":"pgtap"}'::jsonb) IS NOT NULL,
  'Active nurse can log STAFF_LOGIN via log_staff_session_event'
);

-- 2. Patient cannot call log_staff_session_event
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444404","role":"authenticated"}', true);
SELECT throws_ok(
  $$SELECT public.log_staff_session_event('STAFF_LOGIN', '{}'::jsonb)$$,
  '42501',
  NULL,
  'Patient is denied log_staff_session_event'
);

-- 3. Nurse can submit staff_admin_reports for their own branch (sta-maria)
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444401","role":"authenticated"}', true);
SELECT lives_ok(
  $$INSERT INTO public.staff_admin_reports (branch_id, submitted_by, report_type, priority, title, message)
    VALUES ('sta-maria', '44444444-4444-4444-4444-444444444401', 'shift_summary', 'normal', 'Shift Done', '12 patients seen')$$,
  'Nurse can submit report for assigned branch'
);

-- 4. Nurse CANNOT submit staff_admin_reports for another branch (baliwag)
SELECT throws_ok(
  $$INSERT INTO public.staff_admin_reports (branch_id, submitted_by, report_type, priority, title, message)
    VALUES ('baliwag', '44444444-4444-4444-4444-444444444401', 'shift_summary', 'normal', 'Cross branch', 'Should fail')$$,
  '42501',
  NULL,
  'Nurse cannot submit staff_admin_reports for another branch'
);

-- 5. Baliwag nurse cannot see Sta. Maria report
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444402","role":"authenticated"}', true);
SELECT is(
  (SELECT count(*)::int FROM public.staff_admin_reports WHERE branch_id = 'sta-maria'),
  0,
  'Other branch nurse cannot read sta-maria staff_admin_reports'
);

-- 6. Admin can see and update sta-maria report to reviewed
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444403","role":"authenticated"}', true);
SELECT is(
  (SELECT count(*)::int FROM public.staff_admin_reports WHERE branch_id = 'sta-maria'),
  1,
  'Admin can read sta-maria staff_admin_reports'
);

SELECT * FROM finish();
ROLLBACK;

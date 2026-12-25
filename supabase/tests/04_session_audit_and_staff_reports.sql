BEGIN;
SELECT plan(18);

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

INSERT INTO public.profiles (id, email, full_name, role, branch_id, is_active, must_change_password)
VALUES
  ('44444444-4444-4444-4444-444444444401', 'nurse-stm-p10@example.ph', 'Nurse STM P10', 'nurse', 'sta-maria', TRUE, TRUE),
  ('44444444-4444-4444-4444-444444444402', 'nurse-blw-p10@example.ph', 'Nurse BLW P10', 'nurse', 'baliwag', TRUE, FALSE),
  ('44444444-4444-4444-4444-444444444403', 'admin-p10@example.ph', 'Admin P10', 'admin', NULL, TRUE, FALSE),
  ('44444444-4444-4444-4444-444444444404', 'patient-p10@example.ph', 'Patient P10', 'patient', NULL, TRUE, FALSE)
ON CONFLICT (id) DO UPDATE SET must_change_password = EXCLUDED.must_change_password;

-- Seed Phase 11 hardening test fixtures
INSERT INTO public.patients (id, user_id, branch_id, full_name)
VALUES
  ('55555555-5555-5555-5555-555555555501', NULL, 'baliwag', 'Baliwag Patient P11'),
  ('55555555-5555-5555-5555-555555555502', '44444444-4444-4444-4444-444444444404', 'sta-maria', 'Sta Maria Patient P11'),
  ('55555555-5555-5555-5555-555555555503', '44444444-4444-4444-4444-444444444403', 'sta-maria', 'Other Patient P11')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.patient_dependents (id, guardian_user_id, primary_patient_id, dependent_uid, full_name, relationship)
VALUES
  ('55555555-5555-5555-5555-555555555511', '44444444-4444-4444-4444-444444444404', '55555555-5555-5555-5555-555555555502', 'DEP-P11-01', 'Child P11', 'Child')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.clinical_cases (id, branch_id, patient_id, exposure_category, service_type, status)
VALUES
  ('55555555-5555-5555-5555-555555555521', 'sta-maria', '55555555-5555-5555-5555-555555555502', 'Category II', 'PEP', 'active')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.pep_doses (id, branch_id, case_id, dose_day, status)
VALUES
  ('55555555-5555-5555-5555-555555555531', 'sta-maria', '55555555-5555-5555-5555-555555555521', 0, 'scheduled')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.reconstituted_vials (id, branch_id, vaccine_name, lot_number, total_doses, doses_used, expires_at, status)
VALUES
  ('55555555-5555-5555-5555-555555555541', 'sta-maria', 'PVRV', 'LOT-EXP-P11', 5, 0, NOW() - INTERVAL '1 hour', 'open'),
  ('55555555-5555-5555-5555-555555555542', 'sta-maria', 'PVRV', 'LOT-OK-P11', 5, 0, NOW() + INTERVAL '4 hours', 'open')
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

-- 7. F-05: Cross-branch triage_check_in rejected for sta-maria nurse on baliwag patient
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444401","role":"authenticated"}', true);
SELECT throws_ok(
  $$SELECT public.triage_check_in('sta-maria', '55555555-5555-5555-5555-555555555501', 'Category II', 'PEP')$$,
  '42501',
  NULL,
  'F-05: triage_check_in rejects patient from another branch'
);

-- 8. F-06: patient_dependents UPDATE cross-patient primary_patient_id rejected
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444404","role":"authenticated"}', true);
SELECT throws_ok(
  $$UPDATE public.patient_dependents SET primary_patient_id = '55555555-5555-5555-5555-555555555503' WHERE id = '55555555-5555-5555-5555-555555555511'$$,
  '42501',
  NULL,
  'F-06: Guardian cannot reassign dependent primary_patient_id to another user''s patient'
);

-- 9. F-07: staff_admin_reports INSERT with status = 'resolved' rejected for non-admin
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444401","role":"authenticated"}', true);
SELECT throws_ok(
  $$INSERT INTO public.staff_admin_reports (branch_id, submitted_by, report_type, priority, title, message, status)
    VALUES ('sta-maria', '44444444-4444-4444-4444-444444444401', 'shift_summary', 'normal', 'Forged Status', 'Should fail', 'resolved')$$,
  '42501',
  NULL,
  'F-07: Non-admin cannot insert staff_admin_reports with status resolved'
);

-- 10. F-23: update_my_staff_profile cannot clear must_change_password to FALSE
SELECT is(
  (public.update_my_staff_profile(p_must_change_password => FALSE)->>'must_change_password')::boolean,
  TRUE,
  'F-23: update_my_staff_profile cannot clear must_change_password to FALSE'
);

-- 11. F-25a: administer_pep_dose rejects expired vial
SELECT is(
  (public.administer_pep_dose('55555555-5555-5555-5555-555555555531', '55555555-5555-5555-5555-555555555541', 'Should fail')->>'ok')::boolean,
  FALSE,
  'F-25: administer_pep_dose rejects expired vial'
);

-- 12. F-25b: administer_pep_dose succeeds with valid open vial and persists notes
SELECT is(
  (public.administer_pep_dose('55555555-5555-5555-5555-555555555531', '55555555-5555-5555-5555-555555555542', '  Left deltoid  ')->'dose'->>'notes'),
  'Left deltoid',
  'F-25: administer_pep_dose persists trimmed notes on valid vial'
);

-- 13. F-25c: administer_pep_dose rejects duplicate administration
SELECT is(
  (public.administer_pep_dose('55555555-5555-5555-5555-555555555531', '55555555-5555-5555-5555-555555555542', 'Duplicate')->>'ok')::boolean,
  FALSE,
  'F-25: administer_pep_dose rejects duplicate administration'
);

-- 14. F-51: Direct staff INSERT into audit_logs is rejected
SELECT throws_ok(
  $$INSERT INTO public.audit_logs (branch_id, action, summary)
    VALUES ('sta-maria', 'FORGED_EVENT', 'Direct staff insert must fail')$$,
  '42501',
  NULL,
  'F-51: Direct staff INSERT into audit_logs is rejected'
);

-- 15. F-58: Patient calling update_my_staff_profile is rejected (42501)
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444404","role":"authenticated"}', true);
SELECT throws_ok(
  $$SELECT public.update_my_staff_profile(p_full_name => 'Forged Staff')$$,
  '42501',
  NULL,
  'F-58: Patient calling update_my_staff_profile is rejected'
);

-- 16. F-58: update_my_profile_preferences('neon', NULL) returns ok = false
SELECT is(
  (public.update_my_profile_preferences('neon', NULL)->>'ok')::boolean,
  FALSE,
  'F-58: update_my_profile_preferences rejects invalid theme neon'
);

-- 17. F-58: Admin updating staff_admin_reports bumps updated_at via trigger
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444403","role":"authenticated"}', true);
SELECT ok(
  (
    WITH updated AS (
      UPDATE public.staff_admin_reports
      SET status = 'reviewed',
          updated_at = '2020-01-01T00:00:00Z'::timestamptz
      WHERE branch_id = 'sta-maria'
        AND title = 'Shift Done'
      RETURNING updated_at
    )
    SELECT bool_and(updated_at > '2020-01-01T00:00:00Z'::timestamptz) FROM updated
  ),
  'F-58: Admin updating staff_admin_reports bumps updated_at via trigger'
);

-- 18. F-58: book_clinic_slot rejects p_dependent_id owned by another user (ok = false)
SELECT is(
  (public.book_clinic_slot(
    'sta-maria',
    'PEP',
    ((now() AT TIME ZONE 'Asia/Manila')::date + 1),
    '08:30 AM',
    ((((now() AT TIME ZONE 'Asia/Manila')::date + 1)::timestamp + TIME '08:30') AT TIME ZONE 'Asia/Manila'),
    ((((now() AT TIME ZONE 'Asia/Manila')::date + 1)::timestamp + TIME '09:00') AT TIME ZONE 'Asia/Manila'),
    'Child P11',
    'Cross-user dependent test',
    FALSE,
    '55555555-5555-5555-5555-555555555511'::uuid
  )->>'ok')::boolean,
  FALSE,
  'F-58: book_clinic_slot rejects p_dependent_id owned by another user'
);

SELECT * FROM finish();
ROLLBACK;

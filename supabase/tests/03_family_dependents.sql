BEGIN;
SELECT plan(5);

INSERT INTO public.branches (id, name, short_name, branch_code, is_active)
VALUES ('santa-maria', 'Santa Maria Main', 'Santa Maria', 'SM', TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.users (id, email, raw_app_meta_data, aud, role)
VALUES
  ('44444444-4444-4444-4444-444444444441', 'guardian-a@example.ph', '{"role":"patient"}'::jsonb, 'authenticated', 'authenticated'),
  ('44444444-4444-4444-4444-444444444442', 'guardian-b@example.ph', '{"role":"patient"}'::jsonb, 'authenticated', 'authenticated')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role, is_active)
VALUES
  ('44444444-4444-4444-4444-444444444441', 'guardian-a@example.ph', 'Guardian A', 'patient', TRUE),
  ('44444444-4444-4444-4444-444444444442', 'guardian-b@example.ph', 'Guardian B', 'patient', TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.patients (id, user_id, branch_id, full_name)
VALUES
  ('dddd4444-4444-4444-4444-444444444441', '44444444-4444-4444-4444-444444444441', 'santa-maria', 'Guardian A'),
  ('dddd4444-4444-4444-4444-444444444442', '44444444-4444-4444-4444-444444444442', 'santa-maria', 'Guardian B')
ON CONFLICT (id) DO NOTHING;

-- Switch to Guardian A
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444441","role":"authenticated","app_metadata":{"role":"patient"}}', TRUE);

INSERT INTO public.patient_dependents (guardian_user_id, primary_patient_id, dependent_uid, full_name, relationship)
VALUES
  ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-01', 'Child One', 'Child'),
  ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-02', 'Child Two', 'Child'),
  ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-03', 'Child Three', 'Child'),
  ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-04', 'Spouse Four', 'Spouse'),
  ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-05', 'Parent Five', 'Parent');

-- 1. Creating 5 dependents succeeds
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patient_dependents WHERE guardian_user_id = '44444444-4444-4444-4444-444444444441'),
  5,
  'Guardian can create up to 5 dependent profiles'
);

-- 2. 6th dependent fails with ERRCODE 23514
SELECT throws_ok(
  $$INSERT INTO public.patient_dependents (guardian_user_id, primary_patient_id, dependent_uid, full_name, relationship)
    VALUES ('44444444-4444-4444-4444-444444444441', 'dddd4444-4444-4444-4444-444444444441', 'DEP-TEST-06', 'Sixth Dependent', 'Ward')$$,
  '23514',
  NULL,
  '6th dependent profile must be rejected with ERRCODE 23514'
);

-- 3. Cross-guardian SELECT returns 0 rows
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444442","role":"authenticated","app_metadata":{"role":"patient"}}', TRUE);
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patient_dependents WHERE guardian_user_id = '44444444-4444-4444-4444-444444444441'),
  0,
  'Cross-guardian SELECT on patient_dependents must return 0 rows'
);

-- 4-5. delete_my_patient_account() succeeds and cleans up Guardian A dependents
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444441","role":"authenticated","app_metadata":{"role":"patient"}}', TRUE);
SELECT is(
  (public.delete_my_patient_account()->>'ok')::boolean,
  TRUE,
  'delete_my_patient_account() succeeds for Guardian A'
);

RESET ROLE;
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patient_dependents WHERE guardian_user_id = '44444444-4444-4444-4444-444444444441'),
  0,
  'delete_my_patient_account() removes all guardian dependent rows'
);

SELECT * FROM finish();
ROLLBACK;

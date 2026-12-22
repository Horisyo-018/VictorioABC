BEGIN;
SELECT plan(8);

-- Seed two branches
INSERT INTO public.branches (id, name, short_name, branch_code, is_active)
VALUES
  ('santa-maria', 'Santa Maria Main', 'Santa Maria', 'SM', TRUE),
  ('baliwag', 'Baliwag Branch', 'Baliwag', 'BW', TRUE)
ON CONFLICT (id) DO NOTHING;

-- Seed auth users: Nurse (santa-maria), Doctor (santa-maria), Admin
INSERT INTO auth.users (id, email, raw_app_meta_data, aud, role)
VALUES
  ('33333333-3333-3333-3333-333333333331', 'nurse-sm@example.ph', '{"role":"nurse"}'::jsonb, 'authenticated', 'authenticated'),
  ('33333333-3333-3333-3333-333333333332', 'doctor-sm@example.ph', '{"role":"doctor"}'::jsonb, 'authenticated', 'authenticated'),
  ('33333333-3333-3333-3333-333333333333', 'admin@example.ph', '{"role":"admin"}'::jsonb, 'authenticated', 'authenticated')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role, branch_id, is_active)
VALUES
  ('33333333-3333-3333-3333-333333333331', 'nurse-sm@example.ph', 'Nurse SM', 'nurse', 'santa-maria', TRUE),
  ('33333333-3333-3333-3333-333333333332', 'doctor-sm@example.ph', 'Doctor SM', 'doctor', 'santa-maria', TRUE),
  ('33333333-3333-3333-3333-333333333333', 'admin@example.ph', 'Admin', 'admin', NULL, TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.patients (id, branch_id, full_name)
VALUES
  ('cccc1111-1111-1111-1111-111111111111', 'santa-maria', 'SM Patient'),
  ('cccc2222-2222-2222-2222-222222222222', 'baliwag', 'BW Patient')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.clinical_cases (id, branch_id, patient_id, exposure_category, service_type, status)
VALUES
  ('dddd1111-1111-1111-1111-111111111111', 'santa-maria', 'cccc1111-1111-1111-1111-111111111111', 'Category II', 'PEP', 'pending_doctor'),
  ('dddd2222-2222-2222-2222-222222222222', 'baliwag', 'cccc2222-2222-2222-2222-222222222222', 'Category II', 'PEP', 'pending_doctor')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.ai_triage_submissions (id, branch_id, predicted_category, status)
VALUES ('eeee1111-1111-1111-1111-111111111111', 'santa-maria', 'Category II', 'pending')
ON CONFLICT (id) DO NOTHING;

-- Switch to Santa Maria Nurse
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333331","role":"authenticated","app_metadata":{"role":"nurse"}}', TRUE);

-- 1. Nurse sees own branch patient
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patients WHERE branch_id = 'santa-maria'),
  1,
  'Santa Maria nurse can read santa-maria patients'
);

-- 2. Nurse sees 0 rows in baliwag
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patients WHERE branch_id = 'baliwag'),
  0,
  'Santa Maria nurse sees 0 rows in baliwag patients'
);

-- 3. Nurse fails get_branch_dashboard_summary('baliwag')
SELECT throws_ok(
  $$SELECT public.get_branch_dashboard_summary('baliwag')$$,
  '42501',
  NULL,
  'Santa Maria nurse cannot query baliwag dashboard summary'
);

-- 4. Nurse fails record_cold_chain_log('baliwag', 4.5)
SELECT throws_ok(
  $$SELECT public.record_cold_chain_log('baliwag', 4.5, 'test')$$,
  '42501',
  NULL,
  'Santa Maria nurse cannot write baliwag cold chain log'
);

-- 5. Doctor-only RPC rejects Nurse
SELECT throws_ok(
  $$SELECT public.verify_ai_triage('eeee1111-1111-1111-1111-111111111111', 'Category III', 'verified')$$,
  '42501',
  NULL,
  'Doctor-only verify_ai_triage must reject nurse'
);

-- Switch to Santa Maria Doctor
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333332","role":"authenticated","app_metadata":{"role":"doctor"}}', TRUE);

-- 6. Doctor succeeds verify_ai_triage in santa-maria
SELECT is(
  (public.verify_ai_triage('eeee1111-1111-1111-1111-111111111111', 'Category III', 'verified')->>'ok')::boolean,
  TRUE,
  'Santa Maria doctor can verify santa-maria AI triage'
);

-- 7. Doctor succeeds signoff_dosing_order and generates 4 PEP doses
SELECT is(
  (public.signoff_dosing_order('dddd1111-1111-1111-1111-111111111111', 'Category III', 'PEP', 'active')->>'doses_created')::int,
  4,
  'Doctor signoff_dosing_order generates Day 0/3/7/28 PEP doses'
);

-- Switch to Admin
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated","app_metadata":{"role":"admin"}}', TRUE);

-- 8. Admin accesses both branches
SELECT is(
  (SELECT COUNT(*)::INT FROM public.patients WHERE branch_id IN ('santa-maria', 'baliwag')),
  2,
  'Admin can read patients across both santa-maria and baliwag'
);

SELECT * FROM finish();
ROLLBACK;

BEGIN;
SELECT plan(10);

-- Seed test users & branch
INSERT INTO public.branches (id, name, short_name, branch_code, is_active)
VALUES ('santa-maria', 'Santa Maria Main', 'Santa Maria', 'SM', TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.users (id, email, raw_app_meta_data, raw_user_meta_data, aud, role)
VALUES
  (
    '11111111-1111-1111-1111-111111111111',
    'patient-sec@example.ph',
    '{"role":"patient"}'::jsonb,
    '{"role":"admin"}'::jsonb,
    'authenticated',
    'authenticated'
  ),
  (
    '22222222-2222-2222-2222-222222222222',
    'staff-jwt-sec@example.ph',
    '{"role":"nurse"}'::jsonb,
    '{}'::jsonb,
    'authenticated',
    'authenticated'
  ),
  (
    '22222222-2222-2222-2222-222222222299',
    'deactivated-admin@example.ph',
    '{"role":"admin"}'::jsonb,
    '{}'::jsonb,
    'authenticated',
    'authenticated'
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role, is_active)
VALUES
  ('11111111-1111-1111-1111-111111111111', 'patient-sec@example.ph', 'Patient Sec', 'patient', TRUE),
  ('22222222-2222-2222-2222-222222222222', 'staff-jwt-sec@example.ph', 'Nurse JWT', 'patient', TRUE),
  ('22222222-2222-2222-2222-222222222299', 'deactivated-admin@example.ph', 'Deactivated Admin', 'admin', FALSE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.patients (id, user_id, branch_id, full_name)
VALUES (
  'aaaa1111-1111-1111-1111-111111111111',
  '11111111-1111-1111-1111-111111111111',
  'santa-maria',
  'Patient Sec'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.appointments (
  id, appointment_code, user_id, patient_id, branch_id, branch_code, branch_name,
  visit_type, scheduled_date, scheduled_for, time_slot, status
)
VALUES (
  'bbbb1111-1111-1111-1111-111111111111',
  'VABC-TEST01',
  '11111111-1111-1111-1111-111111111111',
  'aaaa1111-1111-1111-1111-111111111111',
  'santa-maria',
  'SM',
  'Santa Maria Main',
  'PEP Day 0',
  to_char((NOW() AT TIME ZONE 'Asia/Manila')::date + 1, 'YYYY-MM-DD'),
  (NOW() AT TIME ZONE 'Asia/Manila')::date + 1,
  '08:30 AM',
  'Booked'
)
ON CONFLICT (id) DO NOTHING;

-- 1. user_metadata admin claim must be rejected
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated","user_metadata":{"role":"admin"},"app_metadata":{"role":"patient"}}', TRUE);

SELECT is(
  public.is_vabc_admin(),
  FALSE,
  'is_vabc_admin() must reject user_metadata.role = admin'
);

-- 2. Direct appointments INSERT by patient must fail RLS
SELECT throws_ok(
  $$INSERT INTO public.appointments (user_id, branch_id, visit_type, scheduled_date, time_slot)
    VALUES ('11111111-1111-1111-1111-111111111111', 'santa-maria', 'PEP', '2027-01-01', '08:30 AM')$$,
  '42501',
  NULL,
  'Direct patient INSERT into appointments must be blocked by RLS'
);

-- 3. Patient tampering status to Completed or changing branch_id must fail
SELECT throws_ok(
  $$UPDATE public.appointments SET status = 'Completed' WHERE id = 'bbbb1111-1111-1111-1111-111111111111'$$,
  '42501',
  NULL,
  'Patient cannot tamper appointment status to Completed'
);

-- 4. book_clinic_slot rejects past dates
SELECT is(
  (public.book_clinic_slot(
    'santa-maria',
    'PEP',
    ((NOW() AT TIME ZONE 'Asia/Manila')::date - 1),
    '08:30 AM',
    ((((NOW() AT TIME ZONE 'Asia/Manila')::date - 1)::timestamp + TIME '08:30') AT TIME ZONE 'Asia/Manila'),
    ((((NOW() AT TIME ZONE 'Asia/Manila')::date - 1)::timestamp + TIME '09:00') AT TIME ZONE 'Asia/Manila')
  )->>'ok')::boolean,
  FALSE,
  'book_clinic_slot() must reject past dates'
);

-- 5. book_clinic_slot rejects mismatched multi-year start timestamp & 1-sec duration
SELECT is(
  (public.book_clinic_slot(
    'santa-maria',
    'PEP',
    ((NOW() AT TIME ZONE 'Asia/Manila')::date + 1),
    '08:30 AM',
    ((((NOW() AT TIME ZONE 'Asia/Manila')::date + 1)::timestamp + TIME '08:30') AT TIME ZONE 'Asia/Manila'),
    ((((NOW() AT TIME ZONE 'Asia/Manila')::date + 1)::timestamp + TIME '08:30:01') AT TIME ZONE 'Asia/Manila')
  )->>'ok')::boolean,
  FALSE,
  'book_clinic_slot() must reject 1-second slot durations'
);

-- 6. Staff role in app_metadata.role blocks delete_my_patient_account()
SELECT set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated","app_metadata":{"role":"nurse"}}', TRUE);
SELECT is(
  (public.delete_my_patient_account()->>'ok')::boolean,
  FALSE,
  'delete_my_patient_account() must block app_metadata.role staff accounts'
);

-- 7-8. check_public_rate_limit revoked from anon and authenticated
RESET ROLE;
SELECT is(
  has_function_privilege('anon', 'public.check_public_rate_limit(text, text, integer, integer)', 'EXECUTE'),
  FALSE,
  'check_public_rate_limit must be revoked from anon'
);
SELECT is(
  has_function_privilege('authenticated', 'public.check_public_rate_limit(text, text, integer, integer)', 'EXECUTE'),
  FALSE,
  'check_public_rate_limit must be revoked from authenticated'
);

-- 9. Deactivated admin profile must return is_vabc_admin() = FALSE even with stale app_metadata
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222299","role":"authenticated","app_metadata":{"role":"admin"}}', TRUE);
SELECT is(
  public.is_vabc_admin(),
  FALSE,
  'is_vabc_admin() must return FALSE for deactivated admin profile'
);

-- 10. anon direct INSERT into partner_applications must be rejected
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$INSERT INTO public.partner_applications (full_name, gmail, phone, partner_type, status)
    VALUES ('Anon Attacker', 'anon@gmail.com', '09171234567', 'nurse', 'pending')$$,
  '42501',
  NULL,
  'anon direct INSERT into partner_applications must be blocked by RLS'
);

SELECT * FROM finish();
ROLLBACK;

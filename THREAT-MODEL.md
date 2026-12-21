# Threat model: Victorio Animal Bite Center (VABC)
<!-- threat-model-format: 1 -->

## System
Victorio Animal Bite Center (VABC) is a multi-branch clinical operations and patient care platform for rabies post-exposure prophylaxis (PEP). It consists of a React/Vite web portal and consolidated Vercel Serverless API (`apps/web/`), a Flutter patient mobile app (`apps/mobile/`), and a Supabase backend (`supabase/migrations/`, `supabase/functions/`) handling auth, EHR records, slot booking, reminders, and RA 10173 account erasure. Deployed on Vercel Hobby and Supabase Cloud. Tests (`apps/mobile/test/`, `supabase/functions/notify-vaccine-dose/channels_test.ts`) do not ship.

## Principals
- P1 Unauthenticated internet user: Anonymous visitor on web/mobile or caller to public API/Edge endpoints. Controls: HTTP method, headers, query/JSON body, partner application fields. Trusted for: nothing.
- P2 Authenticated patient: Registered patient with a Supabase JWT (`role = 'patient'`). Controls: own profile/EHR fields, appointment booking/cancellation requests, FCM device tokens, reminder preferences, self-delete requests. Trusted for: own patient row and own appointments/notifications only.
- P3 Clinical staff (`nurse`, `doctor`, `franchise`): Authenticated branch staff in `public.profiles`. Controls: branch clinical/profile updates via `/api/v1/account/profile` and clinical UI. Trusted for: strict single-branch operations only.
- P4 Clinic administrator (`admin`): Privileged operator with `profiles.role = 'admin'` or `app_metadata.role = 'admin'`. Controls: `/api/v1/admin/*` endpoints, CMS settings, staff/partner approvals, inventory/transfers. Trusted for: full multi-branch clinical and administrative operations.
- P5 Scheduled cron / internal automation: `pg_cron` + `pg_net` caller holding Vault `notify_cron_secret` or `SUPABASE_SERVICE_ROLE_KEY`. Controls: POST trigger to `notify-vaccine-dose`. Trusted for: invoking scheduled reminder dispatch.

## Assets
- A1 Patient PHI & clinical EHR (`public.patients`, `public.clinical_cases`, `public.pep_doses`, `public.appointments`): Unauthorized read/write violates RA 10173 privacy and clinical integrity.
- A2 Administrative & staff privilege (`profiles.role`, `app_metadata.role`, `SUPABASE_SERVICE_ROLE_KEY`): Escalation grants cross-branch PHI access, inventory manipulation, and staff account creation.
- A3 Vaccine inventory & slot integrity (`public.vaccine_inventory`, `public.stock_transfers`, `public.appointments.seat_no`): Race conditions or unauthorized writes cause double-booking or stock loss.
- A4 Patient notification channels & external credentials (`public.device_tokens`, `FCM_SERVICE_ACCOUNT_JSON`, `RESEND_API_KEY`, SMS keys): Abuse enables spam, SMS cost exhaustion, or patient alert suppression.

## Wanted
- W1 Cross-tenant or unauthenticated access to patient PHI or admin operations. Where: S1, S2, S3. Why: Protects RA 10173 patient confidentiality and prevents privilege escalation.
- W2 Privilege escalation from patient/staff to `admin` via JWT metadata or profile self-update. Where: S1, S2, S3. Why: Prevents unauthorized clinic-wide administrative control.
- W3 Double-booking or slot capacity bypass under concurrent requests. Where: S2. Why: Preserves multi-seat clinic capacity invariants.
- W4 Duplicate or unauthenticated reminder/SMS/push dispatch or invalid token persistence. Where: S2, S3. Why: Prevents patient alert fatigue, SMS billing abuse, and stale push delivery.
- W5 Incomplete account erasure or unauthorized deletion of staff accounts. Where: S2, S3, S5. Why: Enforces RA 10173 right to erasure without breaking clinical staff governance.

## Not wanted

## Validation
- V1 A finding names the principal, entry point (route, RPC, or function), and exact file/symbol path to the violated invariant or sink.
- V2 Mobile/Dart checks run via `flutter analyze` and `flutter test` in `apps/mobile/`. Web API syntax checks run via `node --check apps/web/api/admin.js` and handlers. Edge Function logic is verified via `supabase/functions/notify-vaccine-dose/channels_test.ts`.

## Surfaces

### S1 Vercel Admin & Public Web API
- paths: `apps/web/api/admin.js`, `apps/web/api/_handlers/*.js`, `apps/web/api/_handlers/**/*.js`
- reached by: P1, P2, P3, P4
- input: HTTP headers (`Authorization`, `Origin`), URL path/query params, JSON request body.
- invariants:
  - I1 Every `/api/v1/admin/*` handler calls `requireAdmin` before accessing admin resources. Enforced: `apps/web/api/_handlers/_adminAuth.js` `requireAdmin`.
  - I2 Non-admin self-service profile updates only permit safe personal fields (`full_name`, `prc_license_number`, `prc_expiry_date`, `must_change_password`), never `role`, `branch_id`, or `is_active`. Enforced: `apps/web/api/_handlers/account-profile.js` `handler`.
  - I3 Public partner applications validate Gmail format, phone length, and partner type, and force `status: 'pending'`. Enforced: `apps/web/api/_handlers/public-partner-applications.js` `handler`.
  - I14 CORS origin checks enforce strict production origin matching (`https://victorio-abc-ph.vercel.app` or scoped preview `https://victorio-abc-ph-*.vercel.app`, with localhost restricted to non-production). Enforced: `apps/web/api/admin.js` `applyCors`.
- sinks: `supabaseAdmin` service-role queries/mutations, `audit_logs` inserts, HTTP CORS headers.

### S2 Supabase PostgreSQL Schema, RLS & RPCs
- paths: `supabase/migrations/*.sql`
- reached by: P1, P2, P3, P4, P5
- input: PostgREST table queries, RPC parameters (`book_clinic_slot`, `get_branch_slot_availability`, `get_due_pep_reminders`, `delete_my_patient_account`).
- invariants:
  - I4 `is_vabc_admin()` checks only `app_metadata.role` and `public.profiles.role`, never `user_metadata`. Enforced: `supabase/migrations/20261221_phase3_pep_reminders.sql` `public.is_vabc_admin`.
  - I5 Multi-seat slot booking enforces race-free exclusion via `appointments_no_double_book_excl` and regex-guarded `scheduled_date` casting. Enforced: `supabase/migrations/20261221_phase2_booking_engine.sql` `public.book_clinic_slot`, `public.get_branch_slot_availability`.
  - I6 `get_due_pep_reminders` is revoked from `PUBLIC`, `anon`, and `authenticated`, and granted only to `service_role`. Enforced: `supabase/migrations/20261221_phase3_pep_reminders.sql` `public.get_due_pep_reminders`.
  - I7 `delete_my_patient_account()` blocks staff roles (`admin`, `doctor`, `nurse`, `franchise`), logs a PII-free audit entry, and revokes `auth.sessions`/`auth.refresh_tokens` before deleting `auth.users`. Enforced: `supabase/migrations/20261221_phase4_mobile_hardening.sql` `public.delete_my_patient_account`.
- sinks: `SECURITY DEFINER` RPCs, `auth.users` deletion, `net.http_post` cron trigger.

### S3 Supabase Edge Functions (Reminders & Account Erasure)
- paths: `supabase/functions/*/index.ts`, `supabase/functions/*/channels.ts`
- reached by: P1, P2, P5
- input: HTTP method/headers (`x-cron-secret`, `Authorization: Bearer`), JSON body (`{ dryRun, now }`).
- invariants:
  - I8 `notify-vaccine-dose` rejects non-POST (405) and verifies `x-cron-secret` or Bearer token using constant-time comparison before querying or dispatching. Enforced: `supabase/functions/notify-vaccine-dose/index.ts` `isAuthorized`, `supabase/functions/notify-vaccine-dose/channels.ts` `constantTimeEqual`.
  - I9 Every `(candidate, channel)` dispatch is atomically claimed in `public.reminder_dispatches` (`23505` duplicate check) prior to external push/email/SMS calls; SMS is gated to `is_urgent` or empty `active_push_tokens`. Enforced: `supabase/functions/notify-vaccine-dose/index.ts` `claimDispatch`, `supabase/functions/notify-vaccine-dose/channels.ts` `shouldSendSms`.
  - I10 `delete-patient-account` validates caller JWT via `auth.getUser`, blocks staff roles (`403`), records a PII-free audit log, and deletes user data before `auth.admin.deleteUser`. Enforced: `supabase/functions/delete-patient-account/index.ts` `Deno.serve`.
- sinks: FCM HTTP v1, Resend API, PhilSMS/Semaphore APIs, `supabaseAdmin.auth.admin.deleteUser`.

### S4 Web Portal (React/Vite SPA)
- paths: `apps/web/src/lib/*.js`, `apps/web/src/context/*.jsx`, `apps/web/src/components/routing/*.jsx`, `apps/web/src/pages/**/*.jsx`, `apps/web/src/pages/*.jsx`
- reached by: P1, P2, P3, P4
- input: Browser URL routes, form inputs, Supabase Auth session, API JSON responses.
- invariants:
  - I11 Protected dashboard routes gate rendering on authenticated session and resolved role. Enforced: `apps/web/src/components/routing/ProtectedRoute.jsx` `ProtectedRoute`.
- sinks: Browser DOM rendering, `fetch` calls with Bearer token via `apps/web/src/lib/api.js`.

### S5 Mobile Patient App (Flutter)
- paths: `apps/mobile/lib/core/services/*.dart`, `apps/mobile/lib/core/config/*.dart`, `apps/mobile/lib/app.dart`, `apps/mobile/lib/main.dart`
- reached by: P1, P2
- input: Patient form inputs, local `SharedPreferences` cache, FCM remote messages, Supabase Realtime events.
- invariants:
  - I12 Biometric lock enforces `BiometricAuthClient` verification on toggle-on and re-locks on app background-to-resume when enabled. Enforced: `apps/mobile/lib/core/services/app_state.dart` `toggleBiometricLock`, `apps/mobile/lib/app.dart` `didChangeAppLifecycleState`.
  - I13 Live account deletion calls `delete_my_patient_account` RPC and preserves local session/state on server failure. Enforced: `apps/mobile/lib/core/services/supabase_repository.dart` `deletePatientAccount`, `apps/mobile/lib/core/services/app_state.dart` `deleteAccount`.
- sinks: `SupabaseClient` queries/RPCs, `flutter_local_notifications` scheduling, `SharedPreferences` local storage.

## Global invariants
- G1 Service-role credentials (`SUPABASE_SERVICE_ROLE_KEY`) and third-party API secrets (`FCM_SERVICE_ACCOUNT_JSON`, `RESEND_API_KEY`, SMS keys) reside only in server/Edge environments, never in `apps/web/src/` or `apps/mobile/`. Enforced: `apps/web/api/_handlers/_adminAuth.js` `getSupabaseAdmin`, `supabase/functions/notify-vaccine-dose/index.ts`.
- G2 Patient PHI tables (`patients`, `appointments`, `patient_notifications`, `device_tokens`, `reminder_dispatches`, `clinical_cases`, `pep_doses`) enforce RLS restricting access to the owning `(select auth.uid())` or `public.is_vabc_admin()`. Enforced: `supabase/migrations/20261221_mobile_patient_backend.sql`, `supabase/migrations/20261221_phase3_pep_reminders.sql`.

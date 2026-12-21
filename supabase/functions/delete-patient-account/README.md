# `delete-patient-account` Edge Function

Server-side RA 10173 (Data Privacy Act) right-to-erasure endpoint for Victorio Animal Bite Center mobile patients.

## Behaviour

1. Accepts `POST` only (`405 Method not allowed` otherwise).
2. Authenticates the caller's `Authorization: Bearer <jwt>` using `supabaseAdmin.auth.getUser(jwt)` (`401` on missing/invalid JWT).
3. Rejects staff accounts (`admin`, `doctor`, `nurse`, `franchise`) in `public.profiles` with `403`.
4. Inserts a PII-free `patient_account_deleted` entry into `public.audit_logs`, deletes patient-owned rows (`device_tokens`, `reminder_dispatches`, `patient_notifications`, `appointments`, `patients`, `profiles`), and deletes the auth user via `supabaseAdmin.auth.admin.deleteUser(user.id)`.
5. Returns `{ "ok": true, "deleted_at": "<ISO-8601 timestamp>" }`.

## Environment Secrets

Injected automatically by Supabase Edge Runtime:
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

## Deployment

```bash
supabase functions deploy delete-patient-account --no-verify-jwt
```

(The function validates the caller's JWT explicitly via `supabaseAdmin.auth.getUser(jwt)`.)

## Usage

```bash
curl -X POST "https://<your-project-ref>.supabase.co/functions/v1/delete-patient-account" \
  -H "Authorization: Bearer <USER_ACCESS_TOKEN>" \
  -H "Content-Type: application/json"
```

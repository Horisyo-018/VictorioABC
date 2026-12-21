# `notify-vaccine-dose` Edge Function

Server-side Phase 3 PEP vaccine dose & appointment reminder dispatcher. Invoked hourly by `pg_cron` + `pg_net` (or manually via `POST` with `x-cron-secret` / `Authorization: Bearer <secret>`).

## Required Supabase Edge Function Secrets

Configure via `supabase secrets set` (or Supabase Dashboard -> Edge Functions -> Secrets):

| Secret | Required | Description |
| --- | --- | --- |
| `NOTIFY_CRON_SECRET` | Yes | Shared secret checked via constant-time comparison against `x-cron-secret` or `Authorization: Bearer ...` (falls back to `SUPABASE_SERVICE_ROLE_KEY`). |
| `FCM_SERVICE_ACCOUNT_JSON` | For Push | Minified Firebase service account JSON (`project_id`, `client_email`, `private_key`) used to mint RS256 OAuth tokens for FCM HTTP v1. |
| `RESEND_API_KEY` | For Email | Resend API key (`re_...`). |
| `RESEND_FROM_EMAIL` | For Email | Verified sender address, e.g. `Victorio Animal Bite Center <reminders@your-domain.com>`. |
| `SMS_PROVIDER` | Optional | `philsms` (default) or `semaphore`. |
| `PHILSMS_API_TOKEN` | If PhilSMS | PhilSMS v3 Bearer token. |
| `PHILSMS_SENDER_ID` | If PhilSMS | Approved PhilSMS sender ID (defaults to `VABC`). |
| `SEMAPHORE_API_KEY` | If Semaphore | Semaphore v4 API key. |
| `SEMAPHORE_SENDER_NAME` | If Semaphore | Approved Semaphore sender name. |

(`SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are injected automatically by Supabase Edge Runtime.)

## Request Body (Optional)

```json
{
  "dryRun": true,
  "now": "2026-12-22T07:00:00+08:00"
}
```

## Vault Setup SQL (for `pg_cron` Hourly Schedule)

Run once in the Supabase SQL Editor after deploying the function:

```sql
SELECT vault.create_secret(
  'https://<your-project-ref>.supabase.co',
  'project_url',
  'Victorio Supabase project base URL for pg_net cron calls'
);

SELECT vault.create_secret(
  '<your-notify-cron-secret>',
  'notify_cron_secret',
  'Shared x-cron-secret for notify-vaccine-dose Edge Function'
);
```

## Local Testing (Deno)

```bash
deno test supabase/functions/notify-vaccine-dose/channels_test.ts
```

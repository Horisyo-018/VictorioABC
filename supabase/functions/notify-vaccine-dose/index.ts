import { createClient, type SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  buildIdempotencyKey,
  buildReminderCopy,
  constantTimeEqual,
  mintGoogleOAuthToken,
  normalizePhilippinePhone,
  sendFcmV1Push,
  sendPhilSms,
  sendResendEmail,
  sendSemaphoreSms,
  shouldSendSms,
  type DispatchChannel,
  type DuePepReminderCandidate,
  type GoogleServiceAccount,
} from "./channels.ts";

interface RequestPayload {
  dryRun?: boolean;
  now?: string;
}

interface DispatchCounts {
  in_app: number;
  push: number;
  email: number;
  sms: number;
  skipped: number;
  failed: number;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function isAuthorized(req: Request): boolean {
  const cronSecret = Deno.env.get("NOTIFY_CRON_SECRET")?.trim() ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")?.trim() ?? "";
  const expectedSecrets = [cronSecret, serviceRoleKey].filter((s) => s.length > 0);
  if (expectedSecrets.length === 0) {
    return false;
  }

  const headerSecret = req.headers.get("x-cron-secret")?.trim() ?? "";
  const authHeader = req.headers.get("authorization")?.trim() ?? "";
  const bearerToken = authHeader.toLowerCase().startsWith("bearer ")
    ? authHeader.slice(7).trim()
    : "";

  const presented = [headerSecret, bearerToken].filter((s) => s.length > 0);
  for (const candidate of presented) {
    for (const expected of expectedSecrets) {
      if (constantTimeEqual(candidate, expected)) {
        return true;
      }
    }
  }
  return false;
}

async function claimDispatch(
  supabase: SupabaseClient,
  candidate: DuePepReminderCandidate,
  channel: DispatchChannel,
  provider: string,
): Promise<{ claimed: boolean; id: string | null; error: string | null }> {
  const idempotencyKey = buildIdempotencyKey(candidate, channel);
  const { data, error } = await supabase
    .from("reminder_dispatches")
    .insert({
      idempotency_key: idempotencyKey,
      user_id: candidate.user_id,
      patient_id: candidate.patient_id,
      source_type: candidate.source_type,
      source_id: candidate.source_id,
      reminder_window: candidate.reminder_window,
      channel,
      status: "pending",
      provider,
      scheduled_for_date: candidate.scheduled_date,
    })
    .select("id")
    .single();

  if (error) {
    if (error.code === "23505") {
      return { claimed: false, id: null, error: null };
    }
    return { claimed: false, id: null, error: error.message };
  }

  return { claimed: true, id: data?.id ?? null, error: null };
}

async function finalizeDispatch(
  supabase: SupabaseClient,
  dispatchId: string | null,
  status: "sent" | "failed" | "skipped",
  providerMessageId: string | null,
  errorMessage: string | null,
): Promise<void> {
  if (!dispatchId) return;
  await supabase
    .from("reminder_dispatches")
    .update({
      status,
      provider_message_id: providerMessageId,
      error_message: errorMessage,
      dispatched_at: status === "sent" ? new Date().toISOString() : null,
    })
    .eq("id", dispatchId);
}

function parseServiceAccount(): GoogleServiceAccount | null {
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT_JSON")?.trim() ?? "";
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as Partial<GoogleServiceAccount>;
    if (parsed.project_id && parsed.client_email && parsed.private_key) {
      return {
        project_id: parsed.project_id,
        client_email: parsed.client_email,
        private_key: parsed.private_key,
        token_uri: parsed.token_uri,
      };
    }
    return null;
  } catch {
    return null;
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return jsonResponse({ ok: false, error: "Method not allowed" }, 405);
  }

  if (!isAuthorized(req)) {
    return jsonResponse({ ok: false, error: "Unauthorized" }, 401);
  }

  let payload: RequestPayload = {};
  const rawBody = await req.text();
  if (rawBody.trim().length > 0) {
    try {
      payload = JSON.parse(rawBody) as RequestPayload;
    } catch {
      return jsonResponse({ ok: false, error: "Invalid JSON body" }, 400);
    }
  }

  const dryRun = payload.dryRun === true;
  if (payload.now !== undefined) {
    const parsedNow = new Date(payload.now);
    if (Number.isNaN(parsedNow.getTime())) {
      return jsonResponse({ ok: false, error: "Invalid 'now' timestamp" }, 400);
    }
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")?.trim() ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      { ok: false, error: "Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY" },
      500,
    );
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const rpcArgs = payload.now ? { p_now: payload.now } : {};
  const { data: rpcData, error: rpcError } = await supabase.rpc(
    "get_due_pep_reminders",
    rpcArgs,
  );

  if (rpcError) {
    return jsonResponse(
      { ok: false, error: `get_due_pep_reminders failed: ${rpcError.message}` },
      500,
    );
  }

  const candidates = (Array.isArray(rpcData) ? rpcData : []) as DuePepReminderCandidate[];
  const counts: DispatchCounts = {
    in_app: 0,
    push: 0,
    email: 0,
    sms: 0,
    skipped: 0,
    failed: 0,
  };

  if (dryRun) {
    for (const candidate of candidates) {
      counts.in_app++;
      if ((candidate.active_push_tokens?.length ?? 0) > 0) {
        counts.push++;
      }
      if (candidate.email) {
        counts.email++;
      }
      if (shouldSendSms(candidate) && candidate.phone && normalizePhilippinePhone(candidate.phone)) {
        counts.sms++;
      }
    }
    return jsonResponse({
      ok: true,
      dryRun: true,
      processed: candidates.length,
      counts,
    });
  }

  const fcmAccount = parseServiceAccount();
  let fcmAccessToken: string | null = null;
  let fcmAuthError: string | null = null;

  const hasAnyPush = candidates.some(
    (c) => Array.isArray(c.active_push_tokens) && c.active_push_tokens.length > 0,
  );
  if (hasAnyPush && fcmAccount) {
    try {
      fcmAccessToken = await mintGoogleOAuthToken(fcmAccount);
    } catch (err) {
      fcmAuthError = err instanceof Error ? err.message : String(err);
    }
  }

  const resendApiKey = Deno.env.get("RESEND_API_KEY")?.trim() ?? "";
  const resendFromEmail = Deno.env.get("RESEND_FROM_EMAIL")?.trim() ?? "";

  const smsProviderRaw = (Deno.env.get("SMS_PROVIDER")?.trim() ?? "philsms").toLowerCase();
  const smsProvider = smsProviderRaw === "semaphore" ? "semaphore" : "philsms";
  const philsmsToken = Deno.env.get("PHILSMS_API_TOKEN")?.trim() ?? "";
  const philsmsSenderId = Deno.env.get("PHILSMS_SENDER_ID")?.trim() || "VABC";
  const semaphoreApiKey = Deno.env.get("SEMAPHORE_API_KEY")?.trim() ?? "";
  const semaphoreSenderName = Deno.env.get("SEMAPHORE_SENDER_NAME")?.trim() || undefined;

  for (const candidate of candidates) {
    const copy = buildReminderCopy(candidate);
    const deliveredChannels: string[] = [];

    // Layer 2A: Push notifications (FCM HTTP v1)
    const tokens = Array.isArray(candidate.active_push_tokens)
      ? candidate.active_push_tokens.filter((t) => typeof t === "string" && t.length > 0)
      : [];

    if (tokens.length > 0) {
      const claim = await claimDispatch(supabase, candidate, "push", "fcm_v1");
      if (!claim.claimed) {
        if (claim.error) {
          counts.failed++;
        } else {
          counts.skipped++;
        }
      } else if (!fcmAccount || !fcmAccessToken) {
        await finalizeDispatch(
          supabase,
          claim.id,
          "skipped",
          null,
          fcmAuthError ?? "FCM_SERVICE_ACCOUNT_JSON not configured",
        );
        counts.skipped++;
      } else {
        let firstMessageId: string | null = null;
        let lastError: string | null = null;
        let anySuccess = false;

        for (const token of tokens) {
          const res = await sendFcmV1Push({
            projectId: fcmAccount.project_id,
            accessToken: fcmAccessToken,
            token,
            title: copy.title,
            body: copy.body,
            isUrgent: candidate.is_urgent,
            data: {
              source_type: candidate.source_type,
              source_id: candidate.source_id,
              reminder_window: candidate.reminder_window,
              scheduled_date: candidate.scheduled_date,
            },
          });

          if (res.ok) {
            anySuccess = true;
            if (!firstMessageId && res.messageId) {
              firstMessageId = res.messageId;
            }
          } else {
            lastError = res.error;
            if (res.tokenInvalid) {
              await supabase
                .from("device_tokens")
                .update({
                  is_active: false,
                  updated_at: new Date().toISOString(),
                })
                .eq("user_id", candidate.user_id)
                .eq("token", token);
            }
          }
        }

        if (anySuccess) {
          await finalizeDispatch(supabase, claim.id, "sent", firstMessageId, null);
          counts.push++;
          deliveredChannels.push("Push");
        } else {
          await finalizeDispatch(supabase, claim.id, "failed", null, lastError);
          counts.failed++;
        }
      }
    }

    // Layer 2B: Transactional Email (Resend)
    if (candidate.email && candidate.email.trim().length > 0) {
      const claim = await claimDispatch(supabase, candidate, "email", "resend");
      if (!claim.claimed) {
        if (claim.error) {
          counts.failed++;
        } else {
          counts.skipped++;
        }
      } else if (!resendApiKey || !resendFromEmail) {
        await finalizeDispatch(
          supabase,
          claim.id,
          "skipped",
          null,
          "RESEND_API_KEY or RESEND_FROM_EMAIL not configured",
        );
        counts.skipped++;
      } else {
        const res = await sendResendEmail({
          apiKey: resendApiKey,
          from: resendFromEmail,
          to: candidate.email.trim(),
          subject: copy.title,
          html: copy.emailHtml,
          text: copy.emailText,
        });

        if (res.ok) {
          await finalizeDispatch(supabase, claim.id, "sent", res.messageId, null);
          counts.email++;
          deliveredChannels.push("Email");
        } else {
          await finalizeDispatch(supabase, claim.id, "failed", null, res.error);
          counts.failed++;
        }
      }
    }

    // Layer 3: Urgent-Only / Fallback SMS (PhilSMS or Semaphore)
    if (shouldSendSms(candidate) && candidate.phone && candidate.phone.trim().length > 0) {
      const claim = await claimDispatch(supabase, candidate, "sms", smsProvider);
      if (!claim.claimed) {
        if (claim.error) {
          counts.failed++;
        } else {
          counts.skipped++;
        }
      } else {
        const normalized = normalizePhilippinePhone(candidate.phone);
        if (!normalized) {
          await finalizeDispatch(
            supabase,
            claim.id,
            "skipped",
            null,
            "Invalid Philippine mobile number",
          );
          counts.skipped++;
        } else if (smsProvider === "philsms" && !philsmsToken) {
          await finalizeDispatch(
            supabase,
            claim.id,
            "skipped",
            null,
            "PHILSMS_API_TOKEN not configured",
          );
          counts.skipped++;
        } else if (smsProvider === "semaphore" && !semaphoreApiKey) {
          await finalizeDispatch(
            supabase,
            claim.id,
            "skipped",
            null,
            "SEMAPHORE_API_KEY not configured",
          );
          counts.skipped++;
        } else {
          const smsResult = smsProvider === "semaphore"
            ? await sendSemaphoreSms({
              apiKey: semaphoreApiKey,
              senderName: semaphoreSenderName,
              number: normalized.local09,
              message: copy.smsBody,
            })
            : await sendPhilSms({
              apiToken: philsmsToken,
              senderId: philsmsSenderId,
              recipientE164NoPlus: normalized.e164NoPlus,
              message: copy.smsBody,
            });

          if (smsResult.ok) {
            await finalizeDispatch(
              supabase,
              claim.id,
              "sent",
              smsResult.messageId,
              null,
            );
            counts.sms++;
            deliveredChannels.push("SMS");
          } else {
            await finalizeDispatch(
              supabase,
              claim.id,
              "failed",
              null,
              smsResult.error,
            );
            counts.failed++;
          }
        }
      }
    }

    // Layer 1: In-App notification feed (1 row per candidate)
    const inAppClaim = await claimDispatch(supabase, candidate, "in_app", "supabase");
    if (!inAppClaim.claimed) {
      if (inAppClaim.error) {
        counts.failed++;
      } else {
        counts.skipped++;
      }
    } else {
      const { data: notifRow, error: notifErr } = await supabase
        .from("patient_notifications")
        .insert({
          user_id: candidate.user_id,
          title: copy.title,
          body: copy.body,
          channels: ["In-App", ...deliveredChannels],
          is_read: false,
          is_urgent: candidate.is_urgent,
        })
        .select("id")
        .single();

      if (notifErr) {
        await finalizeDispatch(
          supabase,
          inAppClaim.id,
          "failed",
          null,
          notifErr.message,
        );
        counts.failed++;
      } else {
        await finalizeDispatch(
          supabase,
          inAppClaim.id,
          "sent",
          notifRow?.id ?? null,
          null,
        );
        counts.in_app++;
      }
    }
  }

  return jsonResponse({
    ok: true,
    dryRun: false,
    processed: candidates.length,
    counts,
  });
});

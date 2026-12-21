export type ReminderSourceType = "pep_dose" | "appointment";

export type ReminderWindow =
  | "daily_7am"
  | "lead_1d"
  | "lead_3h"
  | "lead_1h"
  | "overdue_followup";

export type DispatchChannel = "push" | "email" | "sms" | "in_app";

export interface DuePepReminderCandidate {
  source_type: ReminderSourceType;
  source_id: string;
  user_id: string;
  patient_id: string | null;
  patient_uid: string | null;
  full_name: string | null;
  email: string | null;
  phone: string | null;
  branch_code: string | null;
  branch_name: string | null;
  visit_label: string | null;
  scheduled_date: string;
  time_slot: string | null;
  reminder_window: ReminderWindow;
  is_urgent: boolean;
  active_push_tokens: string[];
}

export interface NormalizedPhone {
  e164NoPlus: string;
  local09: string;
}

export interface ReminderCopy {
  title: string;
  body: string;
  smsBody: string;
  emailHtml: string;
  emailText: string;
}

export interface GoogleServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export interface FcmSendParams {
  projectId: string;
  accessToken: string;
  token: string;
  title: string;
  body: string;
  data?: Record<string, string>;
  isUrgent?: boolean;
  fetchImpl?: typeof fetch;
}

export interface FcmSendResult {
  ok: boolean;
  messageId: string | null;
  error: string | null;
  tokenInvalid: boolean;
}

export interface ResendEmailParams {
  apiKey: string;
  from: string;
  to: string;
  subject: string;
  html: string;
  text: string;
  fetchImpl?: typeof fetch;
}

export interface ChannelSendResult {
  ok: boolean;
  messageId: string | null;
  error: string | null;
}

export interface PhilSmsParams {
  apiToken: string;
  senderId: string;
  recipientE164NoPlus: string;
  message: string;
  fetchImpl?: typeof fetch;
}

export interface SemaphoreSmsParams {
  apiKey: string;
  senderName?: string;
  number: string;
  message: string;
  fetchImpl?: typeof fetch;
}

const GSM7_SMS_MAX_CHARS = 155;
const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
const GOOGLE_TOKEN_URL = "https://oauth2.googleapis.com/token";

/**
 * Constant-time string comparison to avoid timing side-channels on bearer/cron secrets.
 */
export function constantTimeEqual(a: string, b: string): boolean {
  const encoder = new TextEncoder();
  const aBytes = encoder.encode(a);
  const bBytes = encoder.encode(b);
  const maxLen = Math.max(aBytes.length, bBytes.length);
  let diff = aBytes.length ^ bBytes.length;
  for (let i = 0; i < maxLen; i++) {
    diff |= (aBytes[i] ?? 0) ^ (bBytes[i] ?? 0);
  }
  return diff === 0;
}

/**
 * Normalizes Philippine mobile numbers (+63 9XX..., 639XX..., 09XX...) into
 * e164NoPlus ("639XXXXXXXXX") and local09 ("09XXXXXXXXX").
 */
export function normalizePhilippinePhone(raw: string): NormalizedPhone | null {
  if (!raw || /[a-zA-Z]/.test(raw)) {
    return null;
  }
  const trimmed = raw.trim();
  if (!trimmed) {
    return null;
  }
  const digits = trimmed.replace(/\D/g, "");
  if (/^639\d{9}$/.test(digits)) {
    return {
      e164NoPlus: digits,
      local09: `0${digits.slice(2)}`,
    };
  }
  if (/^09\d{9}$/.test(digits)) {
    return {
      e164NoPlus: `63${digits.slice(1)}`,
      local09: digits,
    };
  }
  if (/^00639\d{9}$/.test(digits)) {
    const e164 = digits.slice(2);
    return {
      e164NoPlus: e164,
      local09: `0${e164.slice(2)}`,
    };
  }
  return null;
}

/**
 * Deterministic idempotency key for reminder_dispatches.
 */
export function buildIdempotencyKey(
  candidate: Pick<
    DuePepReminderCandidate,
    "source_type" | "source_id" | "reminder_window" | "scheduled_date"
  >,
  channel: DispatchChannel,
): string {
  return `${candidate.source_type}:${candidate.source_id}:${candidate.reminder_window}:${channel}:${candidate.scheduled_date}`;
}

/**
 * Urgent-only SMS gate: sends SMS only if urgent (overdue/day-of critical)
 * or if the patient has no active push tokens.
 */
export function shouldSendSms(
  candidate: Pick<DuePepReminderCandidate, "is_urgent" | "active_push_tokens">,
): boolean {
  const tokenCount = Array.isArray(candidate.active_push_tokens)
    ? candidate.active_push_tokens.length
    : 0;
  return candidate.is_urgent === true || tokenCount === 0;
}

function toGsm7Ascii(input: string): string {
  // Replace common Unicode punctuation with ASCII equivalents, then strip non-ASCII.
  return input
    .replace(/[\u2018\u2019]/g, "'")
    .replace(/[\u201C\u201D]/g, '"')
    .replace(/[\u2013\u2014]/g, "-")
    .replace(/\u2026/g, "...")
    .replace(/[^\x20-\x7E]/g, "")
    .replace(/\s+/g, " ")
    .trim();
}

function truncateSms(text: string, maxLen = GSM7_SMS_MAX_CHARS): string {
  const clean = toGsm7Ascii(text);
  if (clean.length <= maxLen) {
    return clean;
  }
  return `${clean.slice(0, maxLen - 3).trimEnd()}...`;
}

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

/**
 * Builds notification, SMS (strict GSM-7 ASCII <= 155 chars), and email copy.
 */
export function buildReminderCopy(
  candidate: DuePepReminderCandidate,
): ReminderCopy {
  const visit = (candidate.visit_label ?? "").trim() ||
    (candidate.source_type === "pep_dose"
      ? "PEP Vaccine Dose"
      : "Clinic Appointment");
  const branch = (candidate.branch_name ?? "").trim() || "VABC Clinic";
  const slot = (candidate.time_slot ?? "").trim() || "08:30 AM";
  const dateStr = candidate.scheduled_date;
  const greetingName = (candidate.full_name ?? "").trim() || "Patient";

  let title: string;
  let body: string;
  let rawSms: string;

  switch (candidate.reminder_window) {
    case "overdue_followup":
      title = `URGENT: Overdue ${visit}`;
      body =
        `Your ${visit} scheduled on ${dateStr} at ${branch} is overdue. Please visit the clinic today to stay protected.`;
      rawSms =
        `VABC URGENT: ${visit} (${dateStr}) at ${branch} is overdue. Please visit today to stay protected.`;
      break;
    case "daily_7am":
      title = `Today: ${visit}`;
      body =
        `Reminder for ${greetingName}: your ${visit} is today (${dateStr}, ${slot}) at ${branch}.`;
      rawSms =
        `VABC Reminder: ${visit} is TODAY (${dateStr}, ${slot}) at ${branch}. Bring your patient card.`;
      break;
    case "lead_1d":
      title = `Tomorrow: ${visit}`;
      body =
        `Reminder for ${greetingName}: your ${visit} is tomorrow (${dateStr}, ${slot}) at ${branch}.`;
      rawSms =
        `VABC Reminder: ${visit} is tomorrow (${dateStr}, ${slot}) at ${branch}.`;
      break;
    case "lead_3h":
      title = `In 3 Hours: ${visit}`;
      body =
        `Upcoming ${visit} today at ${slot} (${branch}). Please arrive 15 minutes early.`;
      rawSms =
        `VABC Reminder: ${visit} today at ${slot} (${branch}). Please arrive 15 mins early.`;
      break;
    case "lead_1h":
      title = `In 1 Hour: ${visit}`;
      body =
        `Your ${visit} at ${branch} starts in about 1 hour (${slot}).`;
      rawSms =
        `VABC Reminder: ${visit} at ${branch} is in ~1 hr (${slot}).`;
      break;
  }

  const smsBody = truncateSms(rawSms, GSM7_SMS_MAX_CHARS);
  const emailText = [
    `Hello ${greetingName},`,
    "",
    body,
    "",
    `Visit: ${visit}`,
    `Date: ${dateStr}`,
    `Time: ${slot}`,
    `Branch: ${branch}`,
    candidate.patient_uid ? `Patient ID: ${candidate.patient_uid}` : "",
    "",
    "Victorio Animal Bite Center",
  ]
    .filter((line, idx, arr) => !(line === "" && arr[idx - 1] === ""))
    .join("\n");

  const safeName = escapeHtml(greetingName);
  const safeVisit = escapeHtml(visit);
  const safeBody = escapeHtml(body);
  const safeDate = escapeHtml(dateStr);
  const safeSlot = escapeHtml(slot);
  const safeBranch = escapeHtml(branch);
  const safePatientUid = candidate.patient_uid
    ? `<p style="margin:4px 0;"><strong>Patient ID:</strong> ${escapeHtml(candidate.patient_uid)}</p>`
    : "";

  const emailHtml = `<!DOCTYPE html>
<html>
  <body style="font-family:Arial,sans-serif;color:#111827;line-height:1.5;">
    <h2 style="margin:0 0 12px;color:#0f766e;">${escapeHtml(title)}</h2>
    <p>Hello ${safeName},</p>
    <p>${safeBody}</p>
    <div style="background:#f3f4f6;padding:12px 16px;border-radius:8px;margin:16px 0;">
      <p style="margin:4px 0;"><strong>Visit:</strong> ${safeVisit}</p>
      <p style="margin:4px 0;"><strong>Date:</strong> ${safeDate}</p>
      <p style="margin:4px 0;"><strong>Time:</strong> ${safeSlot}</p>
      <p style="margin:4px 0;"><strong>Branch:</strong> ${safeBranch}</p>
      ${safePatientUid}
    </div>
    <p style="font-size:12px;color:#6b7280;">Victorio Animal Bite Center</p>
  </body>
</html>`;

  return { title, body, smsBody, emailHtml, emailText };
}

function base64UrlEncodeBytes(bytes: Uint8Array): string {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary)
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/g, "");
}

function base64UrlEncodeString(value: string): string {
  return base64UrlEncodeBytes(new TextEncoder().encode(value));
}

function pemToPkcs8Bytes(pem: string): ArrayBuffer {
  const normalized = pem
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(normalized);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

/**
 * Mints a Google OAuth2 access token for FCM HTTP v1 using Web Crypto RS256 JWT assertion.
 */
export async function mintGoogleOAuthToken(
  serviceAccount: GoogleServiceAccount,
  fetchImpl: typeof fetch = fetch,
): Promise<string> {
  const nowSec = Math.floor(Date.now() / 1000);
  const tokenUri = serviceAccount.token_uri || GOOGLE_TOKEN_URL;

  const header = base64UrlEncodeString(
    JSON.stringify({ alg: "RS256", typ: "JWT" }),
  );
  const claimSet = base64UrlEncodeString(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: FCM_SCOPE,
      aud: tokenUri,
      iat: nowSec,
      exp: nowSec + 3600,
    }),
  );

  const signingInput = `${header}.${claimSet}`;
  const keyData = pemToPkcs8Bytes(serviceAccount.private_key);
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    keyData,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signatureBuffer = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncodeBytes(new Uint8Array(signatureBuffer))}`;

  const body = new URLSearchParams({
    grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion: jwt,
  });

  const resp = await fetchImpl(tokenUri, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: body.toString(),
  });

  const json = await resp.json().catch(() => ({}));
  if (!resp.ok || !json?.access_token) {
    const errMsg = json?.error_description || json?.error || `HTTP ${resp.status}`;
    throw new Error(`Google OAuth token exchange failed: ${errMsg}`);
  }
  return String(json.access_token);
}

function isFcmTokenInvalid(statusCode: number, payload: Record<string, unknown>): boolean {
  const errObj = (payload?.error ?? {}) as Record<string, unknown>;
  const fcmStatus = String(errObj?.status ?? "").toUpperCase();
  const message = String(errObj?.message ?? "").toLowerCase();
  const details = Array.isArray(errObj?.details) ? errObj.details : [];

  for (const detail of details) {
    if (
      detail &&
      typeof detail === "object" &&
      String((detail as Record<string, unknown>).errorCode ?? "").toUpperCase() ===
        "UNREGISTERED"
    ) {
      return true;
    }
  }

  if (fcmStatus === "UNREGISTERED" || (statusCode === 404 && fcmStatus === "NOT_FOUND")) {
    return true;
  }

  if (
    message.includes("unregistered") ||
    message.includes("not a valid fcm registration token") ||
    message.includes("invalid registration token")
  ) {
    return true;
  }

  return false;
}

/**
 * Sends a push notification via FCM HTTP v1 API.
 */
export async function sendFcmV1Push(
  params: FcmSendParams,
): Promise<FcmSendResult> {
  const fetchFn = params.fetchImpl ?? fetch;
  const url =
    `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(params.projectId)}/messages:send`;

  const payload = {
    message: {
      token: params.token,
      notification: {
        title: params.title,
        body: params.body,
      },
      data: params.data ?? {},
      android: {
        priority: params.isUrgent ? "HIGH" : "NORMAL",
        notification: {
          channel_id: "vabc_pep_reminders",
        },
      },
    },
  };

  try {
    const resp = await fetchFn(url, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${params.accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(payload),
    });

    const json = (await resp.json().catch(() => ({}))) as Record<
      string,
      unknown
    >;
    if (resp.ok) {
      return {
        ok: true,
        messageId: json?.name ? String(json.name) : null,
        error: null,
        tokenInvalid: false,
      };
    }

    const errObj = (json?.error ?? {}) as Record<string, unknown>;
    const errMsg = String(errObj?.message ?? `FCM HTTP ${resp.status}`);
    return {
      ok: false,
      messageId: null,
      error: errMsg,
      tokenInvalid: isFcmTokenInvalid(resp.status, json),
    };
  } catch (err) {
    return {
      ok: false,
      messageId: null,
      error: err instanceof Error ? err.message : String(err),
      tokenInvalid: false,
    };
  }
}

/**
 * Sends transactional email via Resend REST API.
 */
export async function sendResendEmail(
  params: ResendEmailParams,
): Promise<ChannelSendResult> {
  const fetchFn = params.fetchImpl ?? fetch;
  try {
    const resp = await fetchFn("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${params.apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: params.from,
        to: [params.to],
        subject: params.subject,
        html: params.html,
        text: params.text,
      }),
    });

    const json = (await resp.json().catch(() => ({}))) as Record<
      string,
      unknown
    >;
    if (resp.ok) {
      return {
        ok: true,
        messageId: json?.id ? String(json.id) : null,
        error: null,
      };
    }

    return {
      ok: false,
      messageId: null,
      error: String(json?.message ?? json?.error ?? `Resend HTTP ${resp.status}`),
    };
  } catch (err) {
    return {
      ok: false,
      messageId: null,
      error: err instanceof Error ? err.message : String(err),
    };
  }
}

/**
 * Sends SMS via PhilSMS v3 REST API.
 */
export async function sendPhilSms(
  params: PhilSmsParams,
): Promise<ChannelSendResult> {
  const fetchFn = params.fetchImpl ?? fetch;
  try {
    const resp = await fetchFn("https://app.philsms.com/api/v3/sms/send", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${params.apiToken}`,
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify({
        recipient: params.recipientE164NoPlus,
        sender_id: params.senderId,
        type: "plain",
        message: params.message,
      }),
    });

    const json = (await resp.json().catch(() => ({}))) as Record<
      string,
      unknown
    >;
    if (resp.ok && json?.status !== "error") {
      const dataObj = (json?.data ?? {}) as Record<string, unknown>;
      const msgId = dataObj?.uid ?? dataObj?.id ?? json?.id ?? null;
      return {
        ok: true,
        messageId: msgId !== null ? String(msgId) : null,
        error: null,
      };
    }

    return {
      ok: false,
      messageId: null,
      error: String(json?.message ?? `PhilSMS HTTP ${resp.status}`),
    };
  } catch (err) {
    return {
      ok: false,
      messageId: null,
      error: err instanceof Error ? err.message : String(err),
    };
  }
}

/**
 * Sends SMS via Semaphore v4 REST API.
 */
export async function sendSemaphoreSms(
  params: SemaphoreSmsParams,
): Promise<ChannelSendResult> {
  const fetchFn = params.fetchImpl ?? fetch;
  const form = new URLSearchParams({
    apikey: params.apiKey,
    number: params.number,
    message: params.message,
  });
  if (params.senderName) {
    form.set("sendername", params.senderName);
  }

  try {
    const resp = await fetchFn("https://api.semaphore.co/api/v4/messages", {
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "application/json",
      },
      body: form.toString(),
    });

    const json = await resp.json().catch(() => null);
    if (resp.ok) {
      const first = Array.isArray(json) ? json[0] : json;
      const msgId =
        first && typeof first === "object" && "message_id" in first
          ? String((first as Record<string, unknown>).message_id)
          : null;
      return {
        ok: true,
        messageId: msgId,
        error: null,
      };
    }

    const errMsg =
      json && typeof json === "object" && "message" in json
        ? String((json as Record<string, unknown>).message)
        : `Semaphore HTTP ${resp.status}`;
    return {
      ok: false,
      messageId: null,
      error: errMsg,
    };
  } catch (err) {
    return {
      ok: false,
      messageId: null,
      error: err instanceof Error ? err.message : String(err),
    };
  }
}

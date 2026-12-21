import {
  assertEquals,
  assertMatch,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  buildIdempotencyKey,
  buildReminderCopy,
  constantTimeEqual,
  normalizePhilippinePhone,
  sendFcmV1Push,
  sendPhilSms,
  sendResendEmail,
  sendSemaphoreSms,
  shouldSendSms,
  type DuePepReminderCandidate,
} from "./channels.ts";

function makeCandidate(
  overrides: Partial<DuePepReminderCandidate> = {},
): DuePepReminderCandidate {
  return {
    source_type: "pep_dose",
    source_id: "11111111-1111-1111-1111-111111111111",
    user_id: "22222222-2222-2222-2222-222222222222",
    patient_id: "33333333-3333-3333-3333-333333333333",
    patient_uid: "VABC-00123",
    full_name: "Juan Dela Cruz",
    email: "juan@example.com",
    phone: "+63 917 123 4567",
    branch_code: "QC-MAIN",
    branch_name: "VABC Quezon City Main",
    visit_label: "Day 3 Anti-Rabies Booster",
    scheduled_date: "2026-12-22",
    time_slot: "08:30 AM",
    reminder_window: "daily_7am",
    is_urgent: false,
    active_push_tokens: ["fcm-token-1"],
    ...overrides,
  };
}

Deno.test("constantTimeEqual compares strings accurately", () => {
  assertEquals(constantTimeEqual("secret-123", "secret-123"), true);
  assertEquals(constantTimeEqual("secret-123", "secret-124"), false);
  assertEquals(constantTimeEqual("secret-123", "secret-1234"), false);
  assertEquals(constantTimeEqual("", ""), true);
  assertEquals(constantTimeEqual("", "a"), false);
});

Deno.test("normalizePhilippinePhone handles +63, 639, 09, and rejects invalid", () => {
  assertEquals(normalizePhilippinePhone("+63 917 123 4567"), {
    e164NoPlus: "639171234567",
    local09: "09171234567",
  });
  assertEquals(normalizePhilippinePhone("639171234567"), {
    e164NoPlus: "639171234567",
    local09: "09171234567",
  });
  assertEquals(normalizePhilippinePhone("0917-123-4567"), {
    e164NoPlus: "639171234567",
    local09: "09171234567",
  });
  assertEquals(normalizePhilippinePhone("00639171234567"), {
    e164NoPlus: "639171234567",
    local09: "09171234567",
  });
  assertEquals(normalizePhilippinePhone("0281234567"), null);
  assertEquals(normalizePhilippinePhone("12345"), null);
  assertEquals(normalizePhilippinePhone("abc09171234567"), null);
  assertEquals(normalizePhilippinePhone(""), null);
});

Deno.test("buildIdempotencyKey is deterministic", () => {
  const candidate = makeCandidate();
  assertEquals(
    buildIdempotencyKey(candidate, "push"),
    "pep_dose:11111111-1111-1111-1111-111111111111:daily_7am:push:2026-12-22",
  );
  assertEquals(
    buildIdempotencyKey(candidate, "in_app"),
    "pep_dose:11111111-1111-1111-1111-111111111111:daily_7am:in_app:2026-12-22",
  );
});

Deno.test("buildReminderCopy enforces strict GSM-7 ASCII <= 155 chars and escapes HTML", () => {
  const candidate = makeCandidate({
    full_name: "<script>alert(1)</script> Maria",
    visit_label: "Day 7 PEP Dose 💉 — Extremely Long Clinic Visit Label For Testing Truncation",
    branch_name: "Victorio Animal Bite Center — Super Long Branch Name Metro Manila North",
    reminder_window: "overdue_followup",
    is_urgent: true,
  });

  const copy = buildReminderCopy(candidate);
  assertEquals(copy.smsBody.length <= 155, true);
  assertMatch(copy.smsBody, /^[\x20-\x7E]+$/);
  assertEquals(copy.emailHtml.includes("<script>"), false);
  assertEquals(copy.emailHtml.includes("&lt;script&gt;"), true);
});

Deno.test("shouldSendSms enforces urgent-only + no-push-token gating", () => {
  assertEquals(
    shouldSendSms(makeCandidate({ is_urgent: false, active_push_tokens: ["t1"] })),
    false,
  );
  assertEquals(
    shouldSendSms(makeCandidate({ is_urgent: true, active_push_tokens: ["t1"] })),
    true,
  );
  assertEquals(
    shouldSendSms(makeCandidate({ is_urgent: false, active_push_tokens: [] })),
    true,
  );
});

Deno.test("sendFcmV1Push handles success and UNREGISTERED token invalidation", async () => {
  const okFetch = ((_url: string | URL | Request, _init?: RequestInit) =>
    Promise.resolve(
      new Response(JSON.stringify({ name: "projects/p/messages/123" }), {
        status: 200,
      }),
    )) as typeof fetch;

  const okRes = await sendFcmV1Push({
    projectId: "victorio-app",
    accessToken: "oauth-token",
    token: "device-token-1",
    title: "Today: Day 3",
    body: "Visit today",
    isUrgent: true,
    fetchImpl: okFetch,
  });
  assertEquals(okRes, {
    ok: true,
    messageId: "projects/p/messages/123",
    error: null,
    tokenInvalid: false,
  });

  const unregisteredFetch = ((_url: string | URL | Request, _init?: RequestInit) =>
    Promise.resolve(
      new Response(
        JSON.stringify({
          error: {
            code: 404,
            message: "Requested entity was not found.",
            status: "NOT_FOUND",
            details: [{ errorCode: "UNREGISTERED" }],
          },
        }),
        { status: 404 },
      ),
    )) as typeof fetch;

  const badRes = await sendFcmV1Push({
    projectId: "victorio-app",
    accessToken: "oauth-token",
    token: "stale-token",
    title: "Today: Day 3",
    body: "Visit today",
    fetchImpl: unregisteredFetch,
  });
  assertEquals(badRes.ok, false);
  assertEquals(badRes.tokenInvalid, true);
});

Deno.test("sendResendEmail dispatches email via Resend REST API", async () => {
  let capturedUrl = "";
  const mockFetch = ((url: string | URL | Request) => {
    capturedUrl = String(url);
    return Promise.resolve(
      new Response(JSON.stringify({ id: "email_123" }), { status: 200 }),
    );
  }) as typeof fetch;

  const res = await sendResendEmail({
    apiKey: "re_test_123",
    from: "VABC <reminders@victorio.ph>",
    to: "juan@example.com",
    subject: "Today: Day 3",
    html: "<p>Hello</p>",
    text: "Hello",
    fetchImpl: mockFetch,
  });
  assertEquals(capturedUrl, "https://api.resend.com/emails");
  assertEquals(res, { ok: true, messageId: "email_123", error: null });
});

Deno.test("sendPhilSms and sendSemaphoreSms dispatch SMS payloads", async () => {
  const philFetch = (() =>
    Promise.resolve(
      new Response(
        JSON.stringify({ status: "success", data: { uid: "philsms_99" } }),
        { status: 200 },
      ),
    )) as typeof fetch;

  const philRes = await sendPhilSms({
    apiToken: "philsms-token",
    senderId: "VABC",
    recipientE164NoPlus: "639171234567",
    message: "VABC Reminder: Day 3 today.",
    fetchImpl: philFetch,
  });
  assertEquals(philRes, { ok: true, messageId: "philsms_99", error: null });

  const semFetch = (() =>
    Promise.resolve(
      new Response(JSON.stringify([{ message_id: 888123 }]), { status: 200 }),
    )) as typeof fetch;

  const semRes = await sendSemaphoreSms({
    apiKey: "sem-key",
    senderName: "VABC",
    number: "09171234567",
    message: "VABC Reminder: Day 3 today.",
    fetchImpl: semFetch,
  });
  assertEquals(semRes, { ok: true, messageId: "888123", error: null });
});

import crypto from 'node:crypto';
import { z } from 'zod';
import { getSupabaseAdmin, parseBody, sendServerError } from './_adminAuth.js';

const PartnerApplicationSchema = z.object({
  full_name: z
    .string()
    .trim()
    .min(2, 'Full name must be at least 2 characters.')
    .max(120, 'Full name must be at most 120 characters.'),
  gmail: z
    .string()
    .trim()
    .toLowerCase()
    .max(254, 'Email address is too long.')
    .regex(
      /^[a-z0-9.+]+@gmail\.com$/i,
      'A valid @gmail.com address is required so we can send your approval credentials.'
    ),
  phone: z
    .string()
    .trim()
    .max(20, 'Phone number must be at most 20 characters.')
    .refine(
      (val) => val.replace(/\D/g, '').length >= 10,
      'A valid mobile or contact number is required.'
    ),
  partner_type: z.enum(['nurse', 'doctor', 'franchise'], {
    error: 'Partnership type must be nurse, doctor, or franchise.',
  }),
  preferred_branch_id: z.string().trim().max(64).nullish(),
  proposed_location: z.string().trim().max(200).nullish(),
  prc_license_number: z.string().trim().max(40).nullish(),
  message: z.string().trim().max(1500).nullish(),
  turnstile_token: z.string().trim().max(2048).nullish(),
});

function getClientIp(req) {
  const vercelForwarded = req.headers?.['x-vercel-forwarded-for'] || req.headers?.['X-Vercel-Forwarded-For'];
  if (vercelForwarded) {
    const first = String(vercelForwarded).split(',')[0].trim();
    if (first) return first;
  }
  const realIp = req.headers?.['x-real-ip'] || req.headers?.['X-Real-IP'];
  if (realIp) return String(realIp).trim();
  const forwarded = req.headers?.['x-forwarded-for'] || req.headers?.['X-Forwarded-For'];
  if (forwarded) {
    const first = String(forwarded).split(',')[0].trim();
    if (first) return first;
  }
  return req.socket?.remoteAddress || 'unknown';
}

async function verifyTurnstileToken(token, remoteIp, secretKey) {
  const form = new URLSearchParams({
    secret: secretKey,
    response: token,
  });
  if (remoteIp && remoteIp !== 'unknown') {
    form.set('remoteip', remoteIp);
  }
  const resp = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: form.toString(),
  });
  if (!resp.ok) {
    return false;
  }
  const data = await resp.json().catch(() => null);
  if (!data?.success) {
    return false;
  }
  const expectedHost = (process.env.TURNSTILE_EXPECTED_HOSTNAME || '').trim().toLowerCase();
  if (expectedHost) {
    const actualHost = String(data.hostname || '').trim().toLowerCase();
    if (actualHost !== expectedHost) {
      return false;
    }
  }
  return true;
}

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed. Use POST.' });
  }

  const supabaseAdmin = getSupabaseAdmin();
  if (!supabaseAdmin) {
    return res.status(500).json({
      error:
        'Server Supabase credentials (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY) are not configured.',
    });
  }

  try {
    const rawBody = parseBody(req);
    const parsed = PartnerApplicationSchema.safeParse(rawBody);
    if (!parsed.success) {
      const firstIssue = parsed.error.issues?.[0];
      return res.status(400).json({
        error: firstIssue?.message || 'Invalid partner application payload.',
      });
    }

    const {
      full_name: fullName,
      gmail,
      phone,
      partner_type: partnerType,
      preferred_branch_id: rawPreferredBranchId,
      proposed_location: rawProposedLocation,
      prc_license_number: rawPrcLicenseNumber,
      message: rawMessage,
      turnstile_token: turnstileToken,
    } = parsed.data;

    const preferredBranchId = rawPreferredBranchId || null;
    const proposedLocation = rawProposedLocation || null;
    const prcLicenseNumber = rawPrcLicenseNumber || null;
    const message = rawMessage || null;

    if ((partnerType === 'nurse' || partnerType === 'doctor') && !prcLicenseNumber) {
      return res.status(400).json({
        error: 'PRC License Number is required for Nurse and Doctor applicants.',
      });
    }
    if (partnerType === 'franchise' && !proposedLocation) {
      return res.status(400).json({
        error: 'Proposed city or area is required for Franchise / Branch Partner applications.',
      });
    }

    const clientIp = getClientIp(req);
    const isProduction = process.env.VERCEL_ENV === 'production';
    const turnstileSecret = (process.env.TURNSTILE_SECRET_KEY || '').trim();
    if (!turnstileSecret && isProduction) {
      console.error('[public-partner-applications] TURNSTILE_SECRET_KEY is missing in production.');
      return res.status(503).json({
        error: 'Partner application verification service is temporarily unavailable.',
      });
    }
    if (turnstileSecret) {
      if (!turnstileToken) {
        return res.status(400).json({
          error: 'Human verification is required. Please complete the Turnstile check.',
        });
      }
      const verified = await verifyTurnstileToken(turnstileToken, clientIp, turnstileSecret);
      if (!verified) {
        return res.status(400).json({
          error: 'Human verification failed or expired. Please try again.',
        });
      }
    }

    // Server-side rate limiting via Supabase RPC (5 requests / hour per client IP)
    const keyHash = crypto
      .createHash('sha256')
      .update(clientIp)
      .digest('hex');

    const { data: rateRes, error: rateErr } = await supabaseAdmin.rpc('check_public_rate_limit', {
      p_bucket: 'partner_application',
      p_key_hash: keyHash,
      p_limit: 5,
      p_window_secs: 3600,
    });

    if (rateErr) {
      console.error('check_public_rate_limit RPC failed:', rateErr.message);
      if (isProduction) {
        return res.status(503).json({
          error: 'Rate-limit service is temporarily unavailable. Please try again later.',
        });
      }
    } else if (rateRes && rateRes.allowed === false) {
      const resetAtMs = rateRes.reset_at ? Date.parse(rateRes.reset_at) : NaN;
      const retryAfterSecs = Number.isFinite(resetAtMs)
        ? Math.max(1, Math.ceil((resetAtMs - Date.now()) / 1000))
        : 3600;
      res.setHeader('Retry-After', String(retryAfterSecs));
      return res.status(429).json({
        error: 'Too many partnership applications submitted. Please try again later.',
      });
    }

    // Prevent duplicate pending application for the same normalized Gmail
    const { data: existingPending, error: checkErr } = await supabaseAdmin
      .from('partner_applications')
      .select('id, status')
      .eq('gmail', gmail)
      .eq('status', 'pending')
      .limit(1);

    if (checkErr) {
      return sendServerError(res, '[public-partner-applications] duplicate check error:', checkErr, 'Unable to submit partner application.');
    }
    if (existingPending && existingPending.length > 0) {
      return res.status(409).json({
        error:
          'A pending partnership application for this Gmail address already exists. Administration will notify you once reviewed.',
      });
    }

    const { data: created, error: insertErr } = await supabaseAdmin
      .from('partner_applications')
      .insert({
        full_name: fullName,
        gmail,
        phone,
        partner_type: partnerType,
        preferred_branch_id: partnerType === 'franchise' ? null : preferredBranchId,
        proposed_location: partnerType === 'franchise' ? proposedLocation : null,
        prc_license_number: partnerType === 'franchise' ? null : prcLicenseNumber,
        message,
        status: 'pending',
      })
      .select()
      .single();

    if (insertErr) {
      return sendServerError(res, '[public-partner-applications] insert error:', insertErr, 'Unable to submit partner application.');
    }

    return res.status(201).json({ ok: true, application: created });
  } catch (err) {
    return sendServerError(res, '[public-partner-applications] handler error:', err, 'Unable to submit partner application.');
  }
}

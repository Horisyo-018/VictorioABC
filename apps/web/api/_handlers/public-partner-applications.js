import { getSupabaseAdmin, parseBody } from './_adminAuth.js';

const ALLOWED_PARTNER_TYPES = ['nurse', 'doctor', 'franchise'];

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
    const body = parseBody(req);
    const fullName = String(body.full_name || '').trim();
    const gmail = String(body.gmail || '').trim().toLowerCase();
    const phone = String(body.phone || '').trim();
    const partnerType = String(body.partner_type || '').trim().toLowerCase();
    const preferredBranchId = body.preferred_branch_id
      ? String(body.preferred_branch_id).trim()
      : null;
    const proposedLocation = body.proposed_location
      ? String(body.proposed_location).trim()
      : null;
    const prcLicenseNumber = body.prc_license_number
      ? String(body.prc_license_number).trim()
      : null;
    const message = body.message ? String(body.message).trim() : null;

    if (!fullName) {
      return res.status(400).json({ error: 'Full name is required.' });
    }
    if (!/^[^\s@]+@gmail\.com$/i.test(gmail)) {
      return res.status(400).json({
        error: 'A valid @gmail.com address is required so we can send your approval credentials.',
      });
    }
    if (!phone || phone.replace(/\D/g, '').length < 10) {
      return res.status(400).json({ error: 'A valid mobile or contact number is required.' });
    }
    if (!ALLOWED_PARTNER_TYPES.includes(partnerType)) {
      return res.status(400).json({
        error: 'Partnership type must be nurse, doctor, or franchise.',
      });
    }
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

    // Prevent duplicate pending application for the same Gmail
    const { data: existingPending, error: checkErr } = await supabaseAdmin
      .from('partner_applications')
      .select('id, status')
      .ilike('gmail', gmail)
      .eq('status', 'pending')
      .limit(1);

    if (checkErr) {
      return res.status(500).json({ error: checkErr.message });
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
      return res.status(500).json({ error: insertErr.message });
    }

    return res.status(201).json({ ok: true, application: created });
  } catch (err) {
    return res.status(500).json({
      error: err?.message || 'Unable to submit partner application.',
    });
  }
}

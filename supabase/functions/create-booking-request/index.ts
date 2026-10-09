import { createClient } from 'jsr:@supabase/supabase-js@2';
import { getAccessToken, sendFcmV1 } from '../_shared/fcm.ts';

// Public, unauthenticated endpoint (verify_jwt=false) — this IS the anon
// write path for the public booking form. Custom protections replace what
// an RLS anon-INSERT policy alone couldn't easily enforce: a honeypot field,
// per-IP-per-studio rate limiting, and input validation. The service role
// is used only internally, never exposed to the client.
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

const RATE_LIMIT_MAX = 3;
const RATE_LIMIT_WINDOW_HOURS = 1;

// The booking page resizes to max 1600px JPEG before sending, so real
// payloads are ~200-500KB; this cap (~4MB decoded) is a hard backstop
// against abuse, not a normal-path limit.
const PHOTO_BASE64_MAX_CHARS = 5_400_000;

// Channel tag. Free-form by design (channels change), but this is a public
// endpoint so the value is clamped and stripped of anything but a plain
// slug before it reaches the database.
const SOURCE_MAX_CHARS = 40;

function sanitizeSource(raw: unknown): string | null {
  if (typeof raw !== 'string') return null;
  const cleaned = raw.trim().toLowerCase().replace(/[^a-z0-9_-]/g, '');
  if (cleaned === '') return null;
  return cleaned.slice(0, SOURCE_MAX_CHARS);
}

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function hashIp(ip: string): Promise<string> {
  const data = new TextEncoder().encode(ip);
  const hashBuffer = await crypto.subtle.digest('SHA-256', data);
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

function decodeBase64Image(input: string): Uint8Array | null {
  try {
    const raw = input.includes(',') ? input.slice(input.indexOf(',') + 1) : input;
    const binary = atob(raw);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
    return bytes;
  } catch {
    return null;
  }
}

// Push notification is a side effect of a new booking request — a failure
// here (missing Vault secret, no registered devices, FCM error) must never
// sink the booking request itself, same discipline as the aftercare/reminder
// email flow elsewhere in this project.
async function notifyStudioOfNewRequest(
  supabase: ReturnType<typeof createClient>,
  studioId: string,
  customerName: string,
): Promise<void> {
  try {
    const { data: secretJson, error: secretError } = await supabase.rpc(
      'get_vault_secret',
      { secret_name: 'fcm_service_account_json' },
    );
    if (secretError || !secretJson) return;

    const { data: tokens } = await supabase
      .from('device_tokens')
      .select('token')
      .eq('studio_id', studioId);
    if (!tokens || tokens.length === 0) return;

    const serviceAccount = JSON.parse(secretJson as string);
    const accessToken = await getAccessToken(serviceAccount);
    const title = 'Yeni Randevu Talebi';
    const body = `${customerName} yeni bir randevu talebinde bulundu.`;

    await Promise.all(
      tokens.map((t: { token: string }) =>
        sendFcmV1(serviceAccount.project_id, accessToken, t.token, title, body).catch(
          (e) => console.error('FCM send failed for a token:', e),
        )
      ),
    );
  } catch (e) {
    console.error('Push notification step failed:', e);
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ error: 'Invalid JSON body' }, 400);
  }

  // Honeypot: bots fill every field including hidden ones. Pretend success
  // without doing anything so the bot doesn't learn it was detected.
  if (typeof body.website === 'string' && body.website.trim() !== '') {
    return jsonResponse({ success: true }, 200);
  }

  const studioSlug = typeof body.studio_slug === 'string' ? body.studio_slug.trim() : '';
  const customerName = typeof body.customer_name === 'string' ? body.customer_name.trim() : '';
  const customerEmail = typeof body.customer_email === 'string' ? body.customer_email.trim() : '';
  const customerPhone = typeof body.customer_phone === 'string' ? body.customer_phone.trim() : '';
  const tattooDescription = typeof body.tattoo_description === 'string' ? body.tattoo_description.trim() : '';
  const preferredDate = typeof body.preferred_date === 'string' && body.preferred_date.trim() !== ''
    ? body.preferred_date.trim()
    : null;
  const photoBase64 = typeof body.photo_base64 === 'string' && body.photo_base64.trim() !== ''
    ? body.photo_base64.trim()
    : null;
  const source = sanitizeSource(body.source);

  // Name, phone, email and description are required (user decision
  // 2026-07-05); only the preferred date and photo stay optional.
  if (!studioSlug) return jsonResponse({ error: 'Missing studio_slug' }, 400);
  if (customerName.length < 2) return jsonResponse({ error: 'Name is required' }, 400);
  if (customerPhone.length < 5) return jsonResponse({ error: 'Phone is required' }, 400);
  if (!customerEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(customerEmail)) {
    return jsonResponse({ error: 'A valid email is required' }, 400);
  }
  if (tattooDescription.length < 5) return jsonResponse({ error: 'Description is required' }, 400);
  if (customerName.length > 200 || tattooDescription.length > 2000 || customerPhone.length > 30 || customerEmail.length > 200) {
    return jsonResponse({ error: 'Input too long' }, 400);
  }
  if (photoBase64 && photoBase64.length > PHOTO_BASE64_MAX_CHARS) {
    return jsonResponse({ error: 'Photo too large' }, 400);
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const { data: studio, error: studioError } = await supabase
    .from('studios')
    .select('id, name')
    .eq('slug', studioSlug)
    .maybeSingle();

  if (studioError || !studio) {
    return jsonResponse({ error: 'Studio not found' }, 404);
  }

  const ip = req.headers.get('x-forwarded-for')?.split(',')[0].trim()
    || req.headers.get('cf-connecting-ip')
    || 'unknown';
  const ipHash = await hashIp(ip);

  const windowStart = new Date(Date.now() - RATE_LIMIT_WINDOW_HOURS * 60 * 60 * 1000).toISOString();
  const { count, error: countError } = await supabase
    .from('booking_request_log')
    .select('id', { count: 'exact', head: true })
    .eq('studio_id', studio.id)
    .eq('ip_hash', ipHash)
    .gte('created_at', windowStart);

  if (countError) {
    return jsonResponse({ error: 'Internal error' }, 500);
  }

  if ((count ?? 0) >= RATE_LIMIT_MAX) {
    return jsonResponse({ error: 'Too many requests. Please try again later.' }, 429);
  }

  // Optional tattoo reference photo → private tattoo-photos bucket. Upload
  // failures never sink the request itself — it's saved photoless instead.
  let photoPath: string | null = null;
  if (photoBase64) {
    const bytes = decodeBase64Image(photoBase64);
    if (bytes && bytes.length > 0) {
      const path = `requests/${crypto.randomUUID()}.jpg`;
      const { error: uploadError } = await supabase.storage
        .from('tattoo-photos')
        .upload(path, bytes, { contentType: 'image/jpeg' });
      if (!uploadError) {
        photoPath = path;
      } else {
        console.error('Photo upload failed:', uploadError.message);
      }
    }
  }

  const { error: insertError } = await supabase.from('appointment_requests').insert({
    studio_id: studio.id,
    customer_name: customerName,
    customer_email: customerEmail,
    customer_phone: customerPhone,
    tattoo_description: tattooDescription,
    preferred_date: preferredDate,
    status: 'pending',
    photo_path: photoPath,
    source: source,
  });

  if (insertError) {
    return jsonResponse({ error: 'Could not submit request' }, 500);
  }

  await supabase.from('booking_request_log').insert({
    studio_id: studio.id,
    ip_hash: ipHash,
  });

  await notifyStudioOfNewRequest(supabase, studio.id, customerName);

  return jsonResponse({ success: true, studio_name: studio.name }, 200);
});

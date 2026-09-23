import { createClient } from 'jsr:@supabase/supabase-js@2';

// Public, unauthenticated endpoint (verify_jwt=false) — this is the anon
// write path for the landing page's waitlist form. Same defence-in-depth as
// create-booking-request: honeypot field, per-IP rate limiting, strict input
// validation, and the service role used only inside the function.
//
// Nothing is ever read back through this endpoint. It only writes, and it
// deliberately returns the same success response whether the address was new
// or already on the list, so the list cannot be probed for membership.
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

const RATE_LIMIT_MAX = 5;
const RATE_LIMIT_WINDOW_HOURS = 1;

const EMAIL_MAX_CHARS = 320;
const STUDIO_NAME_MAX_CHARS = 120;
const SOURCE_MAX_CHARS = 40;

// Intentionally loose. Strict RFC-5322 matching rejects valid addresses and
// buys nothing here: the real confirmation is that a human reads the mail we
// eventually send. This only rules out obvious junk.
const EMAIL_PATTERN = /^[^@\s]+@[^@\s.]+\.[^@\s]+$/;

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

function sanitizeSource(raw: unknown): string | null {
  if (typeof raw !== 'string') return null;
  const cleaned = raw.trim().toLowerCase().replace(/[^a-z0-9_-]/g, '');
  if (cleaned === '') return null;
  return cleaned.slice(0, SOURCE_MAX_CHARS);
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

  // Honeypot: hidden in CSS, so only bots fill it. Answer 200 rather than an
  // error — a bot that gets a clear rejection learns to retry without it.
  if (typeof body.website === 'string' && body.website.trim() !== '') {
    return jsonResponse({ success: true }, 200);
  }

  // Lowercased before anything else: the unique constraint is on the plain
  // column, so normalisation has to happen here or the same person signing up
  // with different capitalisation lands twice.
  const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
  if (!email || email.length > EMAIL_MAX_CHARS || !EMAIL_PATTERN.test(email)) {
    return jsonResponse({ error: 'invalid_email' }, 400);
  }

  const studioNameRaw = typeof body.studio_name === 'string' ? body.studio_name.trim() : '';
  const studioName = studioNameRaw === ''
    ? null
    : studioNameRaw.slice(0, STUDIO_NAME_MAX_CHARS);

  const source = sanitizeSource(body.source);

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  // x-forwarded-for is the only IP the platform gives an Edge Function. It is
  // spoofable, so this is a speed bump against casual abuse, not a security
  // boundary — which is exactly why the raw value is never stored, only its
  // hash.
  const forwarded = req.headers.get('x-forwarded-for') ?? '';
  const ip = forwarded.split(',')[0]?.trim() || 'unknown';
  const ipHash = await hashIp(ip);

  const windowStart = new Date(
    Date.now() - RATE_LIMIT_WINDOW_HOURS * 60 * 60 * 1000,
  ).toISOString();

  const { count } = await supabase
    .from('waitlist_signup_log')
    .select('id', { count: 'exact', head: true })
    .eq('ip_hash', ipHash)
    .gte('created_at', windowStart);

  if ((count ?? 0) >= RATE_LIMIT_MAX) {
    return jsonResponse({ error: 'rate_limited' }, 429);
  }

  const { error } = await supabase
    .from('waitlist_signups')
    .upsert(
      { email, studio_name: studioName, source },
      { onConflict: 'email', ignoreDuplicates: true },
    );

  if (error) {
    console.error('waitlist insert failed:', error.message);
    return jsonResponse({ error: 'insert_failed' }, 500);
  }

  await supabase.from('waitlist_signup_log').insert({ ip_hash: ipHash });

  return jsonResponse({ success: true }, 200);
});

import { createClient } from 'jsr:@supabase/supabase-js@2';

// Purely informational invite email — no link/token. The app has no
// deep-link infrastructure (no custom URL scheme, no Info.plist/manifest
// entry) so we deliberately avoid Supabase's magic-link invite flow.
// Linking happens server-side: when the invited person later signs up
// normally with the same email, the handle_new_user trigger matches it
// against a pending (user_id IS NULL) artists row and attaches them to the
// inviting studio instead of creating a new one.
const RESEND_API_URL = 'https://api.resend.com/emails';

// Verified Resend domain (inkflowpro.studio, verified 2026-07-03) — keep in
// sync with send-appointment-reminders' FROM_ADDRESS.
const FROM_ADDRESS = 'InkFlow <no-reply@inkflowpro.studio>';

function emailContent(locale: 'tr' | 'en', studioName: string) {
  if (locale === 'tr') {
    return {
      subject: `${studioName} stüdyosuna davet edildiniz — InkFlow`,
      html: `<p>Merhaba,</p>` +
        `<p><strong>${studioName}</strong> stüdyosuna InkFlow üzerinde personel olarak davet edildiniz.</p>` +
        `<p>Katılmak için InkFlow uygulamasını indirin ve <strong>bu email adresiyle</strong> kayıt olun — hesabınız otomatik olarak bu stüdyoya bağlanacaktır.</p>` +
        `<p>Görüşmek üzere!</p>`,
    };
  }
  return {
    subject: `You've been invited to join ${studioName} — InkFlow`,
    html: `<p>Hi,</p>` +
      `<p>You've been invited to join <strong>${studioName}</strong> as staff on InkFlow.</p>` +
      `<p>To join, download the InkFlow app and sign up using <strong>this email address</strong> — your account will be linked to this studio automatically.</p>` +
      `<p>See you soon!</p>`,
  };
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), { status: 405 });
  }

  let body: { email?: string; name?: string };
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: 'Invalid JSON body' }), { status: 400 });
  }

  const email = body.email?.trim();
  const name = body.name?.trim();
  if (!email || !name) {
    return new Response(JSON.stringify({ error: 'email and name are required' }), { status: 400 });
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Missing Authorization header' }), { status: 401 });
  }

  // Caller-scoped client: forwards the requesting user's own JWT so that
  // invite_artist's internal current_user_role()/current_studio_id() checks
  // resolve to the real caller, not a service account. This is the actual
  // authorization boundary — the Edge Function itself does no role check.
  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data: artist, error: inviteError } = await callerClient.rpc('invite_artist', {
    target_email: email,
    target_name: name,
  });

  if (inviteError) {
    const message = inviteError.message ?? 'Failed to invite artist';
    const status = message.includes('Only studio owners') ? 403
      : message.includes('already been invited') ? 409
      : 400;
    return new Response(JSON.stringify({ error: message }), { status });
  }

  // Studio name for the email — safe to read via the caller's own client,
  // RLS already scopes it to their studio.
  const { data: studio } = await callerClient
    .from('studios')
    .select('name, currency')
    .single();

  // Vault access requires service_role (PostgREST never exposes the vault
  // schema; get_vault_secret is a SECURITY DEFINER bridge granted only to
  // service_role) — same pattern as send-appointment-reminders.
  const serviceClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );
  const { data: resendApiKey } = await serviceClient.rpc('get_vault_secret', { secret_name: 'resend_api_key' });

  let emailSent = false;
  if (resendApiKey && studio) {
    const locale = studio.currency === 'TRY' ? 'tr' : 'en';
    const { subject, html } = emailContent(locale, studio.name);

    const resendRes = await fetch(RESEND_API_URL, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ from: FROM_ADDRESS, to: email, subject, html }),
    });
    emailSent = resendRes.ok;
    if (!resendRes.ok) {
      const errBody = await resendRes.text();
      console.error('Resend send failed:', resendRes.status, errBody);
    }
  }

  return new Response(
    JSON.stringify({ success: true, artist, emailSent }),
    { status: 200, headers: { 'Content-Type': 'application/json' } },
  );
});

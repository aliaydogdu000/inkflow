import { createClient } from 'jsr:@supabase/supabase-js@2';
import { getAccessToken, sendFcmV1 } from '../_shared/fcm.ts';

// NOT truly public despite verify_jwt=false — authentication is the shared
// x-cron-secret check, same pattern as send-aftercare. The only caller is
// the trg_change_request_*_notify DB triggers (pg_net): a new request pushes
// to the studio's owners, a decision pushes back to whoever asked.
//
// Push is a side effect. Nothing here can fail the request or the
// decision — the trigger fires after the row is written and pg_net does
// not wait for the answer.

interface RequestRow {
  id: string;
  studio_id: string;
  requested_by: string;
  status: string;
  appointments: { customers: { name: string } | null } | null;
  studios: { currency: string } | null;
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

function message(
  event: 'created' | 'decided',
  status: string,
  locale: 'tr' | 'en',
  requester: string,
  customer: string,
): { title: string; body: string } {
  if (event === 'created') {
    return locale === 'tr'
      ? {
        title: 'Değişiklik talebi',
        body: `${requester}, ${customer} randevusu için değişiklik onayı bekliyor.`,
      }
      : {
        title: 'Change request',
        body: `${requester} is waiting for approval to change ${customer}'s appointment.`,
      };
  }
  const approved = status === 'approved';
  return locale === 'tr'
    ? {
      title: approved ? 'Talebin onaylandı' : 'Talebin reddedildi',
      body: approved
        ? `${customer} randevusundaki değişiklik uygulandı.`
        : `${customer} randevusundaki değişiklik uygulanmadı.`,
    }
    : {
      title: approved ? 'Request approved' : 'Request declined',
      body: approved
        ? `The change to ${customer}'s appointment has been applied.`
        : `The change to ${customer}'s appointment was not applied.`,
    };
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const { data: cronSecret } = await supabase.rpc('get_vault_secret', { secret_name: 'cron_secret' });
  if (!cronSecret || req.headers.get('x-cron-secret') !== cronSecret) {
    return json({ error: 'Unauthorized' }, 401);
  }

  let body: { request_id?: string; event?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: 'Invalid JSON body' }, 400);
  }
  const event = body.event;
  if (!body.request_id || (event !== 'created' && event !== 'decided')) {
    return json({ error: 'request_id and event (created|decided) are required' }, 400);
  }

  const { data: request, error } = await supabase
    .from('appointment_change_requests')
    .select('id, studio_id, requested_by, status, appointments(customers(name)), studios(currency)')
    .eq('id', body.request_id)
    .maybeSingle() as unknown as { data: RequestRow | null; error: unknown };
  if (error) return json({ error: 'Failed to query request' }, 500);
  // Withdrawn before the call landed: nothing to say.
  if (!request) return json({ sent: false, reason: 'not_found' });

  // Who hears about it: owners for a new request (never the requester, in
  // case an owner files one), the requester for a decision.
  let recipients: string[];
  if (event === 'created') {
    if (request.status !== 'pending') return json({ sent: false, reason: 'already_decided' });
    const { data: owners } = await supabase
      .from('artists')
      .select('user_id')
      .eq('studio_id', request.studio_id)
      .eq('role', 'owner')
      .not('user_id', 'is', null);
    recipients = (owners ?? [])
      .map((o: { user_id: string }) => o.user_id)
      .filter((id: string) => id !== request.requested_by);
  } else {
    if (request.status === 'pending') return json({ sent: false, reason: 'still_pending' });
    recipients = [request.requested_by];
  }
  if (recipients.length === 0) return json({ sent: false, reason: 'no_recipients' });

  const { data: tokens } = await supabase
    .from('device_tokens')
    .select('token')
    .eq('studio_id', request.studio_id)
    .in('user_id', recipients);
  if (!tokens || tokens.length === 0) return json({ sent: false, reason: 'no_devices' });

  const { data: secretJson } = await supabase.rpc('get_vault_secret', {
    secret_name: 'fcm_service_account_json',
  });
  if (!secretJson) return json({ error: 'fcm_service_account_json not configured' }, 500);

  const { data: requester } = await supabase
    .from('artists')
    .select('name')
    .eq('user_id', request.requested_by)
    .eq('studio_id', request.studio_id)
    .maybeSingle();

  const locale = request.studios?.currency === 'TRY' ? 'tr' : 'en';
  const { title, body: text } = message(
    event,
    request.status,
    locale,
    (requester as { name: string } | null)?.name ?? (locale === 'tr' ? 'Bir personel' : 'A staff member'),
    request.appointments?.customers?.name ?? (locale === 'tr' ? 'bir müşteri' : 'a customer'),
  );

  try {
    const serviceAccount = JSON.parse(secretJson as string);
    const accessToken = await getAccessToken(serviceAccount);
    const results = await Promise.all(
      tokens.map((t: { token: string }) =>
        sendFcmV1(serviceAccount.project_id, accessToken, t.token, title, text).catch((e) => {
          console.error('FCM send failed for a token:', e);
          return false;
        })
      ),
    );
    return json({ sent: results.filter(Boolean).length });
  } catch (e) {
    console.error('Push notification step failed:', e);
    return json({ sent: false, reason: 'fcm_failed' });
  }
});

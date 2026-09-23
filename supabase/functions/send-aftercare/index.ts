import { createClient } from 'jsr:@supabase/supabase-js@2';

// NOT truly public despite verify_jwt=false — authentication is the shared
// x-cron-secret check, same pattern as send-appointment-reminders. The only
// caller is the trg_appointment_completed_aftercare DB trigger (pg_net),
// which fills the header from Vault at call time.
const RESEND_API_URL = 'https://api.resend.com/emails';

// Verified Resend domain (inkflowpro.studio) — keep in sync with the other
// two email functions.
const FROM_ADDRESS = 'InkFlow <no-reply@inkflowpro.studio>';

interface AftercareRow {
  id: string;
  status: string;
  aftercare_sent_at: string | null;
  customers: { name: string; email: string | null } | null;
  studios: { name: string; currency: string } | null;
}

function emailContent(locale: 'tr' | 'en', customerName: string, studioName: string) {
  if (locale === 'tr') {
    return {
      subject: `Dövme Bakım Talimatları — ${studioName}`,
      html: `<p>Merhaba ${customerName},</p>` +
        `<p><strong>${studioName}</strong>'ı tercih ettiğiniz için teşekkürler! Yeni dövmenizin en iyi şekilde iyileşmesi için lütfen aşağıdaki talimatlara uyun:</p>` +
        `<ul>` +
        `<li>Bandajı/koruyucu filmi sanatçınızın önerdiği süre sonunda (genellikle 3-5 saat) çıkarın.</li>` +
        `<li>Dövmenizi günde 2-3 kez ılık su ve kokusuz sabunla nazikçe yıkayıp temiz bir havluyla kurulayın.</li>` +
        `<li>İnce bir tabaka kokusuz nemlendirici/bakım kremi uygulayın — kalın katman sürmeyin.</li>` +
        `<li>2-4 hafta boyunca doğrudan güneş, havuz, deniz ve saunadan uzak durun.</li>` +
        `<li>Kaşımayın ve kabukları koparmayın — kendiliğinden dökülmelerine izin verin.</li>` +
        `<li>Aşırı kızarıklık, şişlik veya akıntı gibi enfeksiyon belirtileri görürseniz hemen bize ulaşın.</li>` +
        `</ul>` +
        `<p>Sorularınız için stüdyomuza her zaman yazabilirsiniz. Sağlıklı günler!</p>`,
    };
  }
  return {
    subject: `Tattoo Aftercare Instructions — ${studioName}`,
    html: `<p>Hi ${customerName},</p>` +
      `<p>Thank you for choosing <strong>${studioName}</strong>! To help your new tattoo heal beautifully, please follow these instructions:</p>` +
      `<ul>` +
      `<li>Remove the bandage/protective film after the time your artist recommended (usually 3-5 hours).</li>` +
      `<li>Gently wash the tattoo 2-3 times a day with lukewarm water and fragrance-free soap, then pat dry with a clean towel.</li>` +
      `<li>Apply a thin layer of fragrance-free moisturizer/aftercare cream — avoid thick layers.</li>` +
      `<li>Avoid direct sun, pools, sea water and saunas for 2-4 weeks.</li>` +
      `<li>Do not scratch or pick at scabs — let them fall off naturally.</li>` +
      `<li>Contact us immediately if you notice signs of infection such as excessive redness, swelling or discharge.</li>` +
      `</ul>` +
      `<p>Feel free to reach out to the studio with any questions. Happy healing!</p>`,
  };
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), { status: 405 });
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const { data: cronSecret } = await supabase.rpc('get_vault_secret', { secret_name: 'cron_secret' });
  const providedSecret = req.headers.get('x-cron-secret');
  if (!cronSecret || providedSecret !== cronSecret) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 });
  }

  let body: { appointment_id?: string };
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: 'Invalid JSON body' }), { status: 400 });
  }
  const appointmentId = body.appointment_id;
  if (!appointmentId) {
    return new Response(JSON.stringify({ error: 'appointment_id is required' }), { status: 400 });
  }

  const { data: appt, error } = await supabase
    .from('appointments')
    .select('id, status, aftercare_sent_at, customers(name, email), studios(name, currency)')
    .eq('id', appointmentId)
    .maybeSingle() as unknown as { data: AftercareRow | null; error: unknown };

  if (error) {
    return new Response(JSON.stringify({ error: 'Failed to query appointment' }), { status: 500 });
  }
  if (!appt) {
    return new Response(JSON.stringify({ error: 'Appointment not found' }), { status: 404 });
  }

  // Tolerate trigger races / status flip-flops silently: this function is
  // fire-and-forget from the DB's perspective.
  if (appt.status !== 'completed') {
    return new Response(JSON.stringify({ sent: false, reason: 'not_completed' }), { status: 200 });
  }
  if (appt.aftercare_sent_at !== null) {
    return new Response(JSON.stringify({ sent: false, reason: 'already_sent' }), { status: 200 });
  }
  const email = appt.customers?.email;
  if (!email) {
    return new Response(JSON.stringify({ sent: false, reason: 'no_email' }), { status: 200 });
  }

  const { data: resendApiKey } = await supabase.rpc('get_vault_secret', { secret_name: 'resend_api_key' });
  if (!resendApiKey) {
    return new Response(JSON.stringify({ error: 'resend_api_key not configured' }), { status: 500 });
  }

  const locale = appt.studios?.currency === 'TRY' ? 'tr' : 'en';
  const { subject, html } = emailContent(locale, appt.customers?.name ?? '', appt.studios?.name ?? '');

  const resendRes = await fetch(RESEND_API_URL, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${resendApiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ from: FROM_ADDRESS, to: email, subject, html }),
  });

  if (!resendRes.ok) {
    const errBody = await resendRes.text();
    console.error('Resend send failed:', resendRes.status, errBody);
    return new Response(JSON.stringify({ sent: false, reason: 'resend_failed' }), { status: 200 });
  }

  await supabase
    .from('appointments')
    .update({ aftercare_sent_at: new Date().toISOString() })
    .eq('id', appointmentId);

  return new Response(JSON.stringify({ sent: true }), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  });
});

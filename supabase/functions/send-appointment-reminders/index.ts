import { createClient } from 'jsr:@supabase/supabase-js@2';

// NOT truly public despite verify_jwt=false — authentication is a custom
// shared-secret check (x-cron-secret header) instead of a Supabase JWT,
// because the only caller is the pg_cron job (see the
// schedule_appointment_reminders migration), and pg_cron can't easily mint
// a Supabase JWT. Both this function and the cron job read the same secret
// from Supabase Vault at runtime (via the get_vault_secret RPC — PostgREST
// never exposes the vault schema directly), so it's never embedded in
// source or in a migration file.
const RESEND_API_URL = 'https://api.resend.com/emails';

// Verified Resend domain (inkflowpro.studio, verified 2026-07-03) — keep in
// sync with invite-artist's FROM_ADDRESS.
const FROM_ADDRESS = 'InkFlow <no-reply@inkflowpro.studio>';

interface ReminderRow {
  id: string;
  appointment_date: string;
  customers: { name: string; email: string | null } | null;
  studios: { name: string; currency: string } | null;
}

// Two reminders per appointment. The cron runs hourly, so each window is
// at least an hour wide: every appointment falls inside exactly one run's
// window, and the per-kind *_sent_at stamp stops a second send if two do.
type ReminderKind = 'day' | 'hour';

const WINDOWS: Record<ReminderKind, { fromMin: number; toMin: number; column: string }> = {
  day: { fromMin: 23 * 60, toMin: 25 * 60, column: 'reminder_sent_at' },
  hour: { fromMin: 30, toMin: 90, column: 'reminder_1h_sent_at' },
};

// The Edge runtime runs in UTC, and toLocaleTimeString without a timeZone
// printed the appointment in UTC: a 14:00 booking in Istanbul arrived as
// "11:00". Studios have no time zone column yet, so it is inferred from the
// currency, the same way the email language already is.
function timeZoneFor(currency: string | undefined): string {
  switch (currency) {
    case 'TRY':
      return 'Europe/Istanbul';
    case 'EUR':
      return 'Europe/Berlin';
    case 'USD':
      return 'America/New_York';
    default:
      return 'UTC';
  }
}

function emailContent(
  kind: ReminderKind,
  locale: 'tr' | 'en',
  customerName: string,
  studioName: string,
  dateStr: string,
  timeStr: string,
) {
  if (locale === 'tr') {
    if (kind === 'hour') {
      return {
        subject: `Randevunuz yaklaşık 1 saat sonra — ${studioName}`,
        html: `<p>Merhaba ${customerName},</p>` +
          `<p><strong>${studioName}</strong> stüdyosundaki randevunuza yaklaşık bir saat kaldı:</p>` +
          `<p>⏰ ${timeStr}</p>` +
          `<p>Görüşmek üzere!</p>`,
      };
    }
    return {
      subject: `Randevu Hatırlatması — ${studioName}`,
      html: `<p>Merhaba ${customerName},</p>` +
        `<p><strong>${studioName}</strong> stüdyosundaki randevunuzu hatırlatmak isteriz:</p>` +
        `<p>📅 ${dateStr} — ⏰ ${timeStr}</p>` +
        `<p>Görüşmek üzere!</p>`,
    };
  }
  if (kind === 'hour') {
    return {
      subject: `Your appointment is in about an hour — ${studioName}`,
      html: `<p>Hi ${customerName},</p>` +
        `<p>Your appointment at <strong>${studioName}</strong> starts in about an hour:</p>` +
        `<p>⏰ ${timeStr}</p>` +
        `<p>See you soon!</p>`,
    };
  }
  return {
    subject: `Appointment Reminder — ${studioName}`,
    html: `<p>Hi ${customerName},</p>` +
      `<p>This is a reminder for your upcoming appointment at <strong>${studioName}</strong>:</p>` +
      `<p>📅 ${dateStr} — ⏰ ${timeStr}</p>` +
      `<p>See you soon!</p>`,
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

  const { data: resendApiKey } = await supabase.rpc('get_vault_secret', { secret_name: 'resend_api_key' });
  if (!resendApiKey) {
    return new Response(JSON.stringify({ error: 'resend_api_key not configured in Vault yet' }), { status: 500 });
  }

  const results: Record<string, { sent: number; skippedNoEmail: number; failed: number; total: number }> = {};

  for (const kind of ['day', 'hour'] as ReminderKind[]) {
    const { fromMin, toMin, column } = WINDOWS[kind];
    const windowStart = new Date(Date.now() + fromMin * 60 * 1000).toISOString();
    const windowEnd = new Date(Date.now() + toMin * 60 * 1000).toISOString();

    const { data: appointments, error } = await supabase
      .from('appointments')
      .select('id, appointment_date, customers(name, email), studios(name, currency)')
      .eq('status', 'confirmed')
      .is(column, null)
      .gte('appointment_date', windowStart)
      .lte('appointment_date', windowEnd) as unknown as { data: ReminderRow[] | null; error: unknown };

    if (error) {
      return new Response(JSON.stringify({ error: `Failed to query appointments (${kind})` }), { status: 500 });
    }

    let sent = 0;
    let skippedNoEmail = 0;
    let failed = 0;

    for (const appt of appointments ?? []) {
      const email = appt.customers?.email;
      if (!email) {
        skippedNoEmail++;
        continue;
      }

      const locale = appt.studios?.currency === 'TRY' ? 'tr' : 'en';
      const timeZone = timeZoneFor(appt.studios?.currency);
      const date = new Date(appt.appointment_date);
      const dateStr = date.toLocaleDateString(locale === 'tr' ? 'tr-TR' : 'en-US', {
        year: 'numeric', month: 'long', day: 'numeric', timeZone,
      });
      const timeStr = date.toLocaleTimeString(locale === 'tr' ? 'tr-TR' : 'en-US', {
        hour: '2-digit', minute: '2-digit', timeZone,
      });

      const { subject, html } = emailContent(
        kind,
        locale,
        appt.customers?.name ?? '',
        appt.studios?.name ?? '',
        dateStr,
        timeStr,
      );

      const resendRes = await fetch(RESEND_API_URL, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${resendApiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ from: FROM_ADDRESS, to: email, subject, html }),
      });

      if (resendRes.ok) {
        await supabase
          .from('appointments')
          .update({ [column]: new Date().toISOString() })
          .eq('id', appt.id);
        sent++;
      } else {
        failed++;
      }
    }

    results[kind] = { sent, skippedNoEmail, failed, total: (appointments ?? []).length };
  }

  return new Response(
    JSON.stringify(results),
    { status: 200, headers: { 'Content-Type': 'application/json' } },
  );
});

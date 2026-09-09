alter table public.appointments
  add column if not exists aftercare_sent_at timestamptz;

create or replace function public.notify_appointment_completed()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform net.http_post(
    url := 'https://qzchujgzsurrlgjwungd.supabase.co/functions/v1/send-aftercare',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')
    ),
    body := jsonb_build_object('appointment_id', new.id)
  );
  return new;
end;
$$;

revoke all on function public.notify_appointment_completed() from public, anon, authenticated;

create trigger trg_appointment_completed_aftercare
after update of status on public.appointments
for each row
when (new.status = 'completed'
      and old.status is distinct from 'completed'
      and new.aftercare_sent_at is null)
execute function public.notify_appointment_completed();;

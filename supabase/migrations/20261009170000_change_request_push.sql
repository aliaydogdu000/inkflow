-- Değişiklik talebinde anlık bildirim — ROADMAP "Kalan rakip farkları"
-- madde 5'in açığı.
--
-- Yeni talep stüdyo sahiplerine, karar (onay/ret) talebi açan kişiye push
-- olarak gider. Gönderimi notify-change-request Edge Function'ı yapar; bu
-- tetikleyici yalnız pg_net ile onu çağırır (send-aftercare ile aynı
-- desen: x-cron-secret Vault'tan okunur). pg_net cevabı beklemez, yani
-- bildirim hatası talebi ya da kararı hiçbir zaman geri almaz.

create or replace function public.notify_change_request()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform net.http_post(
    url := 'https://qzchujgzsurrlgjwungd.supabase.co/functions/v1/notify-change-request',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')
    ),
    body := jsonb_build_object(
      'request_id', new.id,
      'event', case when tg_op = 'INSERT' then 'created' else 'decided' end
    )
  );
  return new;
end;
$$;

revoke all on function public.notify_change_request() from public, anon, authenticated;

drop trigger if exists trg_change_request_created_notify on public.appointment_change_requests;
create trigger trg_change_request_created_notify
  after insert on public.appointment_change_requests
  for each row execute function public.notify_change_request();

drop trigger if exists trg_change_request_decided_notify on public.appointment_change_requests;
create trigger trg_change_request_decided_notify
  after update of status on public.appointment_change_requests
  for each row
  when (old.status = 'pending' and new.status <> 'pending')
  execute function public.notify_change_request();

-- 1 saat önce ikinci hatırlatma — ROADMAP "Rakiplerden çıkan iş sırası"
-- madde 3. send-appointment-reminders artık iki pencereye bakıyor (24 saat
-- ve 1 saat); her birinin kendi "gönderildi" damgası var.
alter table public.appointments
  add column if not exists reminder_1h_sent_at timestamptz;

-- Randevu başka bir saate alınınca iki hatırlatma da yeniden gönderilebilir
-- olmalı. Bu olmadan, 24 saat hatırlatması gittikten sonra ertesi haftaya
-- alınan bir randevu için müşteri yeni tarihi hiç hatırlatılmıyordu.
create or replace function public.appointments_reset_reminders()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.appointment_date is distinct from old.appointment_date then
    new.reminder_sent_at := null;
    new.reminder_1h_sent_at := null;
  end if;
  return new;
end;
$$;

drop trigger if exists appointments_reset_reminders on public.appointments;
create trigger appointments_reset_reminders
  before update of appointment_date on public.appointments
  for each row execute function public.appointments_reset_reminders();

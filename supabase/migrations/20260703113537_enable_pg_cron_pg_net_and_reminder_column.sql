
create extension if not exists pg_cron;
create extension if not exists pg_net;

alter table public.appointments
  add column if not exists reminder_sent_at timestamptz;
;

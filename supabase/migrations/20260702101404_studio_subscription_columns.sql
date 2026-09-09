
-- Subscription state lives on the studio (subscription is per-studio, not per-user).
alter table public.studios
  add column if not exists subscription_status varchar not null default 'trial',
  add column if not exists trial_ends_at timestamptz not null default (now() + interval '14 days'),
  add column if not exists subscription_expires_at timestamptz;

alter table public.studios
  add constraint studios_subscription_status_check
  check (subscription_status in ('trial','active','expired','cancelled'));

-- Clients must never be able to set their own subscription state.
-- Replace the blanket UPDATE grant with a column-level grant.
revoke update on public.studios from authenticated;
grant update (name, address, phone) on public.studios to authenticated;
;

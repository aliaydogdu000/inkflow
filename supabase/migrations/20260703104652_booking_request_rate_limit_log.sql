
-- Written only by the create-booking-request Edge Function via the service
-- role (which bypasses RLS), so no client-facing grants/policies at all —
-- this table is invisible to both anon and authenticated clients.
create table public.booking_request_log (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios(id),
  ip_hash text not null,
  created_at timestamptz not null default now()
);

alter table public.booking_request_log enable row level security;

create index booking_request_log_lookup_idx
  on public.booking_request_log (studio_id, ip_hash, created_at);
;

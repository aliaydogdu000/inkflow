-- Waitlist for the public landing page (roadmap P1).
--
-- Like booking_request_log, this table is written ONLY by an Edge Function
-- running as the service role, which bypasses RLS. There are deliberately no
-- grants and no policies: RLS is enabled with zero policies, so anon and
-- authenticated see nothing at all. Email addresses collected here are not
-- tied to any studio and must never be readable through the Data API.
create table public.waitlist_signups (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  studio_name text,
  -- Channel tag, same free-form-but-sanitised contract as
  -- appointment_requests.source: no check constraint (channels change
  -- constantly), just a length cap, with the Edge Function stripping the
  -- value down to a plain slug before it ever gets here.
  source text,
  created_at timestamptz not null default now(),
  constraint waitlist_signups_email_len check (char_length(email) between 3 and 320),
  constraint waitlist_signups_studio_name_len check (studio_name is null or char_length(studio_name) <= 120),
  constraint waitlist_signups_source_len check (source is null or char_length(source) <= 40)
);

alter table public.waitlist_signups enable row level security;

-- Signing up twice is a normal thing for a person to do (refresh, second
-- device, forgot they already did it). Rather than returning an error that
-- leaks whether an address is already on the list, the function upserts on
-- this constraint with DO NOTHING and always reports success.
--
-- A plain column constraint, not a unique index on lower(email): ON CONFLICT
-- can only infer a functional index if the expression is repeated exactly,
-- which PostgREST's onConflict= cannot express. The function lowercases the
-- address before inserting instead, so this is equivalent in effect.
alter table public.waitlist_signups
  add constraint waitlist_signups_email_key unique (email);

-- Per-IP rate limiting, same shape as booking_request_log but without a
-- studio_id — the landing page is not scoped to any studio.
create table public.waitlist_signup_log (
  id uuid primary key default gen_random_uuid(),
  ip_hash text not null,
  created_at timestamptz not null default now()
);

alter table public.waitlist_signup_log enable row level security;

create index waitlist_signup_log_lookup_idx
  on public.waitlist_signup_log (ip_hash, created_at);

alter table public.artists
  add column if not exists email text,
  add column if not exists status varchar not null default 'active',
  add column if not exists working_hours jsonb not null default '{}'::jsonb;

alter table public.artists
  add constraint artists_status_check check (status in ('invited', 'active'));

create index if not exists artists_email_lower_idx on public.artists (lower(email));;

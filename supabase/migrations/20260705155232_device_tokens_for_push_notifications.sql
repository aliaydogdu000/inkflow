create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  studio_id uuid not null default current_studio_id() references public.studios(id),
  token text not null,
  platform text not null check (platform in ('ios', 'android')),
  updated_at timestamptz not null default now()
);

create unique index device_tokens_token_key on public.device_tokens(token);
create index device_tokens_studio_id_idx on public.device_tokens(studio_id);

alter table public.device_tokens enable row level security;

create policy device_tokens_select_own on public.device_tokens for select to authenticated using (user_id = auth.uid());
create policy device_tokens_insert_own on public.device_tokens for insert to authenticated with check (user_id = auth.uid());
create policy device_tokens_update_own on public.device_tokens for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy device_tokens_delete_own on public.device_tokens for delete to authenticated using (user_id = auth.uid());

grant select, insert, update, delete on public.device_tokens to authenticated;
grant select on public.device_tokens to service_role;;

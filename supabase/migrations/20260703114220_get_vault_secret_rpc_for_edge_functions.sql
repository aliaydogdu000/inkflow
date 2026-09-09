
-- PostgREST never exposes the `vault` schema (by design — that's the whole
-- point of Vault). Edge Functions talk to Postgres over PostgREST via
-- supabase-js, so they can't query vault.decrypted_secrets directly; this
-- RPC is the narrow, service_role-only bridge.
create or replace function public.get_vault_secret(secret_name text)
returns text
language sql
security definer
set search_path = public
as $$
  select decrypted_secret from vault.decrypted_secrets where name = secret_name;
$$;

revoke all on function public.get_vault_secret(text) from public, anon, authenticated;
grant execute on function public.get_vault_secret(text) to service_role;
;

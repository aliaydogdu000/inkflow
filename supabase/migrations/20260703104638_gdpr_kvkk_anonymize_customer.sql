
-- Audit trail for GDPR (right to erasure) / KVKK anonymization actions.
create table public.deletion_log (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios(id),
  customer_id uuid not null references public.customers(id),
  deleted_by uuid references auth.users(id),
  reason text,
  created_at timestamptz not null default now()
);

alter table public.deletion_log enable row level security;

grant select, insert on public.deletion_log to authenticated;

create policy "deletion_log_select_own_studio" on public.deletion_log
  for select to authenticated
  using (studio_id = public.current_studio_id());

create policy "deletion_log_insert_own_studio" on public.deletion_log
  for insert to authenticated
  with check (studio_id = public.current_studio_id());

-- Anonymizes a customer's PII in place (preserving appointment/consent/payment
-- history for legal/business retention, instead of a hard DELETE which
-- CASCADEs and destroys that history) and logs the action atomically.
create or replace function public.anonymize_customer(target_customer_id uuid, reason text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
begin
  caller_studio_id := public.current_studio_id();

  select studio_id into target_studio_id from public.customers where id = target_customer_id;

  if target_studio_id is null then
    raise exception 'Customer not found';
  end if;

  if target_studio_id is distinct from caller_studio_id then
    raise exception 'Not authorized to modify this customer';
  end if;

  update public.customers
  set name = 'Erased Customer',
      email = null,
      phone = null
  where id = target_customer_id;

  insert into public.deletion_log (studio_id, customer_id, deleted_by, reason)
  values (caller_studio_id, target_customer_id, auth.uid(), reason);
end;
$$;

grant execute on function public.anonymize_customer(uuid, text) to authenticated;
;

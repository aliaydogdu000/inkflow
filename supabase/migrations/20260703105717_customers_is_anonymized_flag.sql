
alter table public.customers add column if not exists is_anonymized boolean not null default false;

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
      phone = null,
      is_anonymized = true
  where id = target_customer_id;

  insert into public.deletion_log (studio_id, customer_id, deleted_by, reason)
  values (caller_studio_id, target_customer_id, auth.uid(), reason);
end;
$$;
;

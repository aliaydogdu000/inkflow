
-- 1. Helper function: resolve the studio_id for the currently authenticated user.
-- SECURITY DEFINER so it can read artists regardless of RLS on that table
-- (avoids recursive-policy issues when used inside artists' own policies).
create or replace function public.current_studio_id()
returns uuid
language sql
security definer
set search_path = public
stable
as $$
  select studio_id from public.artists where user_id = auth.uid() limit 1;
$$;

grant execute on function public.current_studio_id() to authenticated;

-- 2. Auto-provision a studio + owner artist row whenever a new auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  new_studio_id uuid;
begin
  insert into public.studios (name)
  values (coalesce(new.raw_user_meta_data->>'studio_name', split_part(new.email, '@', 1) || '''s Studio'))
  returning id into new_studio_id;

  insert into public.artists (user_id, studio_id, name, role)
  values (new.id, new_studio_id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)), 'owner');

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 3. Backfill: provision a studio for any existing user who doesn't have one yet
--    (covers accounts created before this migration).
do $$
declare
  u record;
  new_studio_id uuid;
begin
  for u in
    select au.id, au.email, au.raw_user_meta_data
    from auth.users au
    left join public.artists a on a.user_id = au.id
    where a.id is null
  loop
    insert into public.studios (name)
    values (coalesce(u.raw_user_meta_data->>'studio_name', split_part(u.email, '@', 1) || '''s Studio'))
    returning id into new_studio_id;

    insert into public.artists (user_id, studio_id, name, role)
    values (u.id, new_studio_id, coalesce(u.raw_user_meta_data->>'full_name', split_part(u.email, '@', 1)), 'owner');
  end loop;
end;
$$;

-- 4. DB-level defaults so studio_id is populated automatically on insert
--    without requiring every client-side call site to set it explicitly.
alter table public.customers alter column studio_id set default public.current_studio_id();
alter table public.appointments alter column studio_id set default public.current_studio_id();
alter table public.appointment_requests alter column studio_id set default public.current_studio_id();
alter table public.inventory alter column studio_id set default public.current_studio_id();
alter table public.consent_forms alter column studio_id set default public.current_studio_id();
alter table public.payments alter column studio_id set default public.current_studio_id();

-- 5. Grants: authenticated role needs CRUD on all app tables (RLS below scopes rows).
grant select, insert, update, delete on
  public.studios,
  public.artists,
  public.customers,
  public.appointments,
  public.appointment_requests,
  public.inventory,
  public.consent_forms,
  public.payments,
  public.appointment_inks
to authenticated;

-- 6. RLS policies scoped to the caller's studio.

-- studios: users may see/update only their own studio (creation happens via trigger).
create policy "studio_select_own" on public.studios
  for select to authenticated
  using (id = public.current_studio_id());

create policy "studio_update_own" on public.studios
  for update to authenticated
  using (id = public.current_studio_id())
  with check (id = public.current_studio_id());

-- artists: users may see artists in their own studio, and update their own row.
create policy "artists_select_same_studio" on public.artists
  for select to authenticated
  using (studio_id = public.current_studio_id());

create policy "artists_update_own" on public.artists
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- customers
create policy "customers_select" on public.customers
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "customers_insert" on public.customers
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "customers_update" on public.customers
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "customers_delete" on public.customers
  for delete to authenticated using (studio_id = public.current_studio_id());

-- appointments
create policy "appointments_select" on public.appointments
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "appointments_insert" on public.appointments
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "appointments_update" on public.appointments
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "appointments_delete" on public.appointments
  for delete to authenticated using (studio_id = public.current_studio_id());

-- appointment_requests
create policy "appointment_requests_select" on public.appointment_requests
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "appointment_requests_insert" on public.appointment_requests
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "appointment_requests_update" on public.appointment_requests
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "appointment_requests_delete" on public.appointment_requests
  for delete to authenticated using (studio_id = public.current_studio_id());

-- inventory
create policy "inventory_select" on public.inventory
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "inventory_insert" on public.inventory
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "inventory_update" on public.inventory
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "inventory_delete" on public.inventory
  for delete to authenticated using (studio_id = public.current_studio_id());

-- consent_forms
create policy "consent_forms_select" on public.consent_forms
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "consent_forms_insert" on public.consent_forms
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "consent_forms_update" on public.consent_forms
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "consent_forms_delete" on public.consent_forms
  for delete to authenticated using (studio_id = public.current_studio_id());

-- payments
create policy "payments_select" on public.payments
  for select to authenticated using (studio_id = public.current_studio_id());
create policy "payments_insert" on public.payments
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy "payments_update" on public.payments
  for update to authenticated using (studio_id = public.current_studio_id()) with check (studio_id = public.current_studio_id());
create policy "payments_delete" on public.payments
  for delete to authenticated using (studio_id = public.current_studio_id());

-- appointment_inks: no studio_id column of its own, scope through the parent appointment.
create policy "appointment_inks_select" on public.appointment_inks
  for select to authenticated using (
    exists (select 1 from public.appointments a where a.id = appointment_inks.appointment_id and a.studio_id = public.current_studio_id())
  );
create policy "appointment_inks_insert" on public.appointment_inks
  for insert to authenticated with check (
    exists (select 1 from public.appointments a where a.id = appointment_inks.appointment_id and a.studio_id = public.current_studio_id())
  );
create policy "appointment_inks_delete" on public.appointment_inks
  for delete to authenticated using (
    exists (select 1 from public.appointments a where a.id = appointment_inks.appointment_id and a.studio_id = public.current_studio_id())
  );
;

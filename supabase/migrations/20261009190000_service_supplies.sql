-- Sarf reçetesi — ROADMAP "Kalan rakip farkları" madde 2'nin açığı.
--
-- Hizmete sarf malzemesi bağlanır ("Minimal dövme: 2 kartuş, 1 çift
-- eldiven"); randevu tamamlanınca bu adetler stoktan düşer. Tamamlandı
-- durumu geri alınırsa düşülen geri eklenir.
--
-- Düşülen miktar ayrıca appointment_supply_usage'a yazılır: geri alırken
-- reçetenin o anki hâli değil, gerçekten düşülen miktar iade edilir
-- (reçete arada değişmiş olabilir). Stok adedi takip edilmeyen
-- (quantity null) kalemlere dokunulmaz; adet sıfırın altına inmez (ürün
-- satışı tetikleyicisiyle aynı).

-- 1. Reçete. Hizmet kataloğu gibi stüdyonun her personeline açık.
create table if not exists public.service_supplies (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete cascade,
  inventory_id uuid not null references public.inventory(id) on delete cascade,
  quantity integer not null check (quantity > 0),
  unique (service_id, inventory_id)
);

create index if not exists service_supplies_service_idx on public.service_supplies (service_id);
create index if not exists service_supplies_inventory_idx on public.service_supplies (inventory_id);

alter table public.service_supplies enable row level security;

create policy service_supplies_select on public.service_supplies
  for select to authenticated using (studio_id = public.current_studio_id());
create policy service_supplies_insert on public.service_supplies
  for insert to authenticated
  with check (studio_id = public.current_studio_id()
              and exists (select 1 from public.services s
                           where s.id = service_id
                             and s.studio_id = public.current_studio_id())
              and exists (select 1 from public.inventory i
                           where i.id = inventory_id
                             and i.studio_id = public.current_studio_id()));
create policy service_supplies_delete on public.service_supplies
  for delete to authenticated using (studio_id = public.current_studio_id());

grant select, insert, delete on public.service_supplies to authenticated;

-- Reçeteyi tek işlemde değiştirir: items = [{"inventory_id": "...",
-- "quantity": 2}, ...]; boş dizi reçeteyi temizler. Invoker: RLS geçerli.
create or replace function public.set_service_supplies(
  target_service_id uuid,
  items jsonb
)
returns void
language plpgsql
set search_path = public
as $$
begin
  delete from public.service_supplies where service_id = target_service_id;
  insert into public.service_supplies (service_id, inventory_id, quantity)
  select target_service_id, x.inventory_id, x.quantity
    from jsonb_to_recordset(coalesce(items, '[]'::jsonb))
         as x(inventory_id uuid, quantity integer)
   where x.quantity > 0;
end;
$$;

revoke all on function public.set_service_supplies(uuid, jsonb) from public, anon;
grant execute on function public.set_service_supplies(uuid, jsonb) to authenticated;

-- 2. Randevu başına düşülen. Yalnız tetikleyici yazar.
create table if not exists public.appointment_supply_usage (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios(id) on delete cascade,
  appointment_id uuid not null references public.appointments(id) on delete cascade,
  inventory_id uuid not null references public.inventory(id) on delete cascade,
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now()
);

create index if not exists appointment_supply_usage_appointment_idx
  on public.appointment_supply_usage (appointment_id);
create index if not exists appointment_supply_usage_inventory_idx
  on public.appointment_supply_usage (inventory_id);

alter table public.appointment_supply_usage enable row level security;

create policy appointment_supply_usage_select on public.appointment_supply_usage
  for select to authenticated using (studio_id = public.current_studio_id());

revoke all on public.appointment_supply_usage from anon, authenticated;
grant select on public.appointment_supply_usage to authenticated;

-- 3. Düşüm ve iade.
create or replace function public.appointments_consume_supplies()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  -- Tamamlandı'ya geçiş: hizmetin reçetesini düş (bir kez).
  if new.status = 'completed'
     and (tg_op = 'INSERT' or old.status is distinct from 'completed')
     and new.service_id is not null
     and not exists (select 1 from public.appointment_supply_usage u
                      where u.appointment_id = new.id)
  then
    insert into public.appointment_supply_usage
      (studio_id, appointment_id, inventory_id, quantity)
    select new.studio_id, new.id, ss.inventory_id, ss.quantity
      from public.service_supplies ss
      join public.inventory i on i.id = ss.inventory_id
     where ss.service_id = new.service_id
       and i.studio_id = new.studio_id
       and i.quantity is not null;

    update public.inventory i
       set quantity = greatest(i.quantity - u.quantity, 0)
      from public.appointment_supply_usage u
     where u.appointment_id = new.id
       and i.id = u.inventory_id;

  -- Tamamlandı'dan çıkış: düşüleni geri ekle.
  elsif tg_op = 'UPDATE'
        and old.status = 'completed'
        and new.status is distinct from 'completed'
  then
    update public.inventory i
       set quantity = i.quantity + u.quantity
      from public.appointment_supply_usage u
     where u.appointment_id = new.id
       and i.id = u.inventory_id
       and i.quantity is not null;

    delete from public.appointment_supply_usage where appointment_id = new.id;
  end if;
  return new;
end;
$$;

revoke all on function public.appointments_consume_supplies() from public, anon, authenticated;

drop trigger if exists appointments_consume_supplies on public.appointments;
create trigger appointments_consume_supplies
  after insert or update of status on public.appointments
  for each row execute function public.appointments_consume_supplies();

-- Çoklu şube — ROADMAP "Kalan rakip farkları" madde 10.
--
-- Tasarım (PROJECT_MASTER_GUIDELINES Faz 3 madde 15'teki gibi): studios
-- altında locations; RLS zinciri aynen current_studio_id() üzerinden.
-- Şubesi olmayan stüdyo için hiçbir şey değişmez: location_id null =
-- "şube belirtilmemiş" ve uygulama şube eklenmedikçe şube alanı göstermez.
--
-- v1 kapsamı: randevu ve ödeme şubeye bağlanır; takvim ve Kasa (Özet,
-- Ödemeler) şubeye göre süzülür. Hakediş, giderler ve gün sonu stüdyo
-- geneli kalır (ROADMAP'te açık iş).

create table if not exists public.locations (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  address text,
  -- Silinmez, pasife alınır: geçmiş randevu ve ödemeler şubesini korur.
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists locations_studio_idx on public.locations (studio_id);

alter table public.locations enable row level security;

create policy locations_select on public.locations
  for select to authenticated
  using (studio_id = public.current_studio_id());
create policy locations_insert on public.locations
  for insert to authenticated
  with check (studio_id = public.current_studio_id()
              and public.current_user_role() = 'owner');
create policy locations_update on public.locations
  for update to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner')
  with check (studio_id = public.current_studio_id());

grant select, insert, update on public.locations to authenticated;

alter table public.appointments
  add column if not exists location_id uuid
    references public.locations(id) on delete set null;
alter table public.payments
  add column if not exists location_id uuid
    references public.locations(id) on delete set null;

create index if not exists appointments_location_idx on public.appointments (location_id);
create index if not exists payments_location_idx on public.payments (location_id);

-- Ödeme şubesini randevudan alır (istemci göndermediyse). Mevcut sanatçı +
-- oran anlık görüntüsüyle aynı tetikleyici; o kısım değişmedi.
create or replace function public.payments_snapshot_commission()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  appointment_location uuid;
begin
  new.artist_id := null;
  new.commission_rate := null;
  if new.appointment_id is not null then
    select a.artist_id, ar.commission_rate, a.location_id
      into new.artist_id, new.commission_rate, appointment_location
      from public.appointments a
      left join public.artists ar on ar.id = a.artist_id
     where a.id = new.appointment_id;
    new.location_id := coalesce(new.location_id, appointment_location);
  end if;
  return new;
end;
$$;

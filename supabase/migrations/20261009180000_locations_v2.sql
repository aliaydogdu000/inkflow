-- Çoklu şube v2 — ROADMAP "Kalan rakip farkları" madde 10'un açığı.
--
-- Kararlar (2026-10-09, Ali):
--   * Giderler şubeye yazılabilir; şubesiz gider "ortak" sayılır. Kasa'da
--     şube seçiliyken Net = şube cirosu − o şubenin giderleri (ortak
--     giderler ve hakediş hariç; uygulama bunu kartta yazar).
--   * Gün sonu her şubenin kendi kapanışı: günde şube başına bir kapanış.
--   * Hakediş stüdyo geneli kalır; şube seçiliyken sanatçının o şubedeki
--     tahsilatı ve payı bilgi olarak gösterilir (artist_earnings_by_location).
--   * Personelin ana şubesi: randevu formunda varsayılan şube.
--
-- Tek şubeli stüdyoda hiçbir şey değişmez: tüm yeni sütunlar null kalır.

-- 1. Giderler.
alter table public.expenses
  add column if not exists location_id uuid
    references public.locations(id) on delete set null;
create index if not exists expenses_location_idx on public.expenses (location_id);

-- 2. Gün sonu. Eski kapanışların şubesi null ("tüm stüdyo") kalır. Tek
--    kapanış kuralı artık (gün, şube) başına; null da bir değer sayılır,
--    böylece şubesiz stüdyoda günde tek kapanış kuralı aynen sürer.
alter table public.day_closings
  add column if not exists location_id uuid
    references public.locations(id) on delete set null;
alter table public.day_closings
  drop constraint if exists day_closings_studio_id_closing_date_key;
alter table public.day_closings
  drop constraint if exists day_closings_studio_day_location_key;
alter table public.day_closings
  add constraint day_closings_studio_day_location_key
    unique nulls not distinct (studio_id, closing_date, location_id);

-- 3. Personelin ana şubesi. artists'te authenticated'ın sütun yetkisi
--    yalnız name/working_hours (rol yükseltme açığı kapalı kalsın); sahip
--    bu RPC ile yazar.
alter table public.artists
  add column if not exists location_id uuid
    references public.locations(id) on delete set null;

create or replace function public.set_artist_location(
  target_artist_id uuid,
  target_location_id uuid
)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can set an artist''s location';
  end if;
  if target_location_id is not null and not exists (
    select 1 from public.locations l
     where l.id = target_location_id
       and l.studio_id = public.current_studio_id()
  ) then
    raise exception 'Location not found';
  end if;
  update public.artists
     set location_id = target_location_id
   where id = target_artist_id
     and studio_id = public.current_studio_id();
  if not found then
    raise exception 'Artist not found';
  end if;
end;
$$;

revoke all on function public.set_artist_location(uuid, uuid) from public, anon;
grant execute on function public.set_artist_location(uuid, uuid) to authenticated;

-- 4. Hakedişin şube kırılımı: dönemde her sanatçının her şubedeki
--    tahsilatı ve komisyon payı. artist_earnings'in komisyon hesabıyla
--    aynı (ödemedeki oran anlık görüntüsü); sabit maaş şubeye bölünmez,
--    burada yok. Şubesiz ödemeler location_id null satırında.
create or replace function public.artist_earnings_by_location(
  period_start timestamptz,
  period_end timestamptz
)
returns table (
  artist_id uuid,
  location_id uuid,
  collected numeric,
  earned numeric
)
language sql
stable
set search_path = public
as $$
  select p.artist_id,
         p.location_id,
         sum(p.amount),
         sum(round(p.amount * coalesce(p.commission_rate, 0) / 100, 2))
    from public.payments p
   where p.studio_id = public.current_studio_id()
     and public.current_user_role() = 'owner'
     and p.artist_id is not null
     and p.payment_date >= period_start
     and p.payment_date < period_end
   group by p.artist_id, p.location_id;
$$;

revoke all on function public.artist_earnings_by_location(timestamptz, timestamptz) from public, anon;
grant execute on function public.artist_earnings_by_location(timestamptz, timestamptz) to authenticated;

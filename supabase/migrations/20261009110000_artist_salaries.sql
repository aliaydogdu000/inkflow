-- Hakediş tipleri: sabit / sabit + prim / komisyon — ROADMAP "Kalan rakip
-- farkları" madde 4.
--
-- Kararlar (2026-10-09, Ali):
--   * "Primli" = aylık sabit + o ayın tahsilatından yüzde (mevcut
--     commission_rate prim oranı olarak kullanılıyor).
--   * Sabit maaş her ayın başında o ayın tamamı için hakedişe yazılır
--     (kıst yok; ay ortası başlangıç elle düzeltilir).
--
-- Ayrı bir "tip" sütunu yok; tip iki sayıdan çıkıyor:
--   komisyon      = yüzde > 0, sabit yok/0
--   sabit         = sabit > 0, yüzde 0
--   sabit + prim  = ikisi de > 0
-- Yüzde zaten ödeme anında payments satırına yazılıyor; sabit tutarın
-- geçmişi bu tabloda ay ay tutuluyor, böylece maaş değişince geçmiş aylar
-- kaymıyor.

create table if not exists public.artist_salaries (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  artist_id uuid not null references public.artists(id) on delete cascade,
  -- Geçerli olduğu ilk ay (ayın 1'i). Sonraki bir kayda kadar her ay işler;
  -- 0 tutarlı kayıt sabiti durdurur.
  effective_month date not null
    check (extract(day from effective_month) = 1),
  monthly_amount numeric(10,2) not null check (monthly_amount >= 0),
  created_at timestamptz not null default now(),
  unique (artist_id, effective_month)
);

alter table public.artist_salaries enable row level security;

-- Okuma yalnız sahip. Yazma tablo üzerinden değil, aşağıdaki RPC ile:
-- commission_rate gibi, bir sanatçı kendi maaşını yazamasın.
create policy artist_salaries_select on public.artist_salaries
  for select to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');

grant select on public.artist_salaries to authenticated;

create or replace function public.set_artist_salary(
  target_artist_id uuid,
  new_amount numeric,
  from_month date
)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
begin
  if new_amount is null or new_amount < 0 then
    raise exception 'Salary must be zero or more';
  end if;
  if from_month is null or extract(day from from_month) <> 1 then
    raise exception 'from_month must be the first day of a month';
  end if;
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can change salaries';
  end if;
  caller_studio_id := public.current_studio_id();
  select studio_id into target_studio_id from public.artists where id = target_artist_id;
  if target_studio_id is null then
    raise exception 'Artist not found';
  end if;
  if target_studio_id is distinct from caller_studio_id then
    raise exception 'Not authorized to modify this artist';
  end if;
  insert into public.artist_salaries (studio_id, artist_id, effective_month, monthly_amount)
  values (caller_studio_id, target_artist_id, from_month, new_amount)
  on conflict (artist_id, effective_month)
  do update set monthly_amount = excluded.monthly_amount;
end;
$$;

revoke all on function public.set_artist_salary(uuid, numeric, date) from public, anon;
grant execute on function public.set_artist_salary(uuid, numeric, date) to authenticated;

-- artist_earnings'e sabit maaş: dönüş sütunları değiştiği için yeniden
-- oluşturuluyor. earned artık yüzde payı + sabit; salary yalnız sabit kısım.
--
-- Ay sınırları: period_start/period_end istemcide yerel gece yarısı, UTC'ye
-- çevrilmiş geliyor (İstanbul'da 1 Ekim 00:00 = 30 Eylül 21:00Z). 14 saat
-- eklemek, UTC −14…+10 aralığındaki her saat diliminde yerel günün içine
-- düşürüyor; date_trunc da doğru yerel ayı veriyor.
drop function if exists public.artist_earnings(timestamptz, timestamptz);

create function public.artist_earnings(
  period_start timestamptz,
  period_end timestamptz
)
returns table (
  artist_id uuid,
  collected numeric,
  earned numeric,
  paid numeric,
  balance numeric,
  salary numeric
)
language sql
stable
set search_path = public
as $$
  with months as (
    select m::date as month
      from generate_series(
        date_trunc('month', period_start + interval '14 hours'),
        date_trunc('month', period_end + interval '14 hours') - interval '1 month',
        interval '1 month'
      ) m
  )
  select ar.id,
         coalesce(pp.collected, 0),
         coalesce(pp.earned, 0) + coalesce(ps.salary, 0),
         coalesce(po.paid, 0),
         coalesce(pa.earned, 0) + coalesce(sa.salary, 0) - coalesce(poa.paid, 0),
         coalesce(ps.salary, 0)
    from public.artists ar
    left join lateral (
      select sum(p.amount) as collected,
             sum(round(p.amount * coalesce(p.commission_rate, 0) / 100, 2)) as earned
        from public.payments p
       where p.artist_id = ar.id
         and p.payment_date >= period_start
         and p.payment_date < period_end
    ) pp on true
    left join lateral (
      select sum(round(p.amount * coalesce(p.commission_rate, 0) / 100, 2)) as earned
        from public.payments p
       where p.artist_id = ar.id
    ) pa on true
    -- Dönemin her ayı için o aya kadar geçerli son sabit.
    left join lateral (
      select sum((
        select s.monthly_amount
          from public.artist_salaries s
         where s.artist_id = ar.id and s.effective_month <= mo.month
         order by s.effective_month desc
         limit 1
      )) as salary
        from months mo
    ) ps on true
    -- Tüm zamanlar: ilk sabit kaydının ayından bu aya kadar.
    left join lateral (
      select sum((
        select s.monthly_amount
          from public.artist_salaries s
         where s.artist_id = ar.id and s.effective_month <= m::date
         order by s.effective_month desc
         limit 1
      )) as salary
        from generate_series(
          (select min(s.effective_month) from public.artist_salaries s
            where s.artist_id = ar.id)::timestamptz,
          date_trunc('month', now()),
          interval '1 month'
        ) m
    ) sa on true
    left join lateral (
      select sum(o.amount) as paid
        from public.artist_payouts o
       where o.artist_id = ar.id
         and o.paid_at >= period_start
         and o.paid_at < period_end
    ) po on true
    left join lateral (
      select sum(o.amount) as paid
        from public.artist_payouts o
       where o.artist_id = ar.id
    ) poa on true
   where ar.studio_id = public.current_studio_id()
     and public.current_user_role() = 'owner'
   order by ar.name;
$$;

revoke all on function public.artist_earnings(timestamptz, timestamptz) from public, anon;
grant execute on function public.artist_earnings(timestamptz, timestamptz) to authenticated;

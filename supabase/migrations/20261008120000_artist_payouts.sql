-- Hakediş — ROADMAP "Rakiplerden çıkan iş sırası" madde 2.
--
-- Kararlar (2026-10-08, Ali):
--   * commission_rate sanatçının payıdır: %60 → işin %60'ı sanatçıya.
--   * Matrah tahsil edilen ödemedir; kapora alındığı anda hakedişe girer,
--     ödenmemiş işten sanatçıya borç doğmaz.

-- 1. Ödeme anındaki sanatçı ve oranın anlık görüntüsü.
--
-- Hakediş bugünkü oranla geriye dönük hesaplansaydı, oran değiştiği gün
-- geçmiş aylardaki hakedişler ve ödenmemiş bakiye de sessizce değişirdi.
-- Randevunun sanatçısı sonradan değiştirilirse de para, işi gerçekten
-- yapanın üstünde kalmalı. Bu yüzden ikisi ödeme satırına yazılıyor.
alter table public.payments
  add column if not exists artist_id uuid
    references public.artists(id) on delete set null,
  add column if not exists commission_rate numeric(5,2);

-- İstemcinin gönderdiği değerler yok sayılır: bir sanatçı kendi ödemesini
-- %100 oranla kaydedemesin. SECURITY INVOKER — RLS randevu ve sanatçıyı
-- çağıranın stüdyosuyla sınırlıyor, başka stüdyonun randevusuna bağlanan
-- bir ödeme boş kalır.
create or replace function public.payments_snapshot_commission()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.artist_id := null;
  new.commission_rate := null;
  if new.appointment_id is not null then
    select a.artist_id, ar.commission_rate
      into new.artist_id, new.commission_rate
      from public.appointments a
      left join public.artists ar on ar.id = a.artist_id
     where a.id = new.appointment_id;
  end if;
  return new;
end;
$$;

drop trigger if exists payments_snapshot_commission on public.payments;
create trigger payments_snapshot_commission
  before insert or update of appointment_id on public.payments
  for each row execute function public.payments_snapshot_commission();

-- Mevcut ödemeler bugünkü oranla dolduruluyor; geçmişte oran değişmişse bu
-- satırlar için doğru oranı bilmenin yolu yok. Update appointment_id'ye
-- dokunmadığı için tetikleyici çalışmaz.
update public.payments p
   set artist_id = a.artist_id,
       commission_rate = ar.commission_rate
  from public.appointments a
  left join public.artists ar on ar.id = a.artist_id
 where a.id = p.appointment_id
   and p.artist_id is null;

create index if not exists payments_artist_id_payment_date_idx
  on public.payments (artist_id, payment_date);

-- 2. Sanatçıya yapılan hakediş ödemeleri.
create table if not exists public.artist_payouts (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  -- Sanatçı silinince (remove_artist) geçmişi de gider; randevulardaki
  -- artist_id de aynı anda boşaldığı için bakiye zaten hesaplanamaz.
  artist_id uuid not null references public.artists(id) on delete cascade,
  amount numeric(10,2) not null check (amount > 0),
  paid_at timestamptz not null default now(),
  note text,
  created_at timestamptz not null default now()
);

create index if not exists artist_payouts_artist_paid_at_idx
  on public.artist_payouts (artist_id, paid_at);

alter table public.artist_payouts enable row level security;

-- Kasa uygulamada yalnız sahibe açık; maaş verisi sunucuda da öyle.
create policy artist_payouts_select on public.artist_payouts
  for select to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');
create policy artist_payouts_insert on public.artist_payouts
  for insert to authenticated
  with check (studio_id = public.current_studio_id()
              and public.current_user_role() = 'owner');
create policy artist_payouts_delete on public.artist_payouts
  for delete to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');

grant select, insert, delete on public.artist_payouts to authenticated;

-- 3. Dönem ve bakiye özeti, sanatçı başına tek satır.
--
--   collected : dönemde sanatçının işlerinden tahsil edilen
--   earned    : bunun sanatçıya düşen kısmı (ödeme anındaki oranla)
--   paid      : dönemde sanatçıya yapılan hakediş ödemeleri
--   balance   : tüm zamanların hakedişi − tüm zamanların ödemeleri
--
-- Sahip değilse boş döner (hata yerine) — sanatçı ekranında çağrılsa da
-- kimsenin kazancı görünmez.
create or replace function public.artist_earnings(
  period_start timestamptz,
  period_end timestamptz
)
returns table (
  artist_id uuid,
  collected numeric,
  earned numeric,
  paid numeric,
  balance numeric
)
language sql
stable
set search_path = public
as $$
  select ar.id,
         coalesce(pp.collected, 0),
         coalesce(pp.earned, 0),
         coalesce(po.paid, 0),
         coalesce(pa.earned, 0) - coalesce(poa.paid, 0)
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

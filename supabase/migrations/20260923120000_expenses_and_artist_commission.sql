-- Gider takibi ve sanatçı komisyon oranı.
--
-- Gerekçe: finans tarafında yalnızca `payments` (gelir) vardı; kârlılık gider
-- olmadan hesaplanamıyordu. Komisyon ise dövme stüdyolarının temel muhasebe
-- kalemi — sanatçılar genelde komisyonla veya koltuk kirasıyla çalışır.

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id() references public.studios(id),
  category varchar not null,
  amount numeric(10,2) not null,
  description text,
  expense_date timestamptz not null default now(),
  created_at timestamptz not null default now()
);

alter table public.expenses
  add constraint expenses_amount_positive check (amount > 0);

alter table public.expenses
  add constraint expenses_category_check check (category in (
    'rent', 'supplies', 'equipment', 'salary', 'utilities', 'marketing', 'other'
  ));

create index expenses_studio_date_idx on public.expenses (studio_id, expense_date desc);

alter table public.expenses enable row level security;

grant select, insert, update, delete on public.expenses to authenticated;

create policy expenses_select on public.expenses
  for select to authenticated using (studio_id = public.current_studio_id());
create policy expenses_insert on public.expenses
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy expenses_update on public.expenses
  for update to authenticated using (studio_id = public.current_studio_id())
  with check (studio_id = public.current_studio_id());
create policy expenses_delete on public.expenses
  for delete to authenticated using (studio_id = public.current_studio_id());

-- Komisyon oranı: yüzde olarak, 0-100.
alter table public.artists
  add column if not exists commission_rate numeric(5,2) not null default 0;

alter table public.artists
  add constraint artists_commission_rate_check
  check (commission_rate >= 0 and commission_rate <= 100);

-- DİKKAT: commission_rate BİLEREK `grant update (...)` listesine eklenmiyor.
-- artists_update_own politikası sanatçının kendi satırını güncellemesine izin
-- veriyor; kolon yetkisi verilseydi bir sanatçı kendi komisyonunu %100 yapabilirdi.
-- Rol değişikliğinde olduğu gibi yalnızca sahibin çağırabileceği bir RPC üzerinden
-- güncelleniyor.
create or replace function public.update_artist_commission(
  target_artist_id uuid,
  new_rate numeric
)
returns public.artists
language plpgsql security definer set search_path = public
as $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  updated_row public.artists;
begin
  if new_rate is null or new_rate < 0 or new_rate > 100 then
    raise exception 'Commission rate must be between 0 and 100';
  end if;
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can change commission rates';
  end if;
  caller_studio_id := public.current_studio_id();
  select studio_id into target_studio_id from public.artists where id = target_artist_id;
  if target_studio_id is null then
    raise exception 'Artist not found';
  end if;
  if target_studio_id is distinct from caller_studio_id then
    raise exception 'Not authorized to modify this artist';
  end if;
  update public.artists set commission_rate = new_rate
  where id = target_artist_id
  returning * into updated_row;
  return updated_row;
end;
$$;

revoke all on function public.update_artist_commission(uuid, numeric) from public, anon;
grant execute on function public.update_artist_commission(uuid, numeric) to authenticated;

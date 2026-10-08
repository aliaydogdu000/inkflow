-- Gün sonu kapanışı — ROADMAP "Rakiplerden çıkan iş sırası" madde 5.
--
-- Sahip günün sonunda kasadaki nakdi, POS gün sonu raporunu ve banka
-- hesabına gelen havaleleri sayar; uygulama bunları o günün kayıtlı
-- ödemeleriyle (yönteme göre) karşılaştırır ve kapanışı saklar.
--
-- expected_* kapanış anındaki sistem toplamlarının anlık görüntüsü:
-- kapanıştan sonra o güne ödeme eklenir ya da silinirse fark, kapanışın
-- kendisi değişmeden görülebilsin. counted_* null olabilir — POS'u olmayan
-- stüdyo kart satırını boş bırakır.
create table if not exists public.day_closings (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  closing_date date not null,
  expected_cash numeric(10,2) not null default 0,
  expected_card numeric(10,2) not null default 0,
  expected_transfer numeric(10,2) not null default 0,
  counted_cash numeric(10,2) check (counted_cash is null or counted_cash >= 0),
  counted_card numeric(10,2) check (counted_card is null or counted_card >= 0),
  counted_transfer numeric(10,2) check (counted_transfer is null or counted_transfer >= 0),
  note text,
  closed_by uuid default auth.uid() references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  -- Gün başına tek kapanış; yeniden kapatmak için önce silinir.
  unique (studio_id, closing_date)
);

alter table public.day_closings enable row level security;

-- Kasa uygulamada yalnız sahibe açık; kapanışlar da sunucuda öyle.
create policy day_closings_select on public.day_closings
  for select to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');
create policy day_closings_insert on public.day_closings
  for insert to authenticated
  with check (studio_id = public.current_studio_id()
              and public.current_user_role() = 'owner');
create policy day_closings_delete on public.day_closings
  for delete to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');

grant select, insert, delete on public.day_closings to authenticated;

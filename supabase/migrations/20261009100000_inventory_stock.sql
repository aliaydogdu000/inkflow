-- Stok adedi + minimum stok — ROADMAP "Kalan rakip farkları" madde 2.
--
-- category: envanter yalnız mürekkep tutuyordu (lot + SKT zorunlu, REACH).
-- 'supply' iğne kartuşu, eldiven, folyo gibi sarf malzeme içindir; onlarda
-- lot ve SKT uygulamada isteğe bağlı. Mevcut satırlar 'ink'.
--
-- quantity: elde kaç adet var; null = sayılmıyor (eski kayıtlar ve adet
-- tutmak istemeyenler). min_quantity: bu sayıya inince "azaldı" uyarısı.
alter table public.inventory
  add column if not exists category text not null default 'ink'
    check (category in ('ink', 'supply')),
  add column if not exists quantity integer
    check (quantity is null or quantity >= 0),
  add column if not exists min_quantity integer
    check (min_quantity is null or min_quantity >= 0);

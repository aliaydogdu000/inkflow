-- Ürün satışı — ROADMAP "Kalan rakip farkları" madde 7.
--
-- Bakım kremi, film gibi randevusuz satışlar. Satış ayrı bir tablo değil,
-- bir ödeme satırı: appointment_id boş, product_name dolu. Böylece ciro,
-- yöntem dökümü, gün sonu, CSV ve denetim izi hiçbir değişiklik olmadan
-- satışları da kapsıyor; randevu olmadığı için hakedişe girmiyor.

-- 1. Envanterde satış ürünü kategorisi ve satış fiyatı.
alter table public.inventory drop constraint if exists inventory_category_check;
alter table public.inventory
  add constraint inventory_category_check
    check (category in ('ink', 'supply', 'product')),
  add column if not exists sale_price numeric(10,2)
    check (sale_price is null or sale_price >= 0);

-- 2. Satış alanları. product_name, ürün sonradan silinse de satırda kalsın
--    diye ayrıca yazılıyor.
alter table public.payments
  add column if not exists product_id uuid
    references public.inventory(id) on delete set null,
  add column if not exists product_name text,
  add column if not exists quantity integer
    check (quantity is null or quantity > 0);

-- 3. Stok: satış adedi düşer, satış silinirse geri eklenir. Adedi takip
--    edilmeyen (quantity null) ürüne dokunulmaz; sıfırın altına inmez.
--    SECURITY INVOKER: inventory_update RLS'i stüdyoyla sınırlıyor.
create or replace function public.payments_adjust_product_stock()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    if new.product_id is not null and new.quantity is not null then
      update public.inventory
         set quantity = greatest(quantity - new.quantity, 0)
       where id = new.product_id and quantity is not null;
    end if;
    return new;
  else
    if old.product_id is not null and old.quantity is not null then
      update public.inventory
         set quantity = quantity + old.quantity
       where id = old.product_id and quantity is not null;
    end if;
    return old;
  end if;
end;
$$;

drop trigger if exists payments_adjust_product_stock on public.payments;
create trigger payments_adjust_product_stock
  after insert or delete on public.payments
  for each row execute function public.payments_adjust_product_stock();

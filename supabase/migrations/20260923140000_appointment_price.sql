-- Randevunun anlaşılan tutarı.
--
-- Borç/alacak görünümünün önkoşulu: `payments` ödenen tarafı tutuyordu ama
-- karşılığında ne kadar anlaşıldığı hiçbir yerde yazmıyordu, dolayısıyla
-- "bu müşteri şu kadar borçlu" hesaplanamıyordu.
--
-- Nullable bırakıldı: fiyat henüz konuşulmamış randevular olabilir ve 0
-- yazmak "ücretsiz" ile "belirsiz"i aynı şeye indirger.
alter table public.appointments
  add column if not exists price numeric(10,2);

alter table public.appointments
  add constraint appointments_price_positive
  check (price is null or price >= 0);

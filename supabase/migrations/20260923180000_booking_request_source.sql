-- Randevu talebinin hangi kanaldan geldiği.
--
-- Amaç ölçüm: booking linki Instagram biyografisine, WhatsApp'a, QR koda
-- konuyor ama hangisinin gerçekten talep getirdiği bilinmiyordu. Bu olmadan
-- "Instagram entegrasyonu" gibi pahalı bir işe girmek körlemesine yatırım olur.
--
-- Serbest metin, check constraint yok: kanallar zamanla değişir ve kısıtlı bir
-- liste her yeni kanalda migration gerektirirdi. Uzunluk sınırı kötüye
-- kullanımı engelliyor.
alter table public.appointment_requests
  add column if not exists source text;

alter table public.appointment_requests
  add constraint appointment_requests_source_length
  check (source is null or char_length(source) <= 40);

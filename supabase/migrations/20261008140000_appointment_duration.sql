-- Randevu süresi — ROADMAP "Rakiplerden çıkan iş sırası" madde 4.
-- Null = belirtilmedi (eski randevular ve süresi bilinmeyen işler).
-- Çakışma yalnız uygulamada uyarı olarak kontrol ediliyor, engellenmiyor:
-- aynı sanatçıya bilerek üst üste iş yazmak (kısa rötuş, iki küçük dövme)
-- stüdyoda olağan.
alter table public.appointments
  add column if not exists duration_minutes integer
    check (duration_minutes is null or (duration_minutes > 0 and duration_minutes <= 1440));

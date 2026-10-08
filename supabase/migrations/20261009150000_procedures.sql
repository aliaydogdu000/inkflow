-- Piercing ve dövme silme — ROADMAP "Kalan rakip farkları" madde 9.
--
-- Ayrı modüller değil, randevunun işlem tipi: takvim, ödeme, hakediş,
-- hatırlatma ve raporlar aynen çalışıyor; işleme özgü olan bilgiler,
-- onam şablonları ve bakım e-postası tipe göre değişiyor.

-- procedure_details, tipe göre:
--   piercing: {"placement": "Heliks", "jewelry": "Titanyum halka 8 mm"}
--   removal:  {"session": 3, "total_sessions": 8, "laser": "1064 nm, 4 J"}
alter table public.appointments
  add column if not exists procedure text not null default 'tattoo'
    check (procedure in ('tattoo', 'piercing', 'removal')),
  add column if not exists procedure_details jsonb not null default '{}'::jsonb
    check (jsonb_typeof(procedure_details) = 'object');

-- Hizmet kataloğunda tip: hizmet seçilince randevunun tipi de gelsin.
alter table public.services
  add column if not exists procedure text not null default 'tattoo'
    check (procedure in ('tattoo', 'piercing', 'removal'));

-- İki yeni onam şablonu.
alter table public.consent_forms drop constraint if exists consent_forms_form_type_check;
alter table public.consent_forms
  add constraint consent_forms_form_type_check
    check (form_type in ('intake', 'guardian', 'photo_release', 'aftercare',
                         'piercing', 'removal'));

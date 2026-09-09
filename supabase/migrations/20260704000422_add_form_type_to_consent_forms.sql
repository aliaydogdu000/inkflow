alter table public.consent_forms
  add column form_type varchar not null default 'intake';

alter table public.consent_forms
  add constraint consent_forms_form_type_check
  check (form_type in ('intake', 'guardian', 'photo_release', 'aftercare'));

create unique index consent_forms_appointment_type_unique
  on public.consent_forms (appointment_id, form_type);;

-- Hizmet/fiyat kataloğu.
--
-- İki şeyi birden açıyor: randevu formunda fiyatın kendiliğinden dolması ve
-- "hangi hizmet daha çok satıyor" analizi. İkincisi için önce hizmetin bir
-- tanımı olması gerekiyordu; şimdiye kadar randevunun ne işi olduğu yalnızca
-- serbest metin notlarda duruyordu.

create table public.services (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id() references public.studios(id),
  name text not null,
  price numeric(10,2),
  duration_minutes integer,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.services
  add constraint services_price_positive check (price is null or price >= 0);

alter table public.services
  add constraint services_duration_positive
  check (duration_minutes is null or duration_minutes > 0);

-- Aynı stüdyoda aynı isimden iki hizmet olmasın; büyük/küçük harf duyarsız,
-- davet e-postası kontrolündeki desenle aynı.
create unique index services_studio_name_unique
  on public.services (studio_id, lower(name));

create index services_studio_active_idx on public.services (studio_id, is_active);

alter table public.services enable row level security;

grant select, insert, update, delete on public.services to authenticated;

create policy services_select on public.services
  for select to authenticated using (studio_id = public.current_studio_id());
create policy services_insert on public.services
  for insert to authenticated with check (studio_id = public.current_studio_id());
create policy services_update on public.services
  for update to authenticated using (studio_id = public.current_studio_id())
  with check (studio_id = public.current_studio_id());
create policy services_delete on public.services
  for delete to authenticated using (studio_id = public.current_studio_id());

-- Randevu ile bağ. `on delete set null`: silinen bir hizmet geçmiş randevuları
-- götürmemeli, yalnızca bağ kopmalı — fiyat zaten appointments.price'ta
-- kopyalanmış durumda kalıyor.
alter table public.appointments
  add column if not exists service_id uuid references public.services(id) on delete set null;

create index if not exists idx_appointments_service_id
  on public.appointments (service_id);

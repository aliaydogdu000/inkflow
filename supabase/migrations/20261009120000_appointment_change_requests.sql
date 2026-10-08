-- Değişiklik talebi akışı — ROADMAP "Kalan rakip farkları" madde 5.
--
-- Karar (2026-10-09, Ali): stüdyo ayarı, varsayılan açık. Açıkken sahip
-- olmayan bir personel randevunun tarihini/saatini, süresini ve ücretini
-- doğrudan değiştiremez; talep oluşturur, sahip onaylayınca uygulanır.
-- Diğer alanlar (not, durum, müşteri, sanatçı, hizmet, fotoğraf) serbest.

-- 1. Ayar. Sütun yetkisi verilmiyor (studio_update_own her personele açık);
--    yalnız sahip, aşağıdaki RPC ile değiştirir.
alter table public.studios
  add column if not exists require_change_approval boolean not null default true;

create or replace function public.set_change_approval(enabled boolean)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can change this setting';
  end if;
  update public.studios
     set require_change_approval = coalesce(enabled, true)
   where id = public.current_studio_id();
end;
$$;

revoke all on function public.set_change_approval(boolean) from public, anon;
grant execute on function public.set_change_approval(boolean) to authenticated;

-- 2. Sunucu tarafı kural: ayar açıkken sahip olmayan kullanıcı korunan
--    alanları güncelleyemez. Onay RPC'si sahip oturumuyla çalıştığı için
--    bu kontrolden geçer.
create or replace function public.appointments_guard_protected_fields()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if (new.appointment_date is distinct from old.appointment_date
      or new.price is distinct from old.price
      or new.duration_minutes is distinct from old.duration_minutes)
     and public.current_user_role() is distinct from 'owner'
     and coalesce((select s.require_change_approval
                     from public.studios s where s.id = old.studio_id), true)
     -- service_role (Edge Function'lar, cron) auth.uid() taşımaz; onlar
     -- korunan alanlara dokunmuyor ama kural onları kilitlemesin.
     and auth.uid() is not null
  then
    raise exception 'change_requires_approval'
      using hint = 'Create an appointment_change_requests row instead';
  end if;
  return new;
end;
$$;

drop trigger if exists appointments_guard_protected_fields on public.appointments;
create trigger appointments_guard_protected_fields
  before update on public.appointments
  for each row execute function public.appointments_guard_protected_fields();

-- 3. Talepler.
--    changes: yalnız istenen alanlar, örn. {"appointment_date": "...Z",
--    "price": 4500}. Anahtar yoksa o alan değişmiyor; null değer "temizle".
--    previous: talep anındaki değerler, karşılaştırmayı göstermek için.
create table if not exists public.appointment_change_requests (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null default public.current_studio_id()
    references public.studios(id) on delete cascade,
  appointment_id uuid not null references public.appointments(id) on delete cascade,
  requested_by uuid not null default auth.uid() references auth.users(id) on delete cascade,
  changes jsonb not null
    check (jsonb_typeof(changes) = 'object' and changes <> '{}'::jsonb),
  previous jsonb not null default '{}'::jsonb,
  note text,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  decided_by uuid references auth.users(id) on delete set null,
  decided_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists appointment_change_requests_pending_idx
  on public.appointment_change_requests (studio_id, status, created_at);

alter table public.appointment_change_requests enable row level security;

-- Sahip stüdyonun tüm taleplerini, personel yalnız kendisininkileri görür.
create policy appointment_change_requests_select on public.appointment_change_requests
  for select to authenticated
  using (studio_id = public.current_studio_id()
         and (public.current_user_role() = 'owner' or requested_by = auth.uid()));

-- Talep yalnız kendi adına, bekliyor durumunda ve kendi stüdyosunun
-- randevusu için açılabilir.
create policy appointment_change_requests_insert on public.appointment_change_requests
  for insert to authenticated
  with check (studio_id = public.current_studio_id()
              and requested_by = auth.uid()
              and status = 'pending'
              and decided_by is null
              and exists (select 1 from public.appointments a
                           where a.id = appointment_id
                             and a.studio_id = public.current_studio_id()));

-- Talep sahibi bekleyen talebini geri çekebilir.
create policy appointment_change_requests_delete on public.appointment_change_requests
  for delete to authenticated
  using (studio_id = public.current_studio_id()
         and requested_by = auth.uid()
         and status = 'pending');

grant select, insert, delete on public.appointment_change_requests to authenticated;

-- 4. Karar: yalnız sahip. Onayda değişiklikler randevuya uygulanır (aynı
--    işlemde); reddedilen talep randevuya dokunmaz.
create or replace function public.decide_change_request(
  request_id uuid,
  approve boolean
)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  req public.appointment_change_requests;
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can decide change requests';
  end if;
  select * into req from public.appointment_change_requests
   where id = request_id and studio_id = public.current_studio_id()
   for update;
  if req.id is null then
    raise exception 'Change request not found';
  end if;
  if req.status <> 'pending' then
    raise exception 'Change request already decided';
  end if;

  if approve then
    update public.appointments a set
      appointment_date = case when req.changes ? 'appointment_date'
        then (req.changes->>'appointment_date')::timestamptz else a.appointment_date end,
      price = case when req.changes ? 'price'
        then (req.changes->>'price')::numeric else a.price end,
      duration_minutes = case when req.changes ? 'duration_minutes'
        then (req.changes->>'duration_minutes')::integer else a.duration_minutes end
    where a.id = req.appointment_id;
  end if;

  update public.appointment_change_requests
     set status = case when approve then 'approved' else 'rejected' end,
         decided_by = auth.uid(),
         decided_at = now()
   where id = request_id;
end;
$$;

revoke all on function public.decide_change_request(uuid, boolean) from public, anon;
grant execute on function public.decide_change_request(uuid, boolean) to authenticated;

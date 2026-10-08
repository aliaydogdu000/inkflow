-- Değişmez denetim izi — ROADMAP "Kalan rakip farkları" madde 6.
--
-- Para ile ilgili dört tablodaki her ekleme, değişiklik ve silme buraya
-- yazılır: kim (auth.uid()), ne zaman, önceki ve sonraki satır. Neden
-- gerekli: payments_update/payments_delete politikaları stüdyonun her
-- personeline açık; bugüne kadar bir ödemenin kim tarafından silindiğini
-- ya da tutarının değiştirildiğini bilmenin yolu yoktu.
--
-- "Değişmez": authenticated'a yalnız SELECT veriliyor (o da yalnız sahibe,
-- RLS ile). Satırlar yalnız SECURITY DEFINER tetikleyici fonksiyonundan
-- yazılıyor; API'den ekleme, güncelleme ya da silme yolu yok.

create table if not exists public.audit_log (
  id bigint generated always as identity primary key,
  studio_id uuid not null references public.studios(id) on delete cascade,
  table_name text not null,
  record_id uuid,
  action text not null check (action in ('insert', 'update', 'delete')),
  old_data jsonb,
  new_data jsonb,
  -- Edge Function / cron (service_role) işlemlerinde null.
  actor uuid,
  created_at timestamptz not null default now()
);

create index if not exists audit_log_studio_created_idx
  on public.audit_log (studio_id, created_at desc);

alter table public.audit_log enable row level security;

create policy audit_log_select on public.audit_log
  for select to authenticated
  using (studio_id = public.current_studio_id()
         and public.current_user_role() = 'owner');

revoke all on public.audit_log from anon, authenticated;
grant select on public.audit_log to authenticated;

create or replace function public.audit_row()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.audit_log (studio_id, table_name, record_id, action, new_data, actor)
    values (new.studio_id, tg_table_name, new.id, 'insert', to_jsonb(new), auth.uid());
    return new;
  elsif tg_op = 'UPDATE' then
    -- Hiçbir şey değişmediyse (aynı değerlerle update) iz bırakma.
    if to_jsonb(new) = to_jsonb(old) then
      return new;
    end if;
    insert into public.audit_log (studio_id, table_name, record_id, action, old_data, new_data, actor)
    values (new.studio_id, tg_table_name, new.id, 'update', to_jsonb(old), to_jsonb(new), auth.uid());
    return new;
  else
    insert into public.audit_log (studio_id, table_name, record_id, action, old_data, actor)
    values (old.studio_id, tg_table_name, old.id, 'delete', to_jsonb(old), auth.uid());
    return old;
  end if;
end;
$$;

-- Tetikleyici dışında çağrılamasın.
revoke all on function public.audit_row() from public, anon, authenticated;

drop trigger if exists audit_payments on public.payments;
create trigger audit_payments
  after insert or update or delete on public.payments
  for each row execute function public.audit_row();

drop trigger if exists audit_expenses on public.expenses;
create trigger audit_expenses
  after insert or update or delete on public.expenses
  for each row execute function public.audit_row();

drop trigger if exists audit_artist_payouts on public.artist_payouts;
create trigger audit_artist_payouts
  after insert or update or delete on public.artist_payouts
  for each row execute function public.audit_row();

drop trigger if exists audit_day_closings on public.day_closings;
create trigger audit_day_closings
  after insert or update or delete on public.day_closings
  for each row execute function public.audit_row();

alter table public.appointments add column if not exists photo_path text;
alter table public.appointment_requests add column if not exists photo_path text;

insert into storage.buckets (id, name, public) values ('tattoo-photos', 'tattoo-photos', false)
on conflict (id) do nothing;

create policy tattoo_photos_select_authenticated on storage.objects
  for select to authenticated using (bucket_id = 'tattoo-photos');
create policy tattoo_photos_insert_authenticated on storage.objects
  for insert to authenticated with check (bucket_id = 'tattoo-photos');
create policy tattoo_photos_update_authenticated on storage.objects
  for update to authenticated using (bucket_id = 'tattoo-photos');
create policy tattoo_photos_delete_authenticated on storage.objects
  for delete to authenticated using (bucket_id = 'tattoo-photos');;

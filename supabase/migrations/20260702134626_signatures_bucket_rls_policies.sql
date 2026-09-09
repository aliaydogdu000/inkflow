
-- authenticated users (any studio) may upload/manage consent-form signature
-- images in the 'signatures' bucket. Reads are already public via the
-- bucket's public=true flag (getPublicUrl bypasses RLS entirely), so this
-- only needs to cover the authenticated-write path used by uploadBinary().
create policy "signatures_insert_authenticated" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'signatures');

create policy "signatures_select_authenticated" on storage.objects
  for select to authenticated
  using (bucket_id = 'signatures');

create policy "signatures_update_authenticated" on storage.objects
  for update to authenticated
  using (bucket_id = 'signatures')
  with check (bucket_id = 'signatures');

create policy "signatures_delete_authenticated" on storage.objects
  for delete to authenticated
  using (bucket_id = 'signatures');
;

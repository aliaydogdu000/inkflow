-- 1) rls_auto_enable() is an event-trigger function; PostgREST cannot invoke it,
--    but it should not be granted to API roles at all.
revoke execute on function public.rls_auto_enable() from anon, authenticated, public;

-- 2) Covering indexes for foreign keys flagged by the performance advisor.
--    All additive; no behaviour change.
create index if not exists idx_appointment_inks_inventory_id on public.appointment_inks (inventory_id);
create index if not exists idx_appointment_requests_studio_id on public.appointment_requests (studio_id);
create index if not exists idx_appointments_artist_id on public.appointments (artist_id);
create index if not exists idx_appointments_customer_id on public.appointments (customer_id);
create index if not exists idx_appointments_studio_id on public.appointments (studio_id);
create index if not exists idx_artists_studio_id on public.artists (studio_id);
create index if not exists idx_artists_user_id on public.artists (user_id);
create index if not exists idx_consent_forms_customer_id on public.consent_forms (customer_id);
create index if not exists idx_consent_forms_studio_id on public.consent_forms (studio_id);
create index if not exists idx_customers_studio_id on public.customers (studio_id);
create index if not exists idx_deletion_log_customer_id on public.deletion_log (customer_id);
create index if not exists idx_deletion_log_deleted_by on public.deletion_log (deleted_by);
create index if not exists idx_deletion_log_studio_id on public.deletion_log (studio_id);
create index if not exists idx_device_tokens_user_id on public.device_tokens (user_id);
create index if not exists idx_payments_appointment_id on public.payments (appointment_id);
create index if not exists idx_payments_customer_id on public.payments (customer_id);;

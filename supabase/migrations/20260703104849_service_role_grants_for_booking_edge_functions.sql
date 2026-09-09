
-- The Edge Functions (get-studio-info, create-booking-request) run as
-- service_role, which BYPASSRLS but — consistent with how every other role
-- in this project has explicit, minimal grants — still needs table-level
-- GRANTs to touch these tables at all.
grant select on public.studios to service_role;
grant insert on public.appointment_requests to service_role;
grant select, insert on public.booking_request_log to service_role;
;

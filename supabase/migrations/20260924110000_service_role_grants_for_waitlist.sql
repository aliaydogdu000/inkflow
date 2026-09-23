-- Missing half of 20260924100000_waitlist_signups.sql.
--
-- This project does NOT rely on the cloud's auto-expose default: every role
-- has explicit, minimal grants, and a new table therefore starts with none.
-- service_role BYPASSRLS but still needs table-level GRANTs, so without these
-- join-waitlist fails every insert with a permission error — which is exactly
-- how it was caught, by calling the deployed endpoint rather than assuming.
--
-- Same shape as the grants for the booking Edge Functions:
--   - waitlist_signups: insert to record a signup, select so the list can be
--     exported later without reaching for the postgres superuser role.
--   - waitlist_signup_log: select to count recent attempts per IP hash,
--     insert to record the current one.
-- No grants to anon or authenticated on either table, deliberately: email
-- addresses collected here belong to no studio and must stay invisible to
-- the Data API.
grant select, insert on public.waitlist_signups to service_role;
grant select, insert on public.waitlist_signup_log to service_role;

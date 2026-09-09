
-- handle_new_user must only ever run via the auth.users trigger, never as a direct RPC call.
revoke all on function public.handle_new_user() from public, anon, authenticated;

-- current_studio_id is only needed by authenticated users' RLS policies, not anon.
revoke all on function public.current_studio_id() from public, anon;
grant execute on function public.current_studio_id() to authenticated;
;

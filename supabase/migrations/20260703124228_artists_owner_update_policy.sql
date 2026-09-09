-- artists_update_own only covers self-rows (user_id = auth.uid()); owners
-- could not edit other staff rows at all (pending invites have user_id NULL,
-- so 0 rows matched and the client's .single() threw). Policies OR together,
-- and column-level grants still cap authenticated UPDATE to name/working_hours,
-- so this does not reopen the role self-promotion hole.
create policy artists_update_owner on public.artists
for update to authenticated
using (studio_id = current_studio_id() and public.current_user_role() = 'owner')
with check (studio_id = current_studio_id() and public.current_user_role() = 'owner');;

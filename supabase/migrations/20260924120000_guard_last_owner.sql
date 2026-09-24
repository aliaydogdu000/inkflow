-- update_artist_role let a studio's only owner demote themselves.
--
-- The function checked that the *caller* is an owner, which the caller still
-- is at that moment, so the update went through. Afterwards
-- current_user_role() returns 'artist' and every owner-only RPC — invite,
-- remove, commission, and update_artist_role itself — rejects them. With no
-- second owner left there is nobody who can promote them back, so the studio
-- is permanently ownerless and only direct database access recovers it.
--
-- The right invariant is not "you cannot change your own role" (two owners
-- demoting each other is fine and reversible) but "a studio always has at
-- least one owner".
create or replace function public.update_artist_role(
  target_artist_id uuid,
  new_role text
)
returns public.artists
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  target_role text;
  remaining_owners int;
  updated_row public.artists;
begin
  if new_role not in ('owner', 'artist') then raise exception 'Invalid role'; end if;
  if public.current_user_role() is distinct from 'owner' then raise exception 'Only studio owners can change roles'; end if;
  caller_studio_id := public.current_studio_id();

  select studio_id, role into target_studio_id, target_role
  from public.artists where id = target_artist_id;

  if target_studio_id is null then raise exception 'Artist not found'; end if;
  if target_studio_id is distinct from caller_studio_id then raise exception 'Not authorized to modify this artist'; end if;

  -- Demoting an owner: make sure somebody else is left holding the studio.
  if target_role = 'owner' and new_role <> 'owner' then
    select count(*) into remaining_owners
    from public.artists
    where studio_id = caller_studio_id
      and role = 'owner'
      and id <> target_artist_id;

    if remaining_owners = 0 then
      raise exception 'A studio must always have at least one owner';
    end if;
  end if;

  update public.artists set role = new_role where id = target_artist_id returning * into updated_row;
  return updated_row;
end;
$function$;

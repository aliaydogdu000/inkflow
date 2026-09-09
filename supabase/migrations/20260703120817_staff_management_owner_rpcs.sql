create or replace function public.invite_artist(target_email text, target_name text)
returns public.artists
language plpgsql security definer set search_path = public
as $$
declare
  caller_studio_id uuid;
  new_row public.artists;
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can invite staff';
  end if;
  caller_studio_id := public.current_studio_id();
  if caller_studio_id is null then
    raise exception 'Caller has no studio';
  end if;
  if exists (select 1 from public.artists where studio_id = caller_studio_id and lower(email) = lower(target_email)) then
    raise exception 'This email has already been invited or is already staff';
  end if;
  insert into public.artists (studio_id, name, email, role, status)
  values (caller_studio_id, target_name, target_email, 'artist', 'invited')
  returning * into new_row;
  return new_row;
end;
$$;

create or replace function public.remove_artist(target_artist_id uuid)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  target_user_id uuid;
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can remove staff';
  end if;
  caller_studio_id := public.current_studio_id();
  select studio_id, user_id into target_studio_id, target_user_id from public.artists where id = target_artist_id;
  if target_studio_id is null then raise exception 'Artist not found'; end if;
  if target_studio_id is distinct from caller_studio_id then raise exception 'Not authorized to modify this artist'; end if;
  if target_user_id = auth.uid() then raise exception 'Cannot remove yourself'; end if;
  delete from public.artists where id = target_artist_id;
end;
$$;

create or replace function public.update_artist_role(target_artist_id uuid, new_role text)
returns public.artists
language plpgsql security definer set search_path = public
as $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  updated_row public.artists;
begin
  if new_role not in ('owner', 'artist') then raise exception 'Invalid role'; end if;
  if public.current_user_role() is distinct from 'owner' then raise exception 'Only studio owners can change roles'; end if;
  caller_studio_id := public.current_studio_id();
  select studio_id into target_studio_id from public.artists where id = target_artist_id;
  if target_studio_id is null then raise exception 'Artist not found'; end if;
  if target_studio_id is distinct from caller_studio_id then raise exception 'Not authorized to modify this artist'; end if;
  update public.artists set role = new_role where id = target_artist_id returning * into updated_row;
  return updated_row;
end;
$$;

revoke all on function public.invite_artist(text, text) from public, anon;
revoke all on function public.remove_artist(uuid) from public, anon;
revoke all on function public.update_artist_role(uuid, text) from public, anon;
grant execute on function public.invite_artist(text, text) to authenticated;
grant execute on function public.remove_artist(uuid) to authenticated;
grant execute on function public.update_artist_role(uuid, text) to authenticated;;

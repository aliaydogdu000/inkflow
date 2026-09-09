create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path to 'public'
as $function$
declare
  new_studio_id uuid;
  pending_artist_id uuid;
begin
  select id into pending_artist_id
  from public.artists
  where lower(email) = lower(new.email) and user_id is null
  order by created_at asc
  limit 1;

  if pending_artist_id is not null then
    update public.artists
    set user_id = new.id,
        status = 'active',
        name = coalesce(new.raw_user_meta_data->>'full_name', name)
    where id = pending_artist_id;
    return new;
  end if;

  insert into public.studios (name)
  values (coalesce(new.raw_user_meta_data->>'studio_name', split_part(new.email, '@', 1) || '''s Studio'))
  returning id into new_studio_id;

  insert into public.artists (user_id, studio_id, name, role, status)
  values (new.id, new_studio_id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)), 'owner', 'active');

  return new;
end;
$function$;;


-- anonymize_customer must only be callable by signed-in studio owners —
-- anon calling it would always fail (current_studio_id() is null for anon)
-- but there's no reason to leave the attack surface open.
revoke all on function public.anonymize_customer(uuid, text) from public, anon;
grant execute on function public.anonymize_customer(uuid, text) to authenticated;

-- Pin search_path on the two new slug-generation functions (defense against
-- search_path hijacking), matching the convention used elsewhere.
create or replace function public.generate_studio_slug(base_name text)
returns text
language plpgsql
set search_path = public
as $$
declare
  base_slug text;
  candidate text;
  attempt int := 0;
begin
  base_slug := lower(regexp_replace(base_name, '[^a-zA-Z0-9]+', '-', 'g'));
  base_slug := trim(both '-' from base_slug);
  if base_slug is null or base_slug = '' then
    base_slug := 'studio';
  end if;
  base_slug := left(base_slug, 40);

  candidate := base_slug;
  loop
    exit when not exists (select 1 from public.studios where slug = candidate);
    attempt := attempt + 1;
    candidate := base_slug || '-' || substr(md5(random()::text || attempt::text), 1, 5);
    if attempt > 10 then
      candidate := base_slug || '-' || substr(md5(gen_random_uuid()::text), 1, 8);
      exit;
    end if;
  end loop;

  return candidate;
end;
$$;

create or replace function public.set_studio_slug()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.slug is null or new.slug = '' then
    new.slug := public.generate_studio_slug(new.name);
  end if;
  return new;
end;
$$;
;

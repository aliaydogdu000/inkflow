
-- Slugify a studio name into a URL-safe, unique identifier for the public
-- booking link (inkflow.app/book?studio=<slug>).
create or replace function public.generate_studio_slug(base_name text)
returns text
language plpgsql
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

alter table public.studios add column if not exists slug text;

create or replace function public.set_studio_slug()
returns trigger
language plpgsql
as $$
begin
  if new.slug is null or new.slug = '' then
    new.slug := public.generate_studio_slug(new.name);
  end if;
  return new;
end;
$$;

drop trigger if exists trg_set_studio_slug on public.studios;
create trigger trg_set_studio_slug
  before insert on public.studios
  for each row execute function public.set_studio_slug();

-- Backfill the existing studio(s) created before this migration.
update public.studios set slug = public.generate_studio_slug(name) where slug is null;

alter table public.studios alter column slug set not null;
alter table public.studios add constraint studios_slug_unique unique (slug);
;

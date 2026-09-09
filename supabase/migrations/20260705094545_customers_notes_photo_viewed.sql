alter table public.customers
  add column if not exists notes text,
  add column if not exists photo_path text,
  add column if not exists viewed_at timestamptz;;

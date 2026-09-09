
alter table public.studios
  add column if not exists currency varchar not null default 'TRY';

alter table public.studios
  add constraint studios_currency_check
  check (currency in ('TRY', 'USD', 'EUR'));

-- Currency is a client-editable studio setting, same as name/address/phone.
revoke update on public.studios from authenticated;
grant update (name, address, phone, currency) on public.studios to authenticated;
;

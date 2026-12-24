# InkFlow

A studio management app for tattoo and piercing studios, built with Flutter and Supabase. It covers the path from a booking request to the end-of-day cash count: calendar, customers, consent forms, payments, artist payouts and stock.

> **Status: discontinued (December 2026).** InkFlow reached TestFlight but was never released on the App Store or Google Play. The backend has been deleted and the public pages are offline. The code is kept here as a reference.

<p>
  <img src="public/img/screens/home.webp" width="19%" alt="Home screen">
  <img src="public/img/screens/calendar.webp" width="19%" alt="Calendar">
  <img src="public/img/screens/inbox.webp" width="19%" alt="Booking requests inbox">
  <img src="public/img/screens/finance.webp" width="19%" alt="Finance overview">
  <img src="public/img/screens/calendar-dark.webp" width="19%" alt="Calendar in dark theme">
</p>

## Features

- **Appointments:** calendar, service durations, email reminders and aftercare emails
- **Online booking:** a public booking page per studio; requests arrive in the in-app inbox with a push notification
- **Customers and consent:** customer records, tattoo photos, custom form templates and on-screen signatures
- **Finance:** deposits, split payments, expenses, net reports, daily cash closing and CSV export
- **Staff:** owner and artist roles, invitations, working hours, commissions, salaries and payouts
- **Inventory:** stock tracking, with supplies deducted when an appointment is completed
- **Multiple locations:** calendar, cash closing and reports per branch
- Turkish and English, light and dark themes, TRY / USD / EUR

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, `flutter_bloc` |
| Backend | Supabase: Postgres with row-level security, Auth, Storage, Edge Functions (Deno/TypeScript) |
| Scheduled and triggered jobs | `pg_cron`, `pg_net` |
| Email | Resend |
| Push, crash reports, analytics | Firebase |
| Subscriptions | RevenueCat (integrated, never configured with live keys) |
| Public pages | Static HTML |

## Project structure

```
lib/
  core/        config, theme, services, shared widgets
  data/        models and repositories
  features/    one folder per feature (appointments, finance, inventory, ...)
  l10n/        Turkish and English strings
public/        landing page, booking page, legal page drafts
supabase/
  baseline/    schema snapshot for setting up a new project
  migrations/  schema history
  functions/   edge functions
test/          unit and widget tests
docs/          release notes, roadmap, changelog (mostly in Turkish)
```

## Running it

You need Flutter (the repo uses [FVM](https://fvm.app)) and your own Supabase project, because the original backend no longer exists.

1. Set up the database by following [`supabase/baseline/README.md`](supabase/baseline/README.md). The migrations alone cannot build an empty database.
2. Put your project's URL and publishable key in `config/dev.json`.
3. Run the app:

```bash
fvm flutter pub get
fvm flutter run --dart-define-from-file=config/dev.json
```

Push notifications also need your own Firebase project, and emails need a Resend API key stored in Supabase Vault as `resend_api_key`.

Run the tests with:

```bash
fvm flutter test
```

## License

No license has been granted. All rights reserved.

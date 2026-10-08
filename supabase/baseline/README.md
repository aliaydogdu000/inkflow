# Baseline şema

`schema.sql`, prod veritabanının `supabase db dump` ile alınmış tam `public`
şema anlık görüntüsüdür (2026-09-09).

## Neden var

Migration takibi, tablolar zaten oluşturulduktan sonra başlamış. Dokuz çekirdek
tablo — `studios`, `artists`, `customers`, `appointments`,
`appointment_requests`, `inventory`, `consent_forms`, `payments`,
`appointment_inks` — hiçbir migration'da `create table` ile yaratılmıyor; ilk
migration doğrudan `alter table` ile başlıyor. Bu yüzden `supabase db push`
**boş bir veritabanını ayağa kaldıramaz**.

`supabase/migrations/` geçmişin kaydıdır. Yeni bir ortam kurmanın yolu bu
dosyadır.

## Yeni bir ortam kurmak

```bash
# 1. Geçici bir çalışma klasöründe yalnızca baseline'ı migration olarak koy
mkdir -p /tmp/seed/supabase/migrations
cp supabase/config.toml /tmp/seed/supabase/
cp supabase/baseline/schema.sql /tmp/seed/supabase/migrations/20260702000000_baseline_schema.sql

# 2. Hedef projeye uygula
cd /tmp/seed && supabase link --project-ref <YENI_REF> && supabase db push
```

Sonra bu dosyanın kapsamadığı dört şeyi elle tamamlayın:

**Kayıt tetikleyicisi.** `auth.users` üzerindeki `on_auth_user_created`
tetikleyicisi `auth` şemasında yaşadığı için `public` dump'ına girmez.
Eksikse kayıt olan kullanıcının stüdyosu ve sanatçı satırı oluşmaz; uygulama
girişten sonra "Aboneliğiniz doğrulanamadı" ekranında takılır. Dev bu yüzden
2026-10-08'e kadar tetikleyicisiz çalıştı:

```sql
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
```

Kontrol: `select tgname from pg_trigger where tgrelid = 'auth.users'::regclass and not tgisinternal;`

**Storage.** `db dump` yalnızca `public` şemasını alır. İki bucket ve sekiz
politika gerekir:

```sql
insert into storage.buckets (id, name, public) values
  ('signatures', 'signatures', false),
  ('tattoo-photos', 'tattoo-photos', false)
on conflict (id) do nothing;
-- politikalar için bkz. migrations/20260702134626 ve 20260704164820
```

**Prod URL'i gömülü fonksiyon.** `notify_appointment_completed()` içindeki
Edge Function adresi prod'u gösterir. Yeni ortamda kendi projesinin URL'iyle
değiştirilmelidir; aksi hâlde o ortamda tamamlanan bir randevu **gerçek
müşteriye** bakım e-postası gönderir.

**Migration geçmişi.** Ortam baseline'dan kurulduğu için 28 migration'ın
"uygulanmış" sayılması gerekir, yoksa sonraki `db push` hepsini baştan
çalıştırmaya kalkar:

```sql
delete from supabase_migrations.schema_migrations where version = '20260702000000';
-- ardından 28 version satırı eklenir (bkz. docs/CHANGELOG.md 2026-09-09 girdisi)
```

## Bu dosyanın kapsamadıkları

- `cron` şeması (hatırlatma zamanlaması) — kasıtlı: dev'de cron istenmiyor
- Vault secret'ları (`fcm_service_account_json`, `cron_secret`)
- Edge Function'lar — kaynakları `supabase/functions/` altında, ama deploy ayrı
  adım. Dev'de 2026-10-08 itibarıyla yalnız `join-waitlist` deploy edilmiş
- Auth ayarları (SMTP, e-posta şablonları, OTP uzunluğu)

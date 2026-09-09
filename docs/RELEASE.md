# Ortamlar ve sürüm çıkma

## Özet

| | prod | dev |
|---|---|---|
| Supabase projesi | `qzchujgzsurrlgjwungd` (InkFlow) | `hjmcdvnxhhorbieguqby` (InkFlow Dev) |
| Bölge | eu-central-1 | eu-central-1 |
| Yapılandırma dosyası | `config/prod.json` | `config/dev.json` |
| Kim kullanır | testçiler, TestFlight derlemeleri | yerel geliştirme |

Tek bundle ID (`studio.inkflowpro`) ve tek Firebase projesi kullanılıyor.
Ortam `--dart-define` ile seçiliyor; `lib/core/config/app_config.dart` bu
değerleri okuyor ve **varsayılanı prod**. Bu bilinçli: bayrağı unutulmuş bir
release derlemesi asla dev'e yazmamalı. Ters hata (yerelde prod'a bağlanmak)
zararsız ve görünür — dev derlemelerinde sağ üstte turuncu **DEV** şeridi çıkar.

## Günlük kullanım

```bash
# Dev backend'e karşı çalıştır
fvm flutter run --dart-define-from-file=config/dev.json

# Prod'a karşı çalıştır (dikkat: gerçek veri)
fvm flutter run --dart-define-from-file=config/prod.json
```

`config/*.json` içindeki anahtarlar **publishable** (public) anahtarlardır,
uygulamayla birlikte dağıtılmak üzere tasarlanmışlardır; repoda durmaları
sorun değildir.

## Veritabanı şeması

Şema bu repoda `supabase/migrations/` altında versiyonlanır. **Şu an boş** —
27 migration yalnızca prod sunucusunda kayıtlı. İlk iş olarak indirilmeli:

```bash
supabase login
supabase link --project-ref qzchujgzsurrlgjwungd
supabase db pull
```

`db pull` veritabanı parolasını sorar (Supabase Dashboard → Project Settings →
Database → Reset database password ile yenileyebilirsiniz). Ürettiği migration
dosyası commit'lenmelidir.

Sonra aynı şemayı dev projesine uygula:

```bash
supabase link --project-ref hjmcdvnxhhorbieguqby
supabase db push
```

Bundan sonra şema değişiklikleri **önce dev'de** denenir:

```bash
supabase migration new aciklayici_ad     # supabase/migrations/ altına dosya açar
supabase link --project-ref hjmcdvnxhhorbieguqby && supabase db push
# doğrulandıktan sonra
supabase link --project-ref qzchujgzsurrlgjwungd && supabase db push
```

### Dev projesinde ayrıca elle yapılması gerekenler

Migration'lar şemayı taşır ama şunları taşımaz:

- **Vault secret'ı** `fcm_service_account_json` (push için). Dev'de push
  denenmeyecekse gerekmez; Edge Function bu secret yokken sessizce push'suz
  çalışır.
- **Edge Function'lar.** Dört fonksiyon (`create-booking-request`,
  `get-studio-info`, `send-appointment-reminders`, `send-aftercare`) da yalnızca
  prod'da deploy edilmiş durumda ve **kaynakları repoda değil**. İndirmek için:
  `supabase functions download <ad>` — indirildikten sonra `supabase/functions/`
  altında versiyonlanmalı.
- **Auth ayarları:** SMTP yapılandırması, e-posta şablonları, OTP uzunluğu.

## TestFlight'a sürüm çıkma

CI kullanılmıyor; derleme kendi Mac'inizde `fastlane` ile yapılıyor. Tek kişilik
bir projede hosted runner'ın asıl faydası ekip koordinasyonudur ve karşılığında
imzalama sertifikalarını CI'a taşıma külfeti gelir. Lane'ler CI'a taşınmaya
hazır yazıldı; gerektiğinde aynı `beta` lane'i bir runner'da çalışır.

### Bir kereye mahsus hazırlık

1. **App Store Connect'te uygulama kaydı** — bundle ID `studio.inkflowpro`.
   (Xcode'un kaydettiği App ID yeterli değil; ayrıca ASC'de uygulama açılmalı.)
2. **App Store Connect API anahtarı** — ASC → Users and Access → Integrations →
   Keys → `+`. Rol olarak *App Manager* yeterli. İnen `.p8` dosyası **bir kez**
   veriliyor; repo dışında güvenli bir yere koyun (`.gitignore` `*.p8` içeriyor).
3. **Ortam değişkenleri** — `~/.zshrc`'ye:

```bash
export ASC_KEY_ID="XXXXXXXXXX"
export ASC_ISSUER_ID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
export ASC_KEY_PATH="$HOME/.appstoreconnect/AuthKey_XXXXXXXXXX.p8"
export LANG="en_US.UTF-8"   # fastlane UTF-8 locale istiyor
```

### Sürüm çıkma

```bash
cd ios && fastlane beta
```

Lane şunları yapar: ASC API anahtarıyla kimlik doğrular, TestFlight'taki son
build numarasını okuyup bir artırır (aynı numarayı iki kez yüklemek reddedilir
ve pubspec'teki `+1` kendiliğinden değişmez), `config/prod.json` ile Flutter
release derlemesi alır, `gym` ile imzalayıp paketler, TestFlight'a yükler.

Yükleme **internal tester** grubuna gider — Beta App Review yok, dakikalar
içinde görünür. External tester eklemek her sürüm için bir inceleme turu demektir.

Yüklemeden sertifikaya kadar her şeyi denemeden önce:

```bash
cd ios && fastlane check   # sadece release derlemesi alır, yükleme yapmaz
```

## Android

Henüz kurulmadı. Play Console hesabı, upload keystore ve bir servis hesabı
JSON'u gerektirir. `android/app/build.gradle.kts` hâlâ release'i **debug
anahtarıyla** imzalıyor (dosyadaki `TODO`) — Play'e yükleme yapılmadan önce
gerçek bir keystore oluşturulmalı ve `key.properties` **`.gitignore`'a
eklenmelidir**.

## İleride CI'a geçilirse

`beta` lane'i olduğu gibi çalışır; eklenmesi gerekenler: imzalama sertifikasının
runner'a taşınması (`fastlane match` veya ASC API ile otomatik imzalama) ve
`ASC_*` değişkenlerinin repo secret'ı olarak tanımlanması. Maliyet notu: GitHub
Actions'ta macOS dakikası private repoda 10x sayılır, ücretsiz kota pratikte
ayda ~200 macOS dakikasıdır (bu projede build ~10-20 dk).

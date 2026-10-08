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

Şema `supabase/migrations/` altında versiyonlanır. **28 migration indirildi** ve
`supabase migration list` yerel ile uzak geçmişin birebir eşleştiğini doğruluyor.

`supabase db pull` bu projede çalışmaz: yerel klasör boşken uzak geçmişle
uyuşmadığı için `LegacyDbPullMigrationConflictError` verir ve çözüm olarak 28
kaydı "reverted" işaretlemeyi önerir — bu, her migration'ın SQL'inin tek
kopyasını siler. **O komutlar çalıştırılmamalı.** Dosyalar bunun yerine uzak
`supabase_migrations.schema_migrations` tablosundan doğrudan yazıldı.

### Migration'ı CLI dışından uygulamak: sürüm numarası tuzağı

Supabase panelinin SQL Editor'ü ve MCP `apply_migration` migration'ı
`schema_migrations`'a **uygulandığı anın saatiyle** yazar
(`20260924020233` gibi); yereldeki dosyanın adındaki yuvarlak numara
(`20260924120000`) değil. İkisi tutmayınca `supabase db push` "Remote
migration versions not found" diyerek durur ve **`migration repair
--status reverted` ile `db pull` önerir — bu projede ikisi de
çalıştırılmamalı** (yukarıya bakın).

2026-09-24'teki `guard_last_owner` tam olarak buna yol açtı; 2026-10-09'da
yerel dosya prod'daki numaraya (`20260924020233`) göre yeniden adlandırıldı
ve dev'in geçmişi de bu adlarla eşlendi.

Kural: migration'ı panelden ya da MCP ile uyguladıysan ya yerel dosyayı
yazılan sürüme göre yeniden adlandır, ya da SQL'in sonunda
`schema_migrations`'a dosyanın kendi numarasını yaz (2026-10-08'deki dört
migration bu yolla uygulandı). Doğrulama:
`supabase migration list` — Local ve Remote sütunları satır satır aynı olmalı.

### Dev projesi kuruldu

Migration takibi tablolar oluşturulduktan sonra başladığı için zincir boş bir
veritabanını ayağa kaldıramıyor: dokuz çekirdek tablo hiçbir migration'da
`create table` ile yaratılmıyor. Dev bu yüzden migration'lardan değil,
`supabase/baseline/schema.sql` anlık görüntüsünden kuruldu ve 28 migration
"uygulanmış" olarak işaretlendi. Ayrıntı ve yeni bir ortam kurma adımları:
`supabase/baseline/README.md`.

Dev'in durumu: 12 tablo, 38 politika, 12 fonksiyon, iki özel storage bucket'ı,
cron işi yok. `supabase migration list` yerel ile dev geçmişinin eşleştiğini
doğruluyor.

**Aftercare tetikleyicisi dev'de kendi URL'ine çevrildi.** Dump prod URL'iyle
geldiği için, düzeltilmeseydi dev'de tamamlanan bir test randevusu gerçek
müşteriye bakım e-postası gönderecekti.

### Dev'in bilinen tuzakları

2026-10-08'deki uçtan uca test turunda çıktılar:

- **Ücretsiz plan 7 gün hareketsizlikte duraklatılıyor.** Uygulama o zaman
  sessizce bağlanamıyor; Supabase panosundan veya `restore_project` ile geri
  açılır.
- **`auth.users` kayıt tetikleyicisi dev'de hiç yoktu.** Baseline yalnız
  `public` şemasını kapsadığı için girmemişti; elle eklendi. Ayrıntı ve
  kontrol sorgusu: `supabase/baseline/README.md`.
- **E-posta doğrulaması dev'de açık, prod'da kapalı** (autoconfirm). Dev'de
  kayıt olan kullanıcı önce e-postasını doğrulamalı; prod'da kayıt hemen
  oturum açar. Kayıt akışını sınarken hangi ortamda olduğunuzu bilin.
- Migration geçmişinin eşleşmesi ortamların eşit olduğu anlamına gelmiyor:
  tetikleyici, Edge Function'lar ve auth ayarları migration'la taşınmıyor.

### Dev projesinde ayrıca elle yapılması gerekenler

Migration'lar şemayı taşır ama şunları taşımaz:

- **Vault secret'ı** `fcm_service_account_json` (push için). Dev'de push
  denenmeyecekse gerekmez; Edge Function bu secret yokken sessizce push'suz
  çalışır.
- **Edge Function'lar.** Kaynakların altısı da `supabase/functions/` altında,
  ama dev'de yalnız `join-waitlist` deploy edilmiş. `create-booking-request`,
  `get-studio-info`, `send-appointment-reminders`, `invite-artist` ve
  `send-aftercare` dev'de yok; bu yüzden randevu talebi (Inbox), sanatçı daveti
  ve bakım e-postası dev'de sınanamıyor, prod'da sınanmalı.
- **Auth ayarları:** SMTP yapılandırması, e-posta şablonları, OTP uzunluğu.
- **Prod URL'i gömülü iki migration.** `schedule_appointment_reminders` ve
  `auto_aftercare_setup`, Edge Function adresi olarak prod projesinin URL'ini
  sabit içeriyor. Dev'e olduğu gibi uygulanırsa dev'deki cron ve tetikleyici
  **prod'un** fonksiyonlarını çağırır. Dev'de bu ikisi ya atlanmalı ya da URL
  dev projesininkiyle değiştirilmelidir.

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
3. **Ortam değişkenleri** — `~/.zshrc`'ye eklendi (2026-09-10). Yeni bir makinede
   tekrar gerekirse:

```bash
export ASC_KEY_ID="24M34TQ32Y"
export ASC_ISSUER_ID="9be9d5a7-4a1b-4a47-8e7d-fd67ca364675"
export ASC_KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_24M34TQ32Y.p8"
export LANG="en_US.UTF-8"   # fastlane UTF-8 locale istiyor
```

Key ID ve Issuer ID kimlik bilgisi değil, tanımlayıcıdır; gizli olan yalnızca
`.p8` dosyasıdır ve repoda durmaz (`.gitignore`'da `*.p8`). Dosya Apple'dan bir
kez indirilebiliyor — kaybolursa yeni bir anahtar üretip bu üç satırı
güncelleyin.

> **`~/.zshrc` yalnızca etkileşimli kabuklarda okunur.** Yani `fastlane beta`
> sizin terminalinizde çalışır ama bir betikten, `sh -c`'den ya da ileride bir
> CI runner'ından çalışmaz; hata da yanıltıcıdır:
> `key not found: "ASC_KEY_ID" (KeyError)`, üstelik `Failed to generate JWT
> token` satırının ardında. 2026-09-24'te bir build bu yüzden boşa gitti.
>
> Etkileşimli olmayan bir kabuktan çalıştırırken üçünü açıkça verin:
>
> ```bash
> cd ios && ASC_KEY_ID="24M34TQ32Y" \
>   ASC_ISSUER_ID="9be9d5a7-4a1b-4a47-8e7d-fd67ca364675" \
>   ASC_KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_24M34TQ32Y.p8" \
>   LANG=en_US.UTF-8 fastlane beta
> ```
>
> Kalıcı çözüm, üç satırı `~/.zshrc` yerine `~/.zshenv`'e taşımak: zsh onu her
> çağrılışta okur. CI'a geçildiğinde zaten runner'ın secret'ları kullanılacak.

Ayrıca: bu projede **Gemfile yok**, fastlane sistem geneline kurulu.
`bundle exec fastlane` "Could not locate Gemfile" der; doğrudan `fastlane`
çağırın.

### Kimlik doğrulamayı sınama

```bash
cd ios && fastlane verify
```

Hiçbir şey derlemez ve yüklemez; yalnızca API anahtarıyla App Store Connect'e
bağlanıp son TestFlight build numarasını okur. Anahtar, uygulama kaydı veya
ortam değişkenleri eksikse hata burada çıkar.

### "Yüklendi" testçinin gördüğü anlamına gelmiyor

`fastlane beta` "Successfully uploaded the new binary" dediğinde ve App Store
Connect'te build `VALID` göründüğünde iş bitmiş sayılmaz. Apple'ın ihracat/
şifreleme beyanı cevaplanmadan build **testçilere hiç açılmaz** ve bu hiçbir
yerde hata olarak görünmez: lane başarıyla biter, TestFlight'ta build yoktur.

2026-09-24'te build 2'den 8'e kadar yedi build bu yüzden görünmedi.

`ios/Runner/Info.plist` artık `ITSAppUsesNonExemptEncryption = false`
içeriyor, yani yeni build'ler takılmaz. Yine de bir yüklemeden sonra
şüphe duyarsan durumu şöyle doğrula:

```bash
cd ios && fastlane verify
```

ya da `buildBetaDetail.internalBuildState` alanına bak — `IN_BETA_TESTING`
görmeden build testçide yok demektir. `VALID` yalnızca Apple'ın işlemeyi
bitirdiğini söyler.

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

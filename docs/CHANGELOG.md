# CHANGELOG

Bu dosya, `PROJECT_MASTER_GUIDELINES.md` §7 kuralı gereği **her commit'ten önce** güncellenir. En yeni girdi en üstte. Her girdi: ne değişti, neden, ve hangi katmanları etkiledi (Flutter / DB / Storage).

---

## 2026-07-03 — Faz 1: Email randevu hatırlatıcıları (Resend + pg_cron)

Kullanıcı Faz 1 kapsamını değiştirdi: depozito ödemesi şimdilik uygulamadan tamamen çıkarıldı, hatırlatıcılar SMS yerine Email + WhatsApp olacak. Bu turda yalnızca Email tarafı ele alındı (kullanıcı isteğiyle WhatsApp sonraya bırakıldı).

### Mimari
- **DB:** `pg_cron` + `pg_net` extension'ları etkinleştirildi. `appointments.reminder_sent_at timestamptz` kolonu eklendi (hatırlatma gönderilen randevuları işaretlemek ve tekrar göndermemek için).
- **Secret yönetimi (Supabase Vault):** PostgREST `vault` şemasını hiç expose etmiyor, bu yüzden Edge Function'ların secret okuyabilmesi için `public.get_vault_secret(secret_name text)` adında SECURITY DEFINER bir RPC köprüsü yazıldı — yalnızca `service_role` EXECUTE edebiliyor (`anon`/`authenticated`'dan REVOKE edildi). İki secret Vault'a eklendi: `cron_secret` (rastgele üretilen, cron çağrısını doğrulamak için) ve `resend_api_key` (kullanıcının kendi Resend hesabından, yalnızca bir kez `vault.create_secret()` ile yazıldı — bir daha hiç SELECT ile geri okunmadı/gösterilmedi).
- **Edge Function `send-appointment-reminders`** (`verify_jwt=false`, custom `x-cron-secret` header ile korunuyor): 23-25 saat sonrasına düşen, `status='confirmed'` ve `reminder_sent_at IS NULL` randevuları tarar (saatte bir çalıştığı için örtüşen pencere — kaçırma riskini engelliyor). Her randevu için müşterinin email'i varsa Resend API'ye (`https://api.resend.com/emails`) bilingual (TR/EN, `studios.currency`'den türetilen locale) bir HTML email gönderiyor, başarılıysa `reminder_sent_at`'i güncelliyor. Email'i olmayan müşteriler `skippedNoEmail` olarak sayılıp atlanıyor (WhatsApp tarafı gelince onlar için ikinci bir kanal denenecek).
- **`pg_cron` job'ı** (`send-appointment-reminders-hourly`, `0 * * * *`): `net.http_post` ile Edge Function'ı tetikliyor, `x-cron-secret` header'ını Vault'tan alt sorguyla dolduruyor — secret hiçbir sorgu sonucunda görünür hale gelmiyor.
- **GRANT'ler:** bu projede hiçbir role varsayılan tablo erişimi olmadığı kuralı gereği, `service_role`'a `appointments` (select, update) ve `customers` (select) için açık GRANT eklendi.

### Güvenlik notu (önemli ders)
- Kullanıcı Resend API key'ini paylaşırken açıkça "bu key'i bir daha asla gösterme" talimatı verdi. Bu talimat uygulama süresince (ve sonrasında) korundu: key yalnızca `vault.create_secret()` çağrısının parametresi olarak bir kez kullanıldı, hiçbir committed dosyaya, transcript'e veya SQL SELECT sonucuna yazılmadı.
- Test sırasında Vault'tan okunan `cron_secret`'ı bir curl komutuna gömmeye çalışıldığında, Claude Code'un otomatik credential-leakage sınıflandırıcısı bunu reddetti. Bunun üzerine test yöntemi tamamen SQL-only bir yaklaşıma çevrildi: secret `net.http_post`'un `headers` parametresine alt sorgu olarak veriliyor (asla SELECT ile ekrana basılmadan), sonuç `net._http_response` tablosundan yalnızca `request_id` ile ayrı bir sorguda okunuyor. Bu pattern, secret gerektiren her test için standart hale getirildi.

### Test kapsamı
- Gerçek bir test randevusu (`test@example.com` müşteri email'i, randevu tarihi `now() + 24h`, status `confirmed`) oluşturulup fonksiyon SQL-only yöntemle tetiklendi: `{"sent":1,"skippedNoEmail":0,"failed":0,"total":1}`, HTTP 200. `appointments.reminder_sent_at` doğru şekilde güncellendi. Test verileri (geçici müşteri + randevu) sonrasında DB'den silindi.
- `flutter analyze`: bu turda Dart tarafında değişiklik yapılmadı (tamamen DB + Edge Function).

### Notlar
- `FROM_ADDRESS` şu an `onboarding@resend.dev` (Resend'in doğrulanmamış domain'ler için verdiği test adresi) — gerçek bir doğrulanmış domain eklendiğinde `send-appointment-reminders` Edge Function'ındaki `FROM_ADDRESS` sabiti güncellenmeli (kodda TODO ile işaretli).
- WhatsApp hatırlatıcıları ve sağlayıcı seçimi (Twilio vs Meta Cloud API) henüz ele alınmadı, roadmap'te bekliyor.

---

## 2026-07-03 — Faz 1: Public booking linki + KVKK/GDPR/CCPA compliance paketi

Roadmap'in Faz 1 maddeleri (3) ve (6): (4) SMS/Email hatırlatıcılar ve (5) depozito akışı, kullanıcının Twilio/Resend/Stripe hesabı henüz olmadığı için bilinçli olarak ertelendi.

### 1. Public booking linki
- **DB:** `studios.slug` kolonu — `generate_studio_slug()` + `BEFORE INSERT` trigger ile otomatik, benzersiz, URL-güvenli slug üretir (örn. "ali's Studio" → `ali-s-studio`). Mevcut stüdyo geriye dönük dolduruldu.
- **Edge Functions (Deno, `verify_jwt=false`, tamamen public):**
  - `get-studio-info` — `?slug=` alır, yalnızca stüdyo adını döndürür, PII yok.
  - `create-booking-request` — asıl anon yazma yolu. Roadmap "anon INSERT policy'li kayıt" öneriyordu; bunun yerine **daha güvenli bir mimari** seçildi: `appointment_requests`'e hiçbir anon/authenticated GRANT açılmadı, tüm yazma tek bir kontrollü Edge Function üzerinden `service_role` ile yapılıyor. Fonksiyon: gizli "honeypot" alanıyla botları sessizce yok sayar, IP başına stüdyo başına saatte 3 istekle rate limit uygular (IP asla ham saklanmaz — yalnızca SHA-256 hash'i, `booking_request_log` tablosunda), girdi doğrular, `appointment_requests`'e ekler.
  - Geliştirme sırasında bulundu: bu projede `service_role`'a bile hiçbir tabloda varsayılan GRANT yokmuş (her rol için açıkça yönetiliyor) — `studios`/`appointment_requests`/`booking_request_log` için gerekli minimum GRANT'ler eklendi.
- **Statik sayfa:** `public/booking.html` — bağımsız, tek dosyalık, build gerektirmeyen, iki dilli (EN/TR, `navigator.language`) form. Hiçbir Supabase API anahtarı içermez, yalnızca public Edge Function URL'lerine fetch atar. Deploy talimatları `public/README.md`'de (Claude'un bu ortamda `service_role` anahtarı olmadığı için canlı hosting yapılamadı — dosya hazır, kullanıcı herhangi bir statik hosting'e deploy edebilir).
- **Settings:** yeni "Public Booking Link" satırı, slug'dan URL üretip panoya kopyalıyor.
- **Test:** curl ile canlı uçtan uca doğrulandı — geçerli istek, honeypot (bot kaydı hiç DB'ye düşmedi), eksik alan, bilinmeyen stüdyo, 4. istekte rate limit (429). Preview aracıyla `booking.html` gerçek Edge Function'lara bağlanarak tarayıcıda da test edildi, Türkçe karakterler dahil DB'ye doğru düştü.

### 2. KVKK/GDPR/CCPA compliance paketi
- **GDPR/KVKK silme hakkı — gerçek bir bug'ı da düzeltti:** Araştırma sırasında bulundu: `customers` silindiğinde `appointments` ve `consent_forms` FK'leri **CASCADE** ile ayarlanmış — yani eski "sil" butonu bir müşteriyi silerken tüm randevu/onam geçmişini sessizce yok ediyordu. Çözüm: `customers.is_anonymized` kolonu + `anonymize_customer()` (SECURITY DEFINER, studio-scoped, `deletion_log`'a atomik audit kaydı düşer) RPC fonksiyonu. UI artık silme yerine anonimleştirme yapıyor: isim/e-posta/telefon temizleniyor, randevu/ödeme geçmişi korunuyor, anonimleştirilmiş kayıtlar listeden gizleniyor. Silme ikonuna dokununca artık KVKK/GDPR açıklamalı bir onay dialogu çıkıyor (tek dokunuşla geri dönüşsüz veri kaybı yok).
- **Bölge-farkındalıklı onam formu:** Ayrı bir `studios.region` kolonu eklemek yerine mevcut `studios.currency`'den türetildi (TRY→KVKK, EUR→GDPR, USD→CCPA/HIPAA-lite) — zaten toplanan veriyi yeniden kullanan bilinçli bir tasarım kararı. Onam formuna 5. bir onay kutusu eklendi, bölgeye göre metni değişiyor, `formData.regionConsent` içinde bölge + metin versiyonu + zaman damgasıyla saklanıyor.
- **REACH (mürekkep SKT uyarı rozetleri):** zaten önceki bir oturumda (full-feature test koşumunda) tamamlanmıştı, bu turda ekstra iş gerekmedi.

### Güvenlik taraması
- `flutter analyze`: sıfır uyarı.
- Supabase security advisor taraması bu turda eklenen 2 gerçek bulguyu ortaya çıkardı ve düzeltti: `anonymize_customer` yanlışlıkla `anon` rolüne de EXECUTE açıktı (artık yalnızca `authenticated`), ve iki yeni slug-üretim fonksiyonunda `search_path` sabitlenmemişti.

### Notlar
- `.claude/launch.json` eklendi (booking.html'i local önizlemek için basit bir `python3 -m http.server` config'i); `.claude/settings.local.json` (kişisel/makineye özel izin ayarları) `.gitignore`'a alındı, hiç commit edilmedi.

---

## 2026-07-02 — Para birimi seçimi (TRY/USD/EUR) + tam kapsamlı Light/Dark tema sistemi

Kullanıcı isteği: Finance ekranındaki para birimi bir enum'a bağlanıp Settings'ten seçilebilir olsun; ardından uygulamaya Settings'ten değiştirilebilen bir açık (light) tema eklensin.

### 1. Para birimi seçimi (TRY/USD/EUR)
- **DB:** `studios.currency` kolonu eklendi (varchar, default `'TRY'`, check constraint), kolon-bazlı client GRANT listesine dahil edildi (`name, address, phone, currency`) — abonelik kolonları hâlâ korumalı.
- **Flutter:** `lib/core/enums/app_currency.dart` — `AppCurrency` enum'u (TRY/USD/EUR), her biri sembol + ISO kodu + `NumberFormat` locale'i + platform ikonu (`currency_lira_rounded` / `attach_money_rounded` / `euro_symbol_rounded`) taşıyor.
- `StudioModel`e `currency` alanı eklendi; `StudioBloc`'a `UpdateStudioCurrency` event'i eklendi (mevcut `UpdateStudioName` ile aynı `_saveStudio` helper'ını paylaşıyor, kod tekrarı yok).
- Settings ekranına, Studio Name'in hemen altına, aynı seçim-dialog desenini (currency picker) kullanan bir **Currency** satırı eklendi.
- `finance_screen.dart` ve `take_payment_dialog.dart`'taki hardcoded `symbol: '₺'` / `Icons.attach_money` kaldırıldı; artık `StudioBloc`'tan okunan `studio.currency`'ye göre dinamik.

### 2. Tam kapsamlı Light/Dark tema sistemi
Kullanıcı, sadece bir mekanizma değil **tüm ekranların gerçekten light temada çalışmasını** istedi (kapsam kararı bilinçli olarak genişletildi).

- **`lib/core/theme/app_theme.dart`:** `AppTheme.light` / `AppTheme.dark` — marka renkleri (primary mor, secondary teal, error) her iki temada sabit; background/surface/onSurface ters çevrildi. `OnSurfaceOpacity` extension'ı (`colors.onSurfaceAt(x)`) tüm ekranlardaki eski `Colors.white.withValues(alpha: x)` kalıbının theme-aware karşılığı.
- **`lib/features/settings/bloc/theme_cubit.dart`:** `Cubit<ThemeMode>`, tercih `shared_preferences` ile cihaz-yerel olarak saklanıyor (stüdyo/backend verisi değil — para biriminden farklı olarak bu kişisel bir cihaz tercihi). Varsayılan `ThemeMode.dark` (proje kuralı: dark mode varsayılan).
- `main.dart`: `MaterialApp` artık `theme`/`darkTheme`/`themeMode` üçlüsünü kullanıyor, `ThemeCubit` `BlocBuilder` ile sarılı.
- Settings ekranına, Language kartının altına yeni bir **Appearance** bölümü ve **Theme** seçici (System/Light/Dark) eklendi — currency picker ile aynı `SimpleDialog` deseni.
- **14 dosyadaki tüm sabit renkler** (`lib/main.dart`, `home_screen.dart`, `login_screen.dart`, `register_screen.dart`, `calendar_screen.dart`, `select_inks_sheet.dart`, `take_payment_dialog.dart`, `customers_screen.dart`, `inventory_screen.dart`, `finance_screen.dart`, `inbox_screen.dart`, `consent_form_screen.dart`, `settings_screen.dart`, `paywall_screen.dart`) `Theme.of(context).colorScheme` üzerinden okuyacak şekilde yeniden yazıldı.
- `showTimePicker`/`showDatePicker` çağrılarındaki zorla `ThemeData.dark()` veren `builder` override'ları kaldırıldı — artık ambient uygulama temasını otomatik miras alıyorlar.
- `ConsentFormScreen`'deki imza kalemi rengi (`SignatureController.penColor`, `final` bir alan) artık `initState` yerine `didChangeDependencies`'te `Theme.of(context).colorScheme.onSurface` ile oluşturuluyor — `initState` içinde `Theme.of(context)` çağırmak güvenli değil (InheritedWidget henüz bağlı olmayabilir).

### Test kapsamı
- `flutter analyze`: sıfır uyarı.
- Light tema Calendar ekranında (varsayılan sekme) simülatörde görsel olarak doğrulandı.
- **Kalıcılık** (Settings'te Light seçip uygulamayı tamamen kapatıp yeniden açtığında hatırlanması) kullanıcı tarafından iPad simülatöründe bizzat test edildi ve doğrulandı — Claude'un kendi ortamında (Accessibility izni olmadan) dokunmadan test etme girişimleri NSUserDefaults/cfprefsd senkronizasyon tutarsızlıkları yüzünden güvenilir sonuç vermedi, bu yüzden nihai doğrulama kullanıcıya bırakıldı.

### Notlar
- Currency ve Theme aynı UI deseninde (`SimpleDialog` + seçenek listesi + check işareti) ama **farklı katmanlarda** saklanıyor: currency `studios` tablosunda (stüdyo çapında, tüm cihazlarda senkron), theme `shared_preferences`'ta (yalnızca bu cihaz). Bu ayrım bilinçli — para birimi iş verisi, tema kişisel bir tercih.

---

## 2026-07-02 — Onboarding testinde bulunan hataların düzeltilmesi

Faz 0 (60c717b) sonrası yapılan full feature test koşumunda ortaya çıkan gerçek kullanım hataları.

### Bulundu ve düzeltildi

**1. Onam formu imza yükleme hatası (Storage RLS eksikliği)**
- **Belirti:** Onam formu doldurulup "Confirm and Submit"e basıldığında hata veriyordu.
- **Kök neden:** `storage.objects` tablosunda RLS aktifti ama `signatures` bucket'ı için hiç policy tanımlı değildi — `customers` tablosunda daha önce çözülen "grant var, policy yok" sorununun storage versiyonu.
- **Çözüm (DB):** `signatures_bucket_rls_policies` migration'ı — `authenticated` rolüne `signatures` bucket'ında INSERT/SELECT/UPDATE/DELETE policy'leri eklendi.
- **Doğrulama:** Onam formu başarıyla kaydedildi, imza dosyası `storage.objects`'te görüldü.

**2. Stüdyo adı düzenlerken crash (`TextEditingController` disposed)**
- **Belirti:** Settings > Stüdyo Adı düzenleme diyaloğunda "Save"e basınca `_dependents.isEmpty` assertion'ı ile uygulama kırmızı hata ekranına düşüyordu.
- **Kök neden:** `await showDialog()` döndüğü an `controller.dispose()` çağrılıyordu, ama dialog'un kapanış animasyonu o sırada hâlâ sürüyor ve `TextField` controller'ı kullanmaya devam ediyordu.
- **Çözüm (Flutter):** `lib/features/settings/views/settings_screen.dart` — dialog içeriği kendi `TextEditingController` yaşam döngüsünü yöneten ayrı bir `_EditStudioNameDialog` `StatefulWidget`'ına taşındı (controller `initState`'te oluşturulur, `dispose`'da serbest bırakılır — Flutter'ın kendi zamanlamasına bırakıldı).

**3. Görünmez dokunma (ripple) efekti — 3 ekran**
- **Belirti:** Debug console'da tekrarlayan "ListTile background color or ink splashes may be invisible" assertion'ı; kartlara dokununca görsel geri bildirim yoktu.
- **Kök neden:** `ListTile`/`CheckboxListTile`/`SwitchListTile` widget'ları, arka plan rengi olan bir `Container`/`DecoratedBox`'a doğrudan sarılmıştı — ink splash'lar en yakın `Material` ata üzerinde boyanır, araya giren `DecoratedBox` bunu görünmez kılıyordu.
- **Çözüm (Flutter):** Etkilenen 3 dosyada ilgili liste widget'ları `Material(type: MaterialType.transparency)` ile sarmalandı:
  - `lib/features/settings/views/settings_screen.dart` (`_SettingsCard`)
  - `lib/features/appointments/views/select_inks_sheet.dart` (mürekkep seçim listesi)
  - `lib/features/consent_forms/views/consent_form_screen.dart` (`_buildSwitchListTile`)

**4. Inbox ekranında dynamic island çakışması (SafeArea eksikliği)**
- **Belirti:** Inbox sekmesinin başlığı, diğer sekmelerin aksine cihazın dynamic island / status bar bölgesine çok yakın/altında görünüyordu.
- **Kök neden:** `InboxScreen`, diğer tüm sekmelerden (`CalendarScreen`, `CustomersScreen`, `InventoryScreen`, `FinanceScreen`) farklı olarak kendi `Scaffold`/`AppBar`'ına sahip değildi; `AppBar`'ın otomatik sağladığı üst güvenli alan boşluğu (safe-area padding) yoktu.
- **Çözüm (Flutter):** `lib/features/inbox/views/inbox_screen.dart` — diğer sekmelerle tutarlı `Scaffold` + şeffaf `AppBar` (`l10n.navInbox` başlığıyla) eklendi.

### Test kapsamı (bu oturumda doğrulanan uçtan uca senaryolar)
- Auth: sign up, sign in, sign out, oturum kalıcılığı
- RevenueCat: trial → paywall kilidi → Test Store satın alma → otomatik kilit açma → Settings'te "Active" durumu
- Multi-tenant izolasyon: `studio_id` DB default'u (`current_studio_id()`) hiçbir Dart kodu göndermeden doğru atandı
- Customers: ekleme, listeleme, silme (Türkçe karakter desteği dahil)
- Inventory: ekleme, SKT geçmiş/gelecek rozet mantığı (REACH takibi)
- Appointments: ekleme, durum değiştirme, mürekkep bağlama (appointment_inks)
- Consent Forms: 4 sağlık sorusu + imza + Storage upload
- Finance/Payments: ödeme alma, aylık gelir toplamı, ödeme geçmişi
- Inbox: onayla (→ otomatik müşteri oluşturma) / reddet akışı

### Notlar
- `appointment_requests` tablosunda `studio_id = NULL` olan tarihi bir test kaydı (`Barış Manço`, 2026-06-07) tespit edildi — multi-tenant mimariden önce eklenmiş, RLS onu doğru şekilde tüm stüdyolardan gizliyor (izolasyon çalışıyor). Dokunulmadı, kullanıcı isterse temizlenecek.
- `ios/Runner.xcodeproj/.../swiftpm/Package.resolved` ve `ios/Runner.xcworkspace/.../swiftpm/Package.resolved` bu oturumda RevenueCat SPM paketi ilk kez çözümlenirken oluştu; `pubspec.lock` ile aynı gerekçeyle (reproducibility) commit'e dahil edildi.

---

## 2026-07-02 — Faz 0: Subscription paywall mimarisi (RevenueCat) + Settings ekranı

Bkz. commit `60c717b`. Detaylar için `PROJECT_MASTER_GUIDELINES.md` §5.3 Faz 0 girdisine bakınız.

- DB: `studios` tablosuna `subscription_status`/`trial_ends_at`/`subscription_expires_at` + kolon-bazlı UPDATE grant kısıtlaması
- Flutter: `SubscriptionBloc`, `PaywallScreen`, `_AppGate`, gerçek `SettingsScreen`, `StudioBloc`
- RevenueCat SDK entegrasyonu (`purchases_flutter`), API key yokken DB-tabanlı 14 günlük trial fallback

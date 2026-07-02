# CHANGELOG

Bu dosya, `PROJECT_MASTER_GUIDELINES.md` §7 kuralı gereği **her commit'ten önce** güncellenir. En yeni girdi en üstte. Her girdi: ne değişti, neden, ve hangi katmanları etkiledi (Flutter / DB / Storage).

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

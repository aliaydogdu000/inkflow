# PROJECT_MASTER_GUIDELINES.md — InkFlow Sistem Kuralları

> **Bu dosyanın amacı:** Her geliştirme oturumunda tekrar tekrar talimat vermek yerine, AI asistanın (ve yeni geliştiricilerin) uyacağı kesin kuralları tek yerde toplamak. Bu dosya değişmedikçe buradaki kurallar bağlayıcıdır.
>
> **Proje:** InkFlow — Dövme stüdyoları için multi-tenant, mobil öncelikli SaaS (Flutter + Supabase). Hedef pazarlar: ABD, Avrupa, Türkiye.

---

## 1. KOD YAZIM STANDARTLARI (KESİN KURALLAR)

### 1.1 Çıktı / Token Disiplini
- **Sadece değişen kod bloklarını ver.** Dosyanın tamamını, yalnızca dosya yeniyse veya baştan sona değişiyorsa yaz.
- Değişmeyen boilerplate'i `// ... (mevcut kod aynen kalıyor) ...` yorumuyla atla.
- Her kod bloğunun başına hedef dosya yolunu yaz (örn. `lib/features/customers/bloc/customer_bloc.dart`).
- Açıklamaları kısa tut; kodun kendisi ana çıktıdır.

### 1.2 Mimari Kurallar
- **UI ve Business Logic KESİNLİKLE ayrılır.** Widget'lar asla doğrudan `Supabase.instance.client` çağırmaz. Akış her zaman: `View → Bloc (Event) → Repository → Supabase`.
- Her feature kendi klasöründe yaşar: `lib/features/<feature>/{bloc,views}/`. Veri katmanı `lib/data/{models,repositories}/` altındadır.
- Her BLoC dosya üçlüsü ayrıdır: `<x>_bloc.dart`, `<x>_event.dart`, `<x>_state.dart`. Bloc dosyası event/state dosyalarını `export` eder.
- Event ve State sınıfları `Equatable` extend eder, `props` eksiksiz doldurulur.
- Repository'ler constructor'da `SupabaseClient? client` alır (test edilebilirlik için), varsayılan `Supabase.instance.client`.
- Repository'ler model döndürür (`CustomerModel` vb.), asla ham `Map`/`List<dynamic>` döndürmez.
- Modeller: `Equatable` + `fromJson` + `toJson` + `copyWith`. `toJson` yalnızca null olmayan opsiyonel alanları ekler (DB default'larını ezmemek için — özellikle `studio_id` ve `id` alanları).
- **`studio_id` client'tan ASLA gönderilmez/set edilmez.** DB katmanı (`current_studio_id()` default + RLS) bunu kendisi çözer.

### 1.3 Flutter / Dart Kalite Kuralları
- Async işlem sonrası `BuildContext` kullanmadan önce **`context.mounted` kontrolü zorunludur** (`if (!context.mounted) return;`).
- `StatefulWidget`'larda tüm controller'lar (`TextEditingController`, `SignatureController` vb.) `dispose()` edilir.
- Hata mesajları kullanıcıya ham exception olarak gösterilmez; BLoC katmanında error-code enum'una map edilir (bkz. `AuthErrorCode` deseni), UI katmanında l10n ile lokalize edilir.
- **Tüm kullanıcıya görünen metinler `AppLocalizations` üzerinden gelir** (`lib/l10n/`, EN + TR). Hardcoded string yasak.
- Tarihler DB'ye **UTC ISO8601** yazılır, okunurken `.toLocal()` çevrilir. Saat içermeyen `date` kolonları `YYYY-MM-DD` string formatında gönderilir.
- Deprecated API kullanılmaz (`withOpacity` yerine `withValues(alpha:)` gibi). `flutter_lints` uyarısız derlenir.
- Yeni bağımlılık eklerken önce mevcut pubspec'e bak; gereksiz paket ekleme.

### 1.4 UI / UX Standartları
- **Görsel dil: monokrom** (2026-10 yeniden tasarım, referans: ASCII Studio). Zemin kırık beyaz / siyaha yakın, kartlar beyaz / antrasit + ince çizgi kenarlık, tek vurgu rengi mürekkep (açık temada siyah, koyuda kırık beyaz). Renk yalnız durum tonlarında (`success` / `warning` / `danger` / `info`) ve yalnız `StatusPill` ile görünür. Gradyan, cam efekti (BackdropFilter) ve gölgeli parlama **yok**.
- **Tek kaynak `lib/core/theme/app_theme.dart`.** Renk `Theme.of(context).colorScheme` ya da `AppColors.of(context)` (card/tile/line/muted/faint + durum tonları), yazı `Theme.of(context).textTheme` (Geist; `AppTheme.sectionLabel` mono başlık), köşe `AppRadius` (sm 8 / md 12 / lg 16 / xl 20 / pill). Ekranda gömülü hex, `fontSize:`, `TextStyle(` içinde renk/boyut ve sayısal `BorderRadius.circular(…)` **yasak**; yeni bir değer gerekiyorsa önce temaya eklenir.
- **Bileşenler temadan gelir.** Buton, input, kart, diyalog, bottom sheet, chip, switch, snackbar, nav rail stili `ThemeData` içinde tanımlı; ekranda `styleFrom`, `InputDecoration`'a `fillColor/border/labelStyle`, `AlertDialog.backgroundColor` gibi görünüm override'ı yapılmaz (`InputDecoration` yalnız `labelText/hintText/prefixIcon/suffixIcon` alır). Ortak parçalar: `Card` + `Padding` (serbest kart), `GroupedTile` (ardışık satırlar tek kart), `StatusPill` (durum etiketi), `PickerField` (tarih/saat/fotoğraf seçici — input'larla aynı görünüm), `SectionLabel` (`// BAŞLIK`), `StatCard`, auth için `AuthLogo/AuthCard/AuthPrimaryButton`.
- **Dark mode varsayılandır**; açık tema aynı token'lardan türer, Ayarlar'dan seçilir. İki temada da doğrulanmayan ekran bitmiş sayılmaz.
- Responsive kural: `>= 600px` genişlikte `NavigationRail`, altında yüzen alt çubuk `_FloatingNavBar` (4 ana sekme + Diğer; bkz. `home_screen.dart`).
- Yıkıcı işlemler (silme, iptal) her zaman onay dialog'u ister.
- Liste ekranları üç durumu her zaman işler: Loading (indicator), Error (retry butonlu), Empty (yönlendirici boş durum mesajı).
- Tipografi notu: Geist'te ₺ glifi yok; Flutter eksik glifi platform fontundan tamamlar (iOS SF, Android Roboto). Para birimi simgesi için ayrıca bir şey yapılmaz, ama yeni bir font eklerken Türkçe + ₺ kapsamı kontrol edilir.

---

## 2. MİMARİ ÖZET

### 2.1 Katmanlar
```
UI (views)  →  BLoC (event/state)  →  Repository  →  Supabase (PostgREST + Auth + Storage)
```
- State management: `flutter_bloc ^9`. DI: `RepositoryProvider` + `BlocProvider` (main.dart'ta merkezi).
- Auth akışı: `AuthBloc` → `_AuthGate` (main.dart) → `Authenticated` ise `HomeScreen`, değilse `LoginScreen`.

### 2.2 Multi-Tenant Veritabanı (Supabase) — MEVCUT VE ÇALIŞIR DURUMDA
- `auth.users` INSERT → `handle_new_user()` trigger'ı → otomatik `studios` kaydı + `owner` rolüyle `artists` kaydı.
- `current_studio_id()` (SECURITY DEFINER): giriş yapan kullanıcının `artists.user_id = auth.uid()` üzerinden `studio_id`'sini döndürür. Yalnızca `authenticated` rolü EXECUTE edebilir.
- `customers`, `appointments`, `appointment_requests`, `inventory`, `consent_forms`, `payments` tablolarında `studio_id DEFAULT current_studio_id()`.
- Tüm tablolarda RLS aktif: `studio_id = current_studio_id()` (SELECT/INSERT/UPDATE/DELETE). `appointment_inks` parent appointment üzerinden izole.
- **Sonuç:** Dart tarafı studio bilgisiyle hiç uğraşmaz; izolasyon DB garantisidir. Yeni tablo eklerken şablon: `studio_id uuid DEFAULT current_studio_id()` + 4 CRUD policy + `authenticated` GRANT.

### 2.3 Mevcut Modüller
| Modül | Durum |
|---|---|
| Auth (login/register, EN-TR l10n, error mapping) | ✅ |
| Customers (CRUD + arama) | ✅ |
| Appointments (takvim, müşteri/consent/ink join'leri, durum yönetimi) | ✅ |
| Consent Forms (imza + checkbox'lar, Storage'a imza upload) | ✅ |
| Inbox (appointment_requests, onay/red) | ✅ |
| Inventory (mürekkep: marka, lot no, SKT, açılma tarihi, soft delete) | ✅ |
| Finance (payments: tutar, tip, yöntem) | ✅ |
| Settings | ✅ (hesap, stüdyo adı, para birimi, abonelik durumu, dil, tema, sign-out) |
| Tema (Light/Dark) | ✅ Settings'ten seçilebilir, tüm ekranlar theme-aware |

---

## 3. GLOBAL UYUMLULUK GEREKSİNİMLERİ (COMPLIANCE)

Yeni geliştirilen her özellik aşağıdaki matrise göre değerlendirilir. Consent form, müşteri verisi veya sağlık verisine dokunan her PR bu bölüme referans vermek zorundadır.

### 3.1 Avrupa — GDPR + REACH
- **Silinme hakkı (Right to Erasure):** Müşteri detayında "Verileri Kalıcı Sil / Anonimleştir" aksiyonu. Yasal saklama gereği consent form iskeletinin tutulması gerekiyorsa kişisel alanlar anonimleştirilir (`name → 'ERASED'`, email/phone → NULL), imza dosyası Storage'dan silinir. Silme işlemi `deletion_log` tablosuna denetim kaydı düşer.
- **Veri taşınabilirliği:** Müşteri verisini JSON/PDF olarak dışa aktarma (Faz 2).
- **REACH (mürekkep regülasyonu):** Inventory'de lot no + SKT takibi zaten var. UI'da vurgulanacak: SKT'si geçen/yaklaşan mürekkepler için uyarı rozeti; randevuya SKT'si geçmiş mürekkep bağlanırken engel/uyarı; consent-form ↔ appointment_inks ilişkisi sayesinde "hangi seansta hangi lot kullanıldı" izlenebilirliği raporlanabilir olacak.
- Consent formlarına GDPR açık rıza checkbox'ı (veri işleme amacı + saklama süresi metniyle).

### 3.2 ABD — HIPAA-Lite + CCPA
- **HIPAA-Lite yaklaşımı:** Sağlık/alerji yanıtları (`form_data` içindeki health alanları) genel müşteri profilinden **izole tutulur**: liste ekranlarında asla gösterilmez, yalnızca consent form detayında, o form özelinde açılır. Uzun vadede `form_data`'nın sağlık bölümü ayrı bir `consent_health_data` tablosuna taşınır ve Supabase Vault / `pgsodium` ile kolon düzeyinde şifrelenir; RLS'e ek olarak yalnızca `owner`/`artist` rolü okuyabilir.
- İmza dosyaları private bucket'ta kalır; public URL üretilmez, yalnızca kısa ömürlü signed URL kullanılır.
- **CCPA:** "Do Not Sell My Personal Information" gereksinimi bizde veri satışı olmadığı için bilgilendirme metniyle karşılanır; silme + erişim talebi akışı GDPR mekanizmasını yeniden kullanır (tek "Data Rights" altyapısı, üç pazar).

### 3.3 Türkiye — KVKK
- Consent form ekranına **KVKK Aydınlatma Metni** bölümü + ayrı onay checkbox'ı eklenir (`form_data.kvkkConsent: true` + zaman damgası).
- Aydınlatma metni l10n üzerinden TR locale'de gösterilir; stüdyonun kendi metnini yükleyebilmesi Faz 2.
- Açık rıza kayıtları form_data içinde zaman damgalı ve versiyonlu tutulur (`consentTextVersion`).

### 3.4 Ortak Kural
- Yeni consent form şeması **bölge-farkındalıklı** tasarlanır: `form_data` içine `region: 'eu' | 'us' | 'tr'` ve o bölgenin zorunlu checkbox seti dinamik render edilir. Tek ekran, üç pazar.

---

## 4. IAP / PAYWALL MİMARİSİ (RevenueCat)

### 4.1 Model
- Abonelik **stüdyo bazlıdır** (kullanıcı bazlı değil): RevenueCat `app_user_id = studio_id`. Böylece ileride çok sanatçılı stüdyoda tek abonelik yeter.
- Planlar: Aylık + Yıllık (yıllıkta indirim). 7–14 gün ücretsiz deneme. Entitlement adı: **`pro`**.
- Kaynak: `purchases_flutter` (RevenueCat SDK). Webhook → Supabase Edge Function → `studios.subscription_status` + `subscription_expires_at` kolonları senkron tutulur (server-side doğruluk kaynağı).

### 4.2 Kilitleme Mimarisi (Router/Auth Seviyesinde — ZORUNLU DESEN)
- `SubscriptionBloc` (veya Cubit) global sağlanır; state'leri: `SubscriptionUnknown / Trial / Active / Expired`.
- `main.dart`'taki `_AuthGate` **`_AppGate`**'e evrilir; karar zinciri:

```
AuthState kontrolü:
  Unauthenticated        → LoginScreen
  Authenticated:
    SubscriptionState kontrolü:
      Unknown (yükleniyor) → SplashScreen
      Trial | Active       → HomeScreen
      Expired | None       → PaywallScreen   ← tüm sekmeler kilitli,
                                               tek çıkış: satın alma veya sign-out
```

- Kilit **tek noktada** (gate seviyesinde) uygulanır; tek tek ekranlara "abone misin?" kontrolü serpiştirilmez.
- Savunma derinliği: kritik RLS policy'lerine ileride `subscription_status IN ('trial','active')` şartı eklenebilir (server-side kilit, Faz 2).
- Paywall UI: Glassmorphism kart, aylık/yıllık toggle, "restore purchases" butonu, yasal linkler (App Store/Play Store zorunluluğu).

---

## 5. RAKİP ANALİZİ VE FEATURE PARITY YOL HARİTASI

### 5.1 Rakipler
| | **Salonist** (salonist.io) | **TattooStudioPro** (tattoostudiopro.com) |
|---|---|---|
| Konum | Genel salon/spa dikeyi, ~$59/ay | Dövme dikeyi, Solo $29/ay |
| Güçlü yanları | Personel/vardiya + payroll, pazarlama otomasyonu, loyalty, multi-location, POS | Dövmeye özel formlar (intake, health, guardian, photo release), depozitolu online booking (Stripe), sınırsız SMS hatırlatma |

### 5.2 Eksik Özellik Matrisi (Onlarda var → Bizde yok)
| # | Özellik | Salonist | TSP | InkFlow |
|---|---|:-:|:-:|:-:|
| 1 | Public booking linki (login'siz randevu talebi — **anon insert**) | ✅ | ✅ | ❌ |
| 2 | SMS/Email otomatik randevu hatırlatıcıları | ✅ | ✅ | ❌ |
| 3 | Depozito (deposit) tahsilatı — booking sırasında ödeme | ✅ | ✅ | ❌ (payments var, booking'e bağlı değil) |
| 4 | Gelişmiş personel/vardiya yönetimi (çalışma saatleri, izin, komisyon) | ✅ | 🔶 | ❌ (artists tablosu var, UI yok) |
| 5 | Sadakat/Loyalty programı (puan, referral) | ✅ | ❌ | ❌ |
| 6 | Pazarlama otomasyonu (email/SMS kampanya, kupon) | ✅ | ❌ | ❌ |
| 7 | Zengin form builder (intake, guardian, photo release, aftercare) | 🔶 | ✅ | 🔶 (tek sabit consent form) |
| 8 | Raporlama/Analitik dashboard (gelir, doluluk, KPI) | ✅ | ✅ | ❌ |
| 9 | Müşteriye otomatik aftercare (bakım talimatı) gönderimi | ❌ | ✅ | ❌ |
| 10 | Gift card / paket satışı | ✅ | ❌ | ❌ |
| 11 | Multi-location (çok şubeli stüdyo) | ✅ | ❌ | 🔶 (şema uygun, ürünleşmedi) |
| 12 | Portfolio / flash tasarım galerisi | ❌ | 🔶 | ❌ |

### 5.3 Geliştirme Yol Haritası

**Faz 0 — Monetizasyon Temeli (İlk sprint'ler)** ✅ TAMAMLANDI (2026-07-02)
1. ✅ RevenueCat + PaywallScreen + `_AppGate` (Bölüm 4 mimarisi). API key'ler `--dart-define=REVENUECAT_APPLE_KEY / REVENUECAT_GOOGLE_KEY` ile verilir; key yokken DB-tabanlı 14 gün trial fallback çalışır. `studios` tablosuna `subscription_status/trial_ends_at/subscription_expires_at` eklendi; client bu kolonları GÜNCELLEYEMEZ (kolon-bazlı GRANT). RevenueCat Test Store üzerinden uçtan uca doğrulandı (2026-07-02): trial bitişi → paywall kilidi → satın alma → otomatik kilit açma. Bekleyen: gerçek App Store Connect / Google Play Console ürünleri (şu an yalnızca RevenueCat Test Store bağlı), webhook → Edge Function senkronu, gerçek Terms/Privacy URL'leri (`paywall_screen.dart` içindeki TODO).
2. ✅ Settings ekranı: hesap (email), stüdyo adı düzenleme (`StudioBloc`), abonelik durumu, dil, sign-out.

**Faz 1 — Parite Kritikleri (MVP+)**
3. ✅ **Public booking linki** (2026-07-03): `public/booking.html` (bağımsız statik sayfa, deploy talimatları `public/README.md`'de) → `create-booking-request` Edge Function (`service_role` ile tek kontrollü yazma yolu — literal roadmap metnindeki "anon INSERT policy" yerine, honeypot + IP-hash rate limit + doğrulamayı tek noktada toplayan daha güvenli bir mimari tercih edildi) → `appointment_requests`. `studios.slug` ile stüdyo bazlı link. Inbox modülü bu talepleri zaten okuyor. Bekleyen: statik sayfanın gerçek bir domain'e deploy edilmesi (Claude'un bu ortamda `service_role` anahtarı yok, canlı hosting yapılamadı).
4. **Email/WhatsApp hatırlatıcılar** (kapsam kullanıcı isteğiyle SMS yerine Email+WhatsApp olarak değiştirildi, 2026-07-03):
   - ✅ **Email tarafı tamamlandı** (2026-07-03): `send-appointment-reminders` Edge Function (Resend API) + `pg_cron` (saatte bir, 23-25 saatlik örtüşen pencere) + `appointments.reminder_sent_at` kolonu. Secret'lar (`resend_api_key`, `cron_secret`) Supabase Vault'ta, `public.get_vault_secret()` SECURITY DEFINER RPC köprüsüyle (yalnızca `service_role`) okunuyor — PostgREST `vault` şemasını expose etmediği için gerekli. Gerçek bir test randevusuyla uçtan uca doğrulandı: email teslim edildi, `reminder_sent_at` güncellendi.
   - **WhatsApp tarafı bekliyor:** kullanıcı önce sadece Email'i istedi, WhatsApp sonra eklenecek (sağlayıcı henüz seçilmedi — Twilio vs Meta Cloud API).
5. **Depozito akışı:** Faz 1 kapsamından kullanıcı isteğiyle çıkarıldı (2026-07-03) — uygulamada şimdilik depozito ödemesi olmayacak. `payments.payment_type = 'deposit'` şemada duruyor ama kullanılmıyor; ileride tekrar gündeme gelirse Stripe hesabı gerekecek.
6. ✅ **Compliance paketi** (2026-07-03): Bölge-farkındalıklı consent form onay kutusu (KVKK/GDPR/CCPA — `studios.currency`'den türetilen bölge), GDPR/KVKK silme→anonimleştirme aksiyonu (`anonymize_customer` RPC + `deletion_log` audit + `customers.is_anonymized`; bu arada hard-delete'in CASCADE ile randevu/onam geçmişini sessizce sildiği bir bug da düzeltildi), SKT uyarı rozetleri (REACH) zaten önceki bir oturumda tamamlanmıştı.

**Faz 2 — Operasyonel Derinlik**
7. ✅ **Personel yönetimi** (2026-07-03, kullanıcı tarafından iki hesapla uçtan uca test edildi): Sanatçı davet akışı — deep-link altyapısı olmadığı için email-eşleştirmeli basit bir yol seçildi (`invite_artist` RPC + `invite-artist` Edge Function bilgilendirici Resend emaili gönderiyor, davetli normal Register ekranından kaydolunca `handle_new_user` tetikleyicisi onu doğru stüdyoya otomatik bağlıyor, yeni stüdyo açmıyor). Çalışma saatleri (`artists.working_hours` jsonb, haftalık basit program). Takvimde sanatçı filtresi + randevu formunda opsiyonel sanatçı ataması. Owner/artist rol ayrımı: personel yönetimi + Finance tab'ı owner-only, geri kalan modüller herkese açık. Araştırma sırasında bulunan gerçek bir güvenlik açığı da düzeltildi: `artists_update_own` RLS policy'si kolon kısıtlaması yapmıyordu, herhangi bir sanatçı kendi `role`'unu `'owner'`'a çevirebiliyordu — column-level GRANT ile kapatıldı (bkz. `docs/CHANGELOG.md`).
8. ✅ **Raporlama dashboard'u** (2026-07-04, kullanıcı testi bekliyor): Finance sekmesi Genel Bakış / Ödemeler olarak ikiye ayrıldı. Genel Bakış: dönem seçici (Bu Ay/Geçen Ay/Son 6 Ay, cache'ten anında), dönem cirosu + doluluk % + no-show % stat kartları, 6 aylık ciro trendi ve günlük yoğunluk grafikleri (`fl_chart`), top-5 mürekkep. Randevulara `completed`/`no_show` durumları eklendi (DB migration gerekmedi — status kısıtsız varchar). Doluluk gün bazlı tanımlandı (randevularda süre alanı yok); detay `docs/CHANGELOG.md`'de.
9. ✅ **Form builder v1 — şablonlu formlar** (2026-07-04, kullanıcı testi bekliyor): 4 gömülü şablon (Sağlık/Kabul, Veli/Vasi Onamı, Fotoğraf İzni, Bakım Onayı), hepsi imzalı + bölge-uyum onaylı. `consent_forms.form_type` + `(appointment_id, form_type)` unique index; randevu kartında "Formlar x/4" chip'i → şablon seçme sheet'i. Eski sabit form intake şablonuna evrildi, mevcut kayıtlar veri dönüşümsüz uyumlu. Stüdyonun kendi sorularını tanımlayabildiği gerçek form tasarımcısı ileriki faza bırakıldı (kullanıcı kararı).
10. ✅ **Otomatik aftercare** (2026-07-04, canlıda uçtan uca test edildi): randevu `completed` olduğunda DB trigger'ı (`trg_appointment_completed_aftercare`) → pg_net → `send-aftercare` Edge Function → Resend ile iki dilli bakım talimatı emaili. `appointments.aftercare_sent_at` tekrar göndermeyi engeller. Tamamen sunucu tarafı, Flutter değişikliği yok. Stüdyoya özel metin ileriki faz.
11. ✅ **UI/UX cilalama paketi** (2026-07-05, kullanıcı testi bekliyor): FAB çakışması 4 ekranda düzeltildi, randevu kartı sadeleştirilip detay sayfasına ayrıldı, yeni Ana Ekran (Dashboard) ilk sekme oldu, Envanter/Personel'e arama eklendi. Detay `docs/CHANGELOG.md`'de.
12. ✅ **Push bildirimi — altyapı** (2026-07-05, kod/altyapı tamamlandı, gerçek teslimat kullanıcının Firebase/APNs kurulumunu + fiziksel cihaz testini bekliyor): `device_tokens` tablosu, `create-booking-request`'te FCM v1 gönderimi (Deno `crypto.subtle` ile elle yazılmış JWT/OAuth2 akışı), Flutter tarafında `firebase_core`/`firebase_messaging` + token kayıt servisi. iOS deployment target 13.0 → 15.0 (Firebase SPM zorunluluğu). Detay ve kullanıcının tamamlaması gereken adımlar `docs/CHANGELOG.md`'de.

**Faz 3 — Büyüme**
13. Loyalty/referral programı (puan tablosu + kampanya).
14. Pazarlama otomasyonu (kupon, toplu email — İYS/GDPR opt-in zorunlu).
15. Multi-location: `studios` → `locations` alt tablosu; RLS zinciri korunur.
16. Portfolio/flash galerisi + public stüdyo profili (booking linkiyle birleşik).
17. Gift card / seans paketi satışı.

> **Kural:** Roadmap'te önceliklendirme değişiklikleri bu dosyada güncellenir; "hangi fazdayız" sorusunun cevabı bu bölümdür.

---

## 6. YENİ TABLO / ÖZELLİK EKLEME KONTROL LİSTESİ
1. [ ] Tabloda `studio_id uuid DEFAULT current_studio_id()` var mı? (public booking gibi anon akışlar hariç)
2. [ ] RLS aktif + 4 CRUD policy + `authenticated` GRANT yazıldı mı? **Yeni bir Storage bucket'ı kullanılıyorsa `storage.objects` için de aynı kural geçerli** — bucket `public: true` olsa bile yazma (insert/update/delete) işlemleri RLS policy olmadan reddedilir (bkz. `docs/CHANGELOG.md` 2026-07-02, imza yükleme hatası).
3. [ ] Migration `apply_migration` ile isimlendirilerek uygulandı mı? Supabase advisors (security) tarandı mı?
4. [ ] Model: Equatable + fromJson/toJson/copyWith, toJson null alan göndermiyor mu?
5. [ ] Repository → BLoC → View zinciri kuruldu mu, UI'da business logic sızıntısı yok mu?
6. [ ] EN + TR l10n anahtarları eklendi mi?
7. [ ] Loading/Error/Empty durumları işlendi mi? `context.mounted` kontrolleri var mı?
8. [ ] Yeni bir `showDialog`/`showModalBottomSheet` içeriği kendi `TextEditingController`'ını mı yönetiyor? Öyleyse controller'ı ayrı bir `StatefulWidget`'ta `initState`/`dispose` ile yönet — `await showDialog()` döndükten hemen sonra dispose etmek, kapanış animasyonu sürerken widget'ı kırar.
9. [ ] Yeni bir `ListTile`/`CheckboxListTile`/`SwitchListTile`, arka plan rengi olan bir `Container`/`DecoratedBox`'a doğrudan mı sarılıyor? Öyleyse `Material(type: MaterialType.transparency)` ile sarmala (aksi halde ripple efekti görünmez olur).
10. [ ] Yeni ekran diğer sekmelerle tutarlı `Scaffold` + `AppBar` kullanıyor mu? (AppBar olmadan dynamic island/status bar ile içerik çakışır.)
11. [ ] Compliance matrisi (Bölüm 3) etkileniyor mu? Etkileniyorsa hangi maddeyle karşılandı?

---

## 7. COMMIT ÖNCESİ DÖKÜMANTASYON KURALI (ZORUNLU)
**Her `git commit`'ten önce `docs/CHANGELOG.md`'ye bir girdi eklenir.** Girdi formatı: tarih başlığı, ne değişti/neden değişti (kullanıcı-görünür özet, kod diff'i değil), hangi katmanları etkilediği (Flutter / DB / Storage), ve varsa test kapsamı. En yeni girdi dosyanın en üstüne eklenir.

- Bu adım commit'ten AYRI bir adım değildir — commit akışının bir parçasıdır. Commit hazırlanırken CHANGELOG girdisi de aynı commit'e dahil edilir.
- Amaç: `git log` mesajları teknik/kısa kalabilir; CHANGELOG ise "neden" ve "hangi hata neydi, nasıl bulundu" gibi bağlamı kalıcı olarak taşır — özellikle bu oturumdaki gibi test sırasında bulunan gerçek hatalar için.
- Bu kural bizzat bu oturumda, kullanıcının isteğiyle eklenmiştir (2026-07-02).

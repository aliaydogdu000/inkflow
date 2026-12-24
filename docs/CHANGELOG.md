# CHANGELOG

Bu dosya, `PROJECT_MASTER_GUIDELINES.md` §7 kuralı gereği **her commit'ten önce** güncellenir. En yeni girdi en üstte. Her girdi: ne değişti, neden, ve hangi katmanları etkiledi (Flutter / DB / Storage).

---

## 2026-12-24 — Proje kapatıldı, README yazıldı

InkFlow mağazalara çıkmadan durduruldu: siteler yayından kaldırıldı,
Supabase projeleri duraklatıldı. Flutter'ın şablon README'si projeyi, durumunu,
yapısını ve kurulumunu anlatan bir metinle değiştirildi. Yalnız doküman.

## 2026-10-09 — SMS / WhatsApp hatırlatma ertelendi

Yalnız doküman: ROADMAP'te "karar bekleyen" SMS maddesi, Ali'nin kararıyla
ertelendi olarak işaretlendi; WhatsApp için çıkan gereksinimler not edildi.
Hatırlatmalar e-postayla devam ediyor.

## 2026-10-09 — Oturumsuz çağrılabilen definer fonksiyonları kapatıldı

Dev güvenlik denetçisi: `anonymize_customer`, `current_studio_id`,
`current_user_role`, `invite_artist`, `remove_artist`,
`update_artist_role` anon'a doğrudan EXECUTE'lu; `handle_new_user` ve
`rls_auto_enable` (tetikleyici fonksiyonları) authenticated'a da açık.
Prod geçmişinde bunlar 2026-07 / 09 migration'larıyla kapatılmıştı; dev
baseline'dan kurulduğu için açık kalmıştı. Yeni migration aynı revoke'ları
idempotent olarak tekrarlıyor (prod'da değişiklik beklenmiyor).

Kontroller: anon'a bağlı hiçbir RLS politikası yok (yalnız `cron`
şemasında); dev'de revoke sonrası anon'un çalıştırabildiği definer
fonksiyon kalmadı; `auth.users` ekleme tetikleyicisi geri alınan bir
işlemde hâlâ sanatçı kaydı oluşturuyor. DB:
`20261009200000_revoke_anon_definer_execute.sql`.

## 2026-10-09 — Sarf reçetesi

Stok maddesinin açığı: sarf malzemesi elle −/+ ile düşülüyordu.

- **Ayarlar → Hizmetler → hizmet:** "Sarf malzemeleri" bölümü; adedi
  takip edilen sarf malzemeleri randevu başına adetle eklenir (kartuş ×2,
  eldiven ×1). Hizmet kartında "n sarf malzemesi".
- **Düşüm:** randevu Tamamlandı'ya geçince (`appointments_consume_supplies`
  tetikleyicisi) hizmetin reçetesi stoktan düşer, adet 0'ın altına inmez.
  Düşülen `appointment_supply_usage`'a yazılır; Tamamlandı geri alınınca
  reçetenin o anki hâli değil, düşülen miktar iade edilir. Adedi takip
  edilmeyen kalemlere dokunulmaz; tekrar tamamlama iki kez düşmez.
- Reçete `set_service_supplies` RPC'siyle tek işlemde yazılır (RLS
  geçerli; hizmet kataloğu gibi her personele açık).

DB: `20261009190000_service_supplies.sql`, yalnız dev'e uygulandı;
tetikleyici dev'de geri alınan bir işlemle sınandı (10 → 7, geri alma →
10, reçete değişse de; yeniden tamamlama → yeni reçete, çift düşüm yok).
Testler: reçete düzenleme + kaydetme, JSON (2); 194 test geçiyor.

## 2026-10-09 — Çoklu şube v2

v1'in açığı. Kararlar (Ali): şube Net'inde ortak giderler hariç; gün sonu
her şubenin kendi kapanışı; hakediş stüdyo geneli, şube kırılımı bilgi
olarak.

- **Giderler:** gider formunda şube ("Ortak (tüm şubeler)" ya da bir
  şube); listede şube adı. Kasa'da şube seçiliyken yalnız o şubenin
  giderleri ("Ortak giderler hariç").
- **Net:** şube seçiliyken artık gizli değil: şube cirosu − o şubenin
  giderleri; kartta "ortak giderler ve hakediş hariç".
- **Gün sonu:** günde şube başına bir kapanış (`unique nulls not
  distinct (studio_id, closing_date, location_id)`, şubesiz stüdyoda
  günde tek kapanış aynen). Sayım formunda şube seçici; beklenen tutar o
  şubenin ödemeleri; şubesiz tahsilat varsa uyarı. "Tüm şubeler"de kart
  "Bugün 1/2 şube kapandı" der ve açık kalan şubeyi açar. Geçmişte şube
  adı; eski (şubesiz) kapanışlar aynen açılır.
- **Hakediş:** ekran stüdyo geneli; şube seçiliyken her kartta "Bu
  şubede: tahsilat · pay" (`artist_earnings_by_location`, komisyon
  hesabı `artist_earnings` ile aynı; sabit maaş bölünmez).
- **Ana şube:** Personel → sanatçı → "Ana şube" (yalnız sahip,
  `set_artist_location`); kartta şube adı. Yeni randevuda sanatçı
  seçilince şube onun ana şubesi olur (elle şube seçildiyse ya da takvim
  bir şubeye süzülmüşse değişmez).
- **CSV:** bir satırda şube varsa ödemelere ve giderlere "Şube" sütunu
  (şubesiz gider "Ortak"); şubesiz stüdyonun dosyası aynı.

DB: `20261009180000_locations_v2.sql`, yalnız dev'e uygulandı. Testler:
gün sonu (2), hakediş (2), Net (1), CSV (1); 192 test geçiyor.

## 2026-10-09 — Değişiklik talebinde anlık bildirim

Değişiklik talebi akışının açığı: sahip talebi ancak Talepler'i açınca
görüyordu.

- **Yeni talep → stüdyo sahipleri**, **karar (onay/ret) → talebi açan**
  push alır. Talebi açan sahibin kendisiyse ona gitmez.
- `appointment_change_requests` üzerinde iki tetikleyici pg_net ile yeni
  `notify-change-request` Edge Function'ını çağırır (send-aftercare ile
  aynı desen: `x-cron-secret`, `verify_jwt = false`). pg_net cevabı
  beklemediği için bildirim hatası talebi ya da kararı geri almaz.
- Dil stüdyonun para biriminden (TRY → TR), diğer e-posta
  fonksiyonlarıyla aynı.
- FCM istemcisi `create-booking-request/fcm.ts`'ten
  `functions/_shared/fcm.ts`'e taşındı (iki fonksiyon kullanıyor).

Uygulama tarafı değişmedi (build gerekmez); bildirime dokununca Talepler'e
gitme yok. DB: `20261009170000_change_request_push.sql`, yalnız dev'e
uygulandı. Prod sırası: `db push` → `notify-change-request` deploy.

## 2026-10-09 — Çoklu şube (v1)

İkinci rakip listesinin son maddesi. Tasarım, rehberdeki Faz 3 maddesi
gibi: `studios` altında `locations`, RLS zinciri aynen
`current_studio_id()` üzerinden.

- **Tek şubeli stüdyo için hiçbir şey değişmez:** `location_id` null =
  belirtilmemiş; şube arayüzü yalnız **iki ya da daha fazla aktif şube**
  varken görünür (`LocationState.isMultiLocation`).
- **Ayarlar → Şubeler:** ekle, düzenle, pasife al (silinmez; geçmiş
  randevu ve ödemeler şubesini korur). Yalnız sahip yazar (RLS).
- **Takvim:** "Tüm şubeler / X / Y" filtre çipleri (sanatçı filtresinin
  üstünde), randevu formunda şube alanı (süzülmüş takvimden açılınca o
  şube, yoksa ilk şube), kartta şube adı. Pasife alınmış şubesi olan eski
  randevu formda "Belirtilmedi" görünür. Şube serbest alan (değişiklik
  talebine girmez).
- **Ödemeler:** şube randevudan tetikleyiciyle kopyalanır (istemci
  göndermediyse; mevcut sanatçı/oran anlık görüntüsüyle aynı
  tetikleyici). Ürün satışında şube seçilir.
- **Kasa:** üst çubukta şube seçici; Özet (ciro, doluluk, gelmeme, ürün
  cirosu, mürekkepler) ve Ödemeler (liste, toplam, yönteme göre) seçili
  şubeye süzülür. Giderler ve hakediş stüdyo geneli olduğu için şube
  seçiliyken Net kartı gizli.

**Açık (v2):** hakediş, giderler, gün sonu kapanışı ve CSV şube bazında
değil; personelin ana şubesi yok. DB: `20261009160000_locations.sql`,
yalnız dev'e uygulandı. Testler: `locations_test.dart` (4), form testine
şube grubu (2).

## 2026-10-09 — Piercing ve dövme silme

İkinci rakip listesinin dokuzuncu maddesi. Ayrı modüller yerine randevunun
**işlem tipi**: takvim, ödeme, hakediş, hatırlatma ve raporlar aynen
çalışıyor; tipe özgü olanlar değişiyor.

- **Randevu formu:** en üstte Dövme / Piercing / Dövme silme seçici.
  Piercing: bölge, takı. Dövme silme: seans, toplam seans, lazer ayarı.
  Yalnız seçili tipin dolu alanları saklanır (`procedure_details` JSON).
  Değişiklik talebi akışında işlem tipi serbest alan.
- **Kart ve detay:** "Piercing · Heliks", "Dövme silme · 3/8. seans";
  detayda bölge/takı ya da seans/lazer satırları.
- **Onam:** iki yeni şablon (Piercing Onamı, Lazer Silme Onamı); randevu
  tipine göre sunulan şablonlar (dövme: mevcut dört; piercing: kabul,
  veli, fotoğraf, piercing; silme: kabul, fotoğraf, lazer silme). "Formlar
  x/y" sayacı da buna göre.
- **Hizmet kataloğu:** hizmete tip atanır; randevuda o hizmet seçilince tip
  gelir (elle seçilmişse ezilmez).
- **Bakım e-postası** (`send-aftercare`): piercing ve lazer silme için ayrı
  TR/EN talimat; dövme metni değişmedi.

DB: `20261009150000_procedures.sql` (`appointments.procedure` +
`procedure_details`, `services.procedure`, `consent_forms` form tipi
kısıtına iki değer), yalnız dev'e uygulandı. **Sıra:** önce migration,
sonra `send-aftercare` deploy (fonksiyon yeni sütunu okuyor). Testler:
`procedure_test.dart` (3), form testine işlem grubu (3); onam şablon
testi her şablonda ağacı sıfırlıyor.

## 2026-10-09 — Saat bloklu gün görünümü

İkinci rakip listesinin sekizinci maddesi. Takvimde seçili günün başlığına
**liste ↔ saat çizelgesi** düğmesi. Çizelge 09:00–21:00 arası (dışında
randevu varsa genişler), saat başına 64 pt; randevular başlangıç ve
süreye göre blok (süresiz = 1 saat, çakışma kontrolüyle aynı kural).
Çakışanlar yan yana sütunlara bölünür; boşalan sütun tekrar kullanılır ve
çakışma grubu bitince sonraki blok yine tam genişlik alır (`layoutDay`,
saf fonksiyon). İptal / gelmedi soluk; bugünse kırmızı şimdiki saat
çizgisi; açılışta ilk randevuya kayar; bloğa dokununca randevu detayı.
Sanatçı filtresi çizelgede de geçerli. DB değişikliği yok. Testler:
`day_timeline_test.dart` (6), takvimde geçiş testi.

## 2026-10-09 — Ürün satışı (randevusuz satış ve cirosu)

İkinci rakip listesinin yedinci maddesi.

- **Envanter:** üçüncü kategori **Satış ürünü** (bakım kremi, film) ve
  isteğe bağlı satış fiyatı; filtre çipi. Ürün kartında "Ürün sat".
- **Satış formu** (Envanter kartından ya da Kasa → Ödemeler → "Ürün sat"):
  ürün (stoktaki adetle) ya da "Diğer" ile serbest ad, birim fiyat (ürünün
  fiyatı dolar), adet, ödeme yöntemi, canlı toplam.
- **Veri modeli:** satış ayrı tablo değil, bir **ödeme satırı**
  (`appointment_id` boş; `product_id`, `product_name`, `quantity`). Böylece
  ciro, yöntem dökümü, gün sonu, CSV ve denetim izi satışları değişiklik
  olmadan kapsıyor; randevusuz olduğu için hakedişe girmiyor.
- **Stok:** `payments` üzerinde tetikleyici satış adedini envanterden
  düşer, satış silinirse geri ekler; adedi takip edilmeyen ürüne dokunmaz.
- Ödemeler listesinde satış "Bakım kremi ×2" olarak; Özet'te ciro kartının
  altında "₺X ürün satışı dahil"; CSV ödemelerine "Ürün" sütunu.

DB: `20261009140000_product_sales.sql`, yalnız dev'e uygulandı. Testler:
`product_sale_test.dart` (4).

## 2026-10-09 — Değişmez denetim izi ve ödeme silme

İkinci rakip listesinin altıncı maddesi. `payments_update` ve
`payments_delete` politikaları stüdyonun her personeline açık; bir
ödemenin kim tarafından silindiğini ya da değiştirildiğini bilmenin yolu
yoktu.

- **`audit_log`:** `payments`, `expenses`, `artist_payouts` ve
  `day_closings` üzerinde AFTER INSERT/UPDATE/DELETE tetikleyicisi her
  satırı (önceki/sonraki JSON, `auth.uid()`, zaman) yazar. Değer
  değişmeyen update iz bırakmaz. Tablo **değişmez**: authenticated'a yalnız
  SELECT, o da RLS ile yalnız sahibe; yazma yalnız SECURITY DEFINER
  tetikleyici fonksiyonundan (fonksiyon doğrudan çağrılamaz).
- **Kasa → Kayıt geçmişi** (saat ikonu): son 200 kayıt; "Ödeme silindi ·
  ₺1.500,00 · Nakit", kim ve ne zaman. Değişikliklerde önce → sonra.
  Personelden ayrılmış kullanıcı "Eski personel", sunucu işleri "Sistem".
- **Ödeme silme:** Ödemeler listesindeki kartta onaylı silme (yanlış
  girilen ödeme için); silme kayıt geçmişinde görünür.

DB: `20261009130000_audit_log.sql`, yalnız dev'e uygulandı. Testler:
`audit_log_test.dart` (5).

## 2026-10-09 — Değişiklik talebi akışı (personel ister, sahip onaylar)

İkinci rakip listesinin beşinci maddesi. Karar (Ali): stüdyo ayarı,
varsayılan açık.

- **Ayar:** Personel ekranının başında, yalnız sahibe görünen "Saat ve
  ücret değişiklikleri onaya bağlı". Sütun yetkisi yok;
  `set_change_approval` RPC'siyle yalnız sahip değiştirir
  (`studio_update_own` her personele açık olduğu için).
- **Kural:** açıkken sahip olmayan kullanıcı randevunun tarih/saatini,
  süresini ve ücretini doğrudan değiştiremez — `appointments` üzerinde
  BEFORE UPDATE tetikleyicisi `change_requires_approval` hatası verir
  (service_role muaf). Diğer alanlar serbest.
- **Uygulamada:** düzenleme formu ve "Süreyi değiştir" korunan alanlar için
  `appointment_change_requests` satırı açar (yalnız değişen alanlar +
  önceki değerler); serbest alanlar hemen kaydedilir. Stüdyo bilgisi
  henüz yüklenmemişse ayar açık sayılır, rol bilinmiyorsa doğrudan
  denenir (sunucu karar verir). Kartta "Onay bekliyor".
- **Talepler ekranı:** üstte "Değişiklik talepleri" — sahip eski → yeni
  değerleri görür, Onayla / Reddet; onay `decide_change_request` RPC'siyle
  değişikliği aynı işlemde uygular, takvim yeniden yüklenir. Talep eden
  yalnız kendi talebini görür ve geri çekebilir (RLS).

DB: `20261009120000_appointment_change_requests.sql`, yalnız dev'e
uygulandı. **Prod'a uygulanmadan bu kodla build çıkmamalı.** Açık:
sahibe anlık push yok (talepler ekranı açılınca/oturumda yükleniyor).
Testler: form testine onay grubu (5), `change_requests_section_test.dart` (6).

## 2026-10-09 — Hakediş tipleri: komisyon, sabit, sabit + prim

İkinci rakip listesinin dördüncü maddesi. Kararlar (Ali): "primli" =
aylık sabit + o ayın tahsilatından yüzde; sabit her ayın başında o ayın
tamamı için yazılır (kıst yok).

- **Tip ayrı tutulmuyor**, iki sayıdan çıkıyor: komisyon = yalnız yüzde,
  sabit = yalnız aylık tutar (yüzde 0), sabit + prim = ikisi.
- **Personel → Hakediş ayarı** (eski "Komisyon"): tip seçici, aylık sabit,
  komisyon/prim oranı. Yalnız değişen yazılıyor; sabit "bu aydan
  itibaren" geçerli.
- **Sabit geçmişi** `artist_salaries`'te ay ay (geçerli olduğu ilk ay +
  tutar); maaş değişince geçmiş aylar kaymıyor. Okuma yalnız sahip,
  yazma yalnız `set_artist_salary` RPC'siyle (komisyondaki gibi, sanatçı
  kendi maaşını yazamaz).
- **`artist_earnings`** yeniden oluşturuldu: `salary` sütunu; `earned` ve
  bakiye artık sabiti de içeriyor. Ay sınırı: istemci yerel gece yarısını
  UTC olarak gönderiyor, fonksiyon +14 saatle yerel aya düşürüyor
  (İstanbul, New York ve 6 aylık pencere dev'de saf sorguyla doğrulandı).
- Hakediş kartında etiket ("Sabit ₺20.000 + %20") ve "Hakedişe ₺X sabit
  dahil"; CSV'ye "Sabit" sütunu.

DB: `20261009110000_artist_salaries.sql`, yalnız dev'e uygulandı. **Prod'a
uygulanmadan bu kodla build çıkmamalı:** personel listesi
`artist_salaries`'i birlikte çekiyor. Testler: `artist_pay_test.dart` (6).

## 2026-10-09 — CSV dışa aktarma (muhasebeci dökümü)

İkinci rakip listesinin üçüncü maddesi. Kasa ekranının üst çubuğunda
**Dışa aktar**: ay seçilir (varsayılan bu ay, geriye gidilebilir), sonra
Ödemeler, Giderler ya da Hakediş sistem paylaşım sayfasıyla CSV dosyası
olarak gönderilir (Mail, WhatsApp, Dosyalar). Dosya adı
`inkflow-payments-2026-10.csv` biçiminde.

Excel CSV'yi makinenin bölge ayarıyla okur: Türkçe arayüzde `;` ayraç ve
virgüllü ondalık (Türkçe Excel'de tutarlar toplanabilir sayı olarak
açılır), İngilizcede `,` ve nokta. Başta UTF-8 BOM var; olmadan Windows
Excel Türkçe harfleri bozuyor. Ayraç, tırnak ya da satır sonu içeren
alanlar tırnaklanır.

Ödemelerde müşteri adı, giderlerde kategori ve açıklama, hakedişte
sanatçı başına oran, tahsilat, hakediş, ödenen ve bekleyen bakiye.
`FinanceCsv` saf fonksiyon (test edilebilir), `export_sheet.dart` veri
çekip paylaşıyor. DB değişikliği yok. Testler: `finance_csv_test.dart` (4).

## 2026-10-09 — Envanter: stok adedi, uyarı adedi, sarf malzeme

İkinci rakip listesinin ikinci maddesi. Envanter yalnız mürekkep, lot ve
SKT tutuyordu; şimdi:

- **Kategori:** mürekkep veya sarf malzeme (kartuş, eldiven, folyo).
  Sarf malzemede lot, SKT ve renk isteğe bağlı; mürekkepte lot ve SKT
  hâlâ zorunlu (REACH). Randevuya mürekkep seçme listesi yalnız
  mürekkepleri gösterir.
- **Adet ve uyarı adedi:** ikisi de isteğe bağlı; adet boşsa takip
  edilmez. Adet uyarı adedine inince "Azaldı", sıfırda "Tükendi".
- **Kartta −/+:** sayım sırasında liste yenilenmeden, yerinde güncellenir
  (`AdjustInventoryQuantity`, yalnız `quantity` sütununu yazar); hata
  olursa geri alınır. Sıfırın altına inmez.
- **Filtre çipleri:** Tümü / Mürekkep / Sarf malzeme / Azalan (n).
- "Boya Ekle" → "Ürün Ekle".

DB: `20261009100000_inventory_stock.sql` (`category`, `quantity`,
`min_quantity`), yalnız dev'e uygulandı. **Prod'a uygulanmadan bu kodla
build çıkmamalı:** envantere ürün eklemek yeni sütunları gönderiyor.
Testler: `inventory_stock_test.dart` (6).

## 2026-10-09 — Randevu düzenleme ve erteleme

İkinci rakip listesinin ilk maddesi. Randevu kartı menüsünün başına
"Randevuyu düzenle": ekleme formu aynı randevuyla dolu açılır (müşteri,
sanatçı, tarih, saat, süre, hizmet, tutar, not). Forma **tarih** seçici
eklendi — erteleme bunun için; eklemede takvimde seçili gün gelir.
Düzenlemede fotoğraf alanı yok (menüdeki "Fotoğrafı değiştir" var);
kayıtlı süre ve tutar hizmet değişiminde ezilmez. Çakışma uyarısı aynı
kuralla çalışır, randevu kendisiyle çakışmaz.

`AppointmentRepository.updateAppointment` boş alanları da gönderir:
tutarı silmek veritabanında da siler (toJson null'ları atlıyordu).
Kayıttan sonra ay yeniden yüklenir; erteleme randevuyu başka aya
taşıyabilir. Saat değişince hatırlatma damgaları dünkü tetikleyiciyle
sıfırlanır. DB değişikliği yok. Testler: form testine düzenleme grubu (2).

## 2026-10-09 — get_vault_secret yalnız service_role'e

Supabase güvenlik denetimi dev'de `get_vault_secret`'ın (Vault'tan gizli
anahtar döndüren SECURITY DEFINER fonksiyon) `anon` ve `authenticated`
tarafından çağrılabildiğini gösterdi: publishable anahtarı olan herkes
`/rest/v1/rpc/get_vault_secret` ile Vault'u okuyabilirdi. Neden: dev
`supabase/baseline/schema.sql`'den kuruldu ve baseline yalnız PUBLIC'ten
revoke ediyordu; prod'u kuran `20260703114220` ise anon/authenticated'dan
da revoke etmişti. Dev Vault'u boş olduğu için sızan bir şey yok.

`20261009090000_lock_get_vault_secret.sql` yetkiyi yeniden yalnız
`service_role`'e bırakıyor (idempotent). Dev'e uygulandı ve doğrulandı;
prod'a `supabase db push` ile gidecek.

## 2026-10-09 — Migration geçmişi prod ile eşlendi

`supabase db push`'u tıkayan uyuşmazlık çözüldü: 24 Eylül'de MCP ile
uygulanan `guard_last_owner` prod geçmişinde `20260924020233` olarak
duruyordu, yereldeki dosya `20260924120000` adını taşıyordu. Dosya prod
numarasına göre yeniden adlandırıldı (içerik aynı). Dev'in geçmişi de
eşlendi: aynı migration ve dün MCP ile uygulanan dört migration dev'de
uygulama saatiyle yazılmıştı. Yalnız `schema_migrations` kayıtları
değişti, şema değil. Tuzak ve kural: `docs/RELEASE.md`.

## 2026-10-08 — Prod'a çıkış: ödeme, hakediş, hatırlatma, süre, gün sonu

Bugünkü dört migration prod'a (`qzchujgzsurrlgjwungd`) SQL Editor'den tek
transaction olarak uygulandı ve `supabase_migrations.schema_migrations`'a
kaydedildi (CLI geçmişi tutarlı kalsın diye). `send-appointment-reminders`
yeni sürümüyle deploy edildi — not: migration'lardan birkaç dakika önce
deploy edildi; arada 1 saat sorgusu sütun bulamayıp hata vermiş olabilir,
24 saat hatırlatmaları etkilenmedi. iOS: TestFlight 1.0.0 (12),
IN_BETA_TESTING.

`supabase db push` kullanılamadı: prod geçmişinde yerelde dosyası olmayan
`20260924020233` sürümü var. CLI'nin önerdiği `migration repair --status
reverted` ve `db pull` bu projede yasak (RELEASE.md); çözüm ayrıca
yapılacak.

Düzeltme: öğleden sonraki ikinci `fastlane beta` "aynı numara reddedilir"
denmişti; yükleme build 11 olarak kabul edildi (kodu build 10 ile aynı).

## 2026-10-08 — Gün sonu kapanışı

Rakip iş sırasının son maddesi. Kasa → Ödemeler'de havale/bölünmüş ödeme
kartının altında **Gün sonu** kartı: bugünün kapatılıp kapatılmadığı ve
"Günü kapat". Form seçilen günün (varsayılan bugün, geçmiş gün de
seçilebilir) kayıtlı toplamlarını yönteme göre gösterir; sahip sayılan
nakdi, POS gün sonu tutarını ve banka havalelerini girer — boş bırakılan
yöntem sayılmamış sayılır. Fark her satırda canlı ("Tutuyor" / eksik
kırmızı / fazla turuncu), altta toplam fark. Kapatılmış gün yeniden
açılınca kapanış özetini ve "Kapanışı sil"i gösterir. Karta dokununca
son 60 kapanışın geçmişi.

Sistem toplamları kapanış anında `expected_*` olarak saklanıyor; sonradan
o güne ödeme eklense de kapanış değişmiyor. Yöntemi olmayan ödemeler
toplamlara girmiyor (sayılacak karşılığı yok).

DB: `20261008150000_day_closings.sql` — `day_closings`, gün başına tek
kayıt, RLS yalnız sahip. **Yalnız dev'e uygulandı.**
Flutter: `DayClosingModel`, `DayClosingRepository`, `DayClosingBloc`,
`day_closing_widgets.dart`. Testler: `day_closing_test.dart` (7).

## 2026-10-08 — Özet'te Net kartı; kayıtlı randevunun süresini değiştirme

İki açık uç kapandı.

**Net kartı (Kasa → Özet).** Ciro kartının altında seçili dönem için
ciro − giderler − sanatçılara yapılan hakediş ödemeleri, altında gider ve
hakediş tutarları. Nakit esası: hakedilen değil, ödenen sayılıyor —
ciro da tahsil edilen paradan hesaplandığı için iki taraf aynı ölçüde.
`ReportsBloc` artık `ExpenseRepository` ve `PayoutRepository` alıyor;
`PayoutRepository.fetchPayoutsBetween`. Önceki notta "hakediş net kâra
girmiyor" denmişti; aslında Özet'te net kâr hiç yoktu.

**Süreyi değiştir.** Randevu menüsünde yeni seçenek; tek dokunuşla süre
seçilir, yeni süre aynı sanatçının sonraki randevusuna taşıyorsa formdaki
çakışma uyarısı çıkar. Çakışma yardımcıları `calendar_screen.dart`'ta
form ile menünün ortak kullandığı üst düzey fonksiyonlara taşındı.

DB değişikliği yok (önceki iki migration'a dayanıyor; prod notu geçerli).
Testler: `reports_net_test.dart` (2), form testine süre değiştirme (2).

## 2026-10-08 — Randevu süresi ve çakışma uyarısı

Rakip iş sırasının dördüncü maddesi. Randevu formuna **Süre** seçici
(30 dk – 8 sa, "Belirtilmedi" varsayılan): seçilen hizmetin süresi
otomatik dolar, kullanıcı elle seçtiyse hizmet değişimi onu ezmez —
fiyat alanıyla aynı kural. Takvim kartı başlangıcın altında bitiş saatini,
detay "14:30–17:00 · 2 sa 30 dk" gösteriyor.

Kaydetmeden önce aynı sanatçının o günkü randevularıyla çakışma kontrolü;
varsa liste ve "Yine de kaydet" — engel değil, uyarı (üst üste kısa iş
yazmak olağan). Süresi girilmemiş randevular 1 saat sayılır; iptal ve
gelmedi saati boşaltır; sanatçısız randevu kimseyle çakışmaz. Kural
modelde (`AppointmentModel.overlaps`), birim testli.

DB: `20261008140000_appointment_duration.sql` (`duration_minutes`, 1–1440).
Dev'e uygulandı (3. maddenin migration'ı da). **Prod'a uygulanmadan bu
kodla build çıkmamalı:** süre seçilen randevu kaydı bilinmeyen sütun
hatasıyla düşer.

Testler: `appointment_overlap_test.dart` (8), form testine süre grubu (3).

## 2026-10-08 — 1 saat önce hatırlatma; hatırlatma saatindeki UTC hatası

Rakip iş sırasının üçüncü maddesi. `send-appointment-reminders` artık
24 saat hatırlatmasının yanında randevudan yaklaşık 1 saat önce ikinci bir
e-posta gönderiyor (pencere 30–90 dk; cron saatlik olduğu için her randevu
tam bir çalışmaya düşüyor). Ayrı damga: `appointments.reminder_1h_sent_at`.

Yan bulgu ve düzeltme: Edge runtime UTC'de çalışıyor ve saat
`toLocaleTimeString`'e saat dilimi verilmeden yazılıyordu — İstanbul'da
14:00'teki randevu e-postada "11:00" görünüyordu. Saat dilimi para
biriminden çıkarılıyor (dil zaten öyle seçiliyordu): TRY → Europe/Istanbul.

Randevu başka saate alınınca iki damga da tetikleyiciyle sıfırlanıyor;
önceden 24 saat hatırlatması gittikten sonra ertelenen randevu yeniden
hatırlatılmıyordu.

DB: `20261008130000_appointment_one_hour_reminder.sql`. **Hiçbir ortama
uygulanmadı, fonksiyon deploy edilmedi.** Sıra önemli: önce migration,
sonra deploy — tersinde 1 saat sorgusu sütun bulamayıp her saat 500 döner.
Yerelde `deno` olmadığı için fonksiyon tip kontrolünden geçmedi.

## 2026-10-08 — Hakediş (sanatçı kazancı ve ödemeleri)

Rakip iş sırasının ikinci maddesi. Kasa'ya dördüncü sekme **Hakediş**:
ay seçici, "Bekleyen hakediş" toplamı, sanatçı başına bu ayın tahsilatı,
sanatçıya düşen kısmı ve ödenen; altında tüm zamanların bekleyen bakiyesi
ve "Ödeme yap" (tutar bakiyeyle dolu gelir, virgül okunur). Karta
dokununca o sanatçının ödeme geçmişi açılır, yanlış kayıt silinebilir.

Kararlar (Ali): komisyon oranı **sanatçının payı**; matrah **tahsil edilen
ödeme** (kapora alındığında hakedişe girer).

DB (`20261008120000_artist_payouts.sql`, **yalnız dev'e uygulandı**):
`payments`'a `artist_id` + `commission_rate` anlık görüntüsü ve bunları
randevudan dolduran tetikleyici (istemcinin gönderdiği değer yok
sayılır; mevcut satırlar bugünkü oranla dolduruldu); `artist_payouts`
tablosu, RLS yalnız sahip; `artist_earnings(period_start, period_end)`
fonksiyonu, sahip değilse boş döner. **Prod'a uygulanmadan bu kodu içeren
bir build TestFlight'a çıkmamalı** — Hakediş sekmesi hata gösterir.

Flutter: `PayoutRepository`, `PayoutBloc`, `PayoutsView`; Kasa sekmeleri
dörde çıktığı için ikonlar kaldırıldı (390pt'de kelimeler bölünüyordu).
Testler: `payouts_view_test.dart` (7 test), Kasa kabuğu testi dört sekme.

## 2026-10-08 — Havale/EFT ve bölünmüş ödeme

Rakip incelemesinden çıkan iş sırasının ilk maddesi (`docs/ROADMAP.md`).
Ödeme Al diyaloğuna üçüncü yöntem **Havale / EFT** eklendi ve tek tahsilat
birden fazla yönteme bölünebiliyor ("Başka yöntem ekle"; yöntem başına bir
satır, en fazla üç). Parçalar aynı tür ve zaman damgasıyla ayrı `payments`
satırları olarak **tek insert**te yazılıyor, yarım ödeme kalamıyor.
Kasa → Ödemeler'de ayın nakit / kart / havale toplamını gösteren
"Yönteme göre" kartı ve geçmişte yönteme göre ikon.

Katmanlar: Flutter (`PaymentMethod` enum'u, `PaymentRepository.addPayments`,
`AddPayment` artık liste taşıyor). DB değişikliği yok: `payment_method`
kısıtsız varchar; eski `credit_card` değeri korunuyor. Testler: bölünmüş
ödeme için dört yeni test.

## 2026-10-08 — Açılış sayfası yayında: inkflowpro.studio

Kök alan adı Squarespace'ten GitHub Pages'e (`inkflow-site` reposu)
taşındı; https://inkflowpro.studio canlı, HTTPS zorunlu, `www` köke
yönleniyor. Squarespace Defaults preset'i silindi, `booking` ve e-posta
kayıtlarına dokunulmadı. Ayrıntı ve sertifika takılma notu:
`public/README.md`. Yalnız doküman değişikliği (Flutter/DB etkisi yok).
Hukuki sayfalar hâlâ yayında değil; alt bilgideki iki bağlantı 404.

## 2026-10-08 — Açılış sayfası yeniden kuruldu; rakip notları güncellendi

`public/index.html` tattooappy.com'un sayfa akışı örnek alınarak (kahraman
→ eskiden elle tutulanlar → özellik bölümleri → onam → kasa → envanter/ekip
→ uyum → fiyat + erken erişim → SSS) ama bizim monokrom dilimizle ve
yalnız gerçekten var olan özelliklerle yazıldı. Ekran görüntüleri yerel
önizleme düzeneğinden çıkan gerçek uygulama ekranları (`public/img/screens/
*.webp`, 10 dosya, toplam ~290 KB). Kopya iki dilli: Türkçe metin
elemanın içinde, İngilizcesi `data-en`'de; dil düğmesi ikisini takas
ediyor. Bekleme listesi formu ve `join-waitlist` çağrısı aynen korundu.
Fiyat bölümü dürüst: 14 gün deneme, fiyat genel yayında. Uydurma sayı,
puan, yorum yok. İletişim e-postası konmadı — `hello@` kutusu yok, yalnız
`no-reply@` var. Masaüstü, 800 ve 390 genişlikte yatay taşma yok.

Sayfa hâlâ **yayınlanmadı**: kök alan adının nereye bakacağı kararı
bekliyor (`public/README.md`).

Rakip notları (`docs/ROADMAP.md`): 23 Eylül'de "ürün yok" dediğimiz
tattooappy artık App Store + Google Play'de, fiyatlı ve SMS'li;
Mia Porfiria Studio incelemesi eklendi.

## 2026-10-08 — Monokrom yeniden tasarım (branch `redesign/monochrome`)

Uygulamanın görünümü baştan değişti. Referans Ali'nin seçtiği ASCII Studio
(dribbble) dili: mor/turkuaz pastel palet, cam efekti ve gradyan düğmeler
gitti; yerine kırık beyaz / siyaha yakın zemin, ince çizgili beyaz / antrasit
kartlar, tek vurgu rengi olarak mürekkep (siyah ↔ kırık beyaz) ve yalnız durum
etiketlerinde görünen dört ton (başarı / uyarı / tehlike / bilgi) geldi. Yazı
tipi Roboto → Geist (başlıklar sıkı aralıklı), bölüm başlıkları Geist Mono
`// BAŞLIK`. Uygulama ikonu da aynı makine formuyla düz siyah zemine taşındı.

Nasıl yapıldı (Flutter):

- Önce envanter çıkarıldı: 276 gömülü `TextStyle`, 137 `fontSize`, 9 farklı
  köşe değeri, `textTheme` hiç kullanılmamış, bileşen teması yok.
- `app_theme.dart` baştan yazıldı: `AppColors` tema uzantısı (card / tile /
  line / muted / faint + durum tonları), `AppRadius`, Geist yazı ölçeği ve
  buton / input / kart / diyalog / sheet / chip / switch / snackbar / nav
  temaları. Açık ve koyu tema aynı token'lardan türüyor.
- Ekranlardaki görünüm override'ları temaya devredildi; eşlenebilen stiller
  `textTheme` rollerine çevrildi. Yeni ortak parçalar: `StatusPill`,
  `GroupedTile` (müşteri / personel listeleri tek kart), `PickerField`
  (tarih / saat / fotoğraf), `SectionLabel`, auth için ortak logo / kart /
  düğme (üç ekranda üç kopya vardı). Alt menü yüzen çubuk oldu; seçili sekme
  dolu mürekkep karo.
- Yolda bulunan hatalar: `colors.tertiary` temada tanımlı değildi, bu yüzden
  "Tamamlandı" ile "Onaylandı" aynı renkteydi; mürekkep seçiminde onay kutusu
  koyu temada beyaz üstüne beyaz tik çiziyordu; ana ekrandaki "Hoş geldiniz!
  🎨" emoji'si kaldırıldı.
- `flutter_launcher_icons` ikonları yenilerken `project.pbxproj`'da ilgisiz
  bir ayarı (`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`)
  bozdu; o dosya geri alındı. Android adaptive arka planı `#0E0E0E`.
- Takvim, 700pt'den kısa ekranlarda (iPhone SE) iki haftalık açılıyor ve
  dikey kaydırmayla ay / iki hafta / hafta arasında geçiyor; satır yüksekliği
  44. Aylık görünüm SE'de tek randevu kartına yer bırakıyor ve "Randevu Ekle"
  düğmesi o kartın ⋮ menüsünü örtüyordu (sabahki turun notu).
- `public/` sayfaları (randevu formu, açılış, gizlilik, koşullar) aynı dile
  geçti: açık zemin, `prefers-color-scheme: dark` ile koyu, Geist (Google
  Fonts), emoji ikonlar yerine çizgi SVG, mor vurgu yerine mürekkep.
  Randevu formunun dil düğmeleri artık inline stil yerine `.active` sınıfı
  kullanıyor; "InkFlow ile hazırlandı" satırı kartın yanına değil altına
  düşüyor. Edge Function sözleşmesi ve form alanları değişmedi.
- Bilinen sınır: Geist'te ₺ yok; cihazda platform fontundan geliyor
  (simülatörde doğrulandı, SF Pro'dan çiziliyor).

Test: 90 widget testi geçiyor. Ekranlar sahte veriyle açık + koyu temada
PNG'ye çizilip gözle kontrol edildi (yerel önizleme düzeneği, repoda değil).
iPhone SE simülatöründe dev hesabıyla tüm sekmeler, randevu detayı ve tema
geçişi gezildi. Web sayfaları yerel sunucuda masaüstü ve telefon
genişliğinde kontrol edildi; koyu mod tarayıcı emülasyonunda doğrulanamadı
(statik sayfa önizlemesi hep açık çiziyor).

## 2026-10-08 — Simülatörde uçtan uca test turu ve çıkan hatalar

`docs/TEST_PLAN.md`'deki A ve B listesi iPhone SE simülatöründe (375 pt,
Türkçe, dev) baştan sona koşuldu. Geçenler: A1, A2, A4–A10, B1, B3, B6–B8.
Burada sınanamayanlar (yazılım klavyesi yok, dev'de Edge Function yok, e-posta
yok): A3, A11, B4, B5, B9 — gerçek telefonda prod'a karşı yapılmalı.

Turda çıkan ve düzeltilenler (Flutter):

- **Kayıt, oturum olmadan "giriş yapıldı" sayıyordu.** E-posta doğrulaması
  açıkken `signUp` kullanıcıyı döndürüyor ama oturum döndürmüyor; uygulama
  ana ekrana geçip her RLS çağrısında düşüyor, "Aboneliğiniz doğrulanamadı"da
  takılıyordu. Artık oturum yoksa "e-postanızı doğrulayın" hatası gösteriliyor.
  Prod'da autoconfirm açık olduğu için orada görünmüyordu.
- **Ödeme durumu tutara bakmıyordu.** 5.000'lik işte 1.500,50 "tam ödeme"
  alınınca takvim "Ödendi" diyor, müşteri kartı 3.499,50 borç gösteriyordu.
  Anlaşılan tutar varsa artık tutarlar karar veriyor; yeni durum
  "Kısmi ödendi".
- **Randevu detayında tutar ve ödeme yolu yoktu.** Detay sayfası artık hizmeti,
  anlaşılan/ödenen/kalan tutarı ve bir "Ödeme Al" düğmesi gösteriyor. SE'de
  tek randevunun ⋮ menüsü (Ödeme Al'ın tek yolu) "Randevu Ekle" düğmesinin
  altında kalıyordu.
- **Hizmet değişince eski fiyat kalıyordu.** Fiyat yalnız alan boşken
  dolduruluyordu; ikinci hizmet seçiminde ilkinin fiyatı duruyordu. Alanı
  hizmet doldurduysa artık güncelleniyor, elle girilen tutar korunuyor.
  Kuruşlu fiyat da artık yuvarlanmıyor.
- **Takvim İngilizceydi** ("October 2026", "Mon") — `TableCalendar`'a locale
  verilmemişti.
- **Envanterde SKT tarihi ve LOT numarası "…" ile kesiliyordu.** Artık alt
  satıra kayıyor.
- **Açık tema:** durum çubuğu simgeleri beyaz kalıyordu (görünmüyordu);
  pastel mor/turkuaz açık zeminde ~2:1 kontrasttaydı. Açık temaya koyu
  varyantlar (#7C3AED, #018786, #B00020) ve tema başına durum çubuğu stili.
- **Görsel tutarlılık:** FAB yazıları `onPrimary` (Gider Ekle tek farklı
  düğmeydi; koyu temada beyaz yazı mor üstünde 2,6:1'di), Kasa'nın üç
  sekmesinde aynı özet kartı, Doluluk/Gelmeme kartları eşit boy.
- **Metin:** "Gelen Kutusu" → "Talepler" ve "Genel Bakış" → "Özet" (SE'de iki
  satıra taşıyordu), "(opsiyonel)" → "(isteğe bağlı)", "Henüz ödeme yok."

Dev ortamı hakkında yanlış bir varsayım da düzeldi: kayıt tetikleyicisi
(`on_auth_user_created`) dev'de hiç yoktu — baseline yalnız `public` şemasını
kapsıyor. Elle eklendi; `supabase/baseline/README.md` ve `docs/RELEASE.md`'ye
yazıldı. "Dev ve prod eşit" iddiası yalnız migration'lar için doğruydu.

Katmanlar: Flutter (auth, takvim, envanter, kasa, tema, l10n), doküman. DB
şemasında değişiklik yok.


## 2026-09-24 — Build 2'den 8'e kadar hiçbiri TestFlight'a düşmemiş

Ali build 8'i TestFlight'ta göremediğini söyledi. `fastlane beta` yedi kez
"Successfully uploaded the new binary" demişti ve App Store Connect'te
yediside `processingState: VALID` görünüyordu — yani yükleme gerçekten
başarılıydı. Ama `buildBetaDetail` başka bir şey söylüyordu:

    build 2..8  internalBuildState: MISSING_EXPORT_COMPLIANCE
    build 1     internalBuildState: IN_BETA_TESTING

Apple'ın ihracat/şifreleme beyanı cevaplanmadan build testçilere hiç
açılmıyor. Build 1 (9 Eylül) geçmiş çünkü o soru o gün elle cevaplanmış;
sonraki hiçbir yüklemede cevap yoktu ve **fastlane bunu hata olarak
bildirmiyor** — lane başarıyla bitiyor, build görünmüyor.

Kalıcı çözüm `ios/Runner/Info.plist`'e `ITSAppUsesNonExemptEncryption`
= `false`. inkflow yalnızca standart HTTPS/TLS kullanıyor (Supabase,
Firebase, Resend), uygulamada özel kriptografi yok, yani beyan doğru.
Bu anahtarla birlikte bundan sonraki hiçbir build soruya takılmayacak.

Mevcut 2-8 build'leri için beyan App Store Connect API'siyle geriye
dönük gönderildi (Ali onayladı); sekizi de `IN_BETA_TESTING`'e geçti.

### Buradan çıkan ders
"Yükleme başarılı" ile "testçi görebiliyor" aynı şey değil ve aradaki
fark hiçbir yerde hata olarak görünmüyor. `fastlane beta` sonrası
doğrulama artık build numarasına değil `buildBetaDetail` durumuna
bakmalı — `docs/RELEASE.md`'ye yazıldı.




## 2026-09-24 — Stüdyoyu kalıcı olarak sahipsiz bırakabilen rol değişimi

Supabase güvenlik danışmanı yedi `SECURITY DEFINER` fonksiyonunu
`authenticated` rolüne açık olduğu için işaretledi. Yedisi de tek tek
okundu; beşi gerçekten yetki kontrolü yapıyor (sahiplik + aynı stüdyo +
`search_path` sabit), ikisi zaten salt okunur yardımcı. Yani uyarı bu
tasarım için yanlış pozitif.

Ama okurken başka bir şey çıktı.

### `update_artist_role` son sahibi indirmeye izin veriyordu
Fonksiyon **çağıranın** sahip olduğunu kontrol ediyor — ki o anda hâlâ
sahip. Kendi satırında "Rol Değiştir → artist" seçildiğinde güncelleme
geçiyor, sonra `current_user_role()` 'artist' dönüyor ve sahip-gerektiren
her RPC (davet, çıkarma, komisyon ve `update_artist_role`'ün kendisi)
reddediyor. Geri dönüş yok: rolü geri vermek için bir sahip gerekiyor ve
kalmadı. **Stüdyo kalıcı olarak sahipsiz**, kurtarmak için doğrudan
veritabanı erişimi gerekir.

Doğru değişmez "kendi rolünü değiştiremezsin" değil (iki sahip birbirini
indirirse geri alınabilir), "bir stüdyonun her zaman en az bir sahibi
olur". Fonksiyon hedef sahipse ve başka sahip kalmıyorsa reddediyor.

Dev'de uçtan uca sınandı — PostgREST'in yaptığı gibi `role` +
`request.jwt.claims` kurup çağırarak: tek sahibin kendini indirmesi
reddedildi, ikinci sahip varken aynı çağrı geçti, test verisi silindi.
Prod'a da uygulandı.

**Prod'daki iki stüdyonun da tek sahibi vardı**, yani ikisi de tek
dokunuşla kilitlenebilir durumdaydı. Kimse kilitlenmemişti.

Arayüz tarafında da "Rol Değiştir" tek sahip için gizlendi — "Kaldır"da
zaten `!isSelf` koşulu vardı, rol değişiminde yoktu.

### pg_net ve Leaked Password Protection
Danışmanın kalan iki uyarısına dokunulmadı: `pg_net` Supabase'in kendi
varsayılan kurulum yerinde (taşımak pg_cron işlerini kırabilir) ve
"Leaked Password Protection" bir Auth hesap ayarı — Ali'nin açması gerek.

84 test.




## 2026-09-24 — Kaydırmasız diyaloglar için sistematik tarama

Aynı hata dördüncü kez çıkınca tek tek aramayı bırakıp uygulamadaki tüm
`AlertDialog`'lar tarandı. Sekiz tane var; beşinin içeriği tek bir `Text`
ya da tek bir alan (sorun yok), biri zaten `SingleChildScrollView`
kullanıyor, ikisi kullanmıyordu.

`AlertDialog` içeriğini kendiliğinden kaydırmaz. İkisinde de ilk alan
`autofocus: true`, yani klavye diyalog açılır açılmaz yukarıda — bu
sorunun tesadüfen tetiklenmesi diye bir şey yok, her seferinde oluyor.

- **Hizmet düzenleyici** (3 alan): 375x667'de **73px** dikey taşma, süre
  alanı tamamen görünmez.
- **Sanatçı davet** (2 alan): aynı boyutta 5px, yani sınırda — ama
  aritmetik doğrusal, 568pt'lik bir telefonda ~100px.

Bu taşmalar **dikey**, yani `flutter_test`'in font metrikleriyle hiç
ilgisi yok: alan yükseklikleri sabit. Diğer testlerdeki genişlik
ölçümlerinin aksine bu rakamlar olduğu gibi gerçek.

Finans kabuğu da kapsama alındı (üç sekmeli `SegmentedButton` +
`IndexedStack`); temiz çıktı. 82 test.




## 2026-09-24 — Sıfır lira kaydeden tahsilat ve giriş ekranlarındaki taşma

Beşinci tur: kimlik doğrulama ekranları ve tahsilat diyaloğu. Bu turun iki
bulgusundan biri paranın kendisiyle ilgili.

### "1500,50" yazınca 0,00 TL kaydediliyordu
`take_payment_dialog.dart` tutarı `double.tryParse(text) ?? 0.0` ile
okuyordu — virgülü noktaya çevirmeden. Türkçe klavyenin ondalık ayracı
virgül, yani "1500,50" `null` dönüyor, `?? 0.0` devreye giriyor ve
**sıfır liralık bir ödeme sessizce kaydediliyordu.** Diyalog kapanıyor,
hata gösterilmiyor; stüdyo sahibinin fark etmesinin tek yolu raporlara
bakmak.

Doğrulayıcı da bunu yakalamıyordu, çünkü tamamı şuydu:
`(v) => v == null || v.isEmpty ? '*' : null` — boş olmayan her metin
geçiyor, mesaj olarak da yerelleştirilmemiş bir yıldız.

Projede zaten doğru desen üç yerde vardı (`expenses_view`,
`calendar_screen`, `services_screen`): virgülü çevir, parse et, pozitif
olduğunu doğrula. Tahsilat diyaloğu tek istisnaydı. Tüm `double.parse`
çağrıları tarandı, başka istisna yok.

### Aynı diyalogda kaydırma da yoktu
Üçüncü kez aynı desen. `Dialog` kendi padding'ine `viewInsets` ekliyor,
yani klavye açıkken yükseklik neredeyse yarıya iniyor — ve bu diyalog
zaten yalnızca klavye açıkken kullanılıyor. Kaydet düğmesi ekranın altında
kalıyordu. `SingleChildScrollView`.

### Giriş ve kayıt ekranlarının alt satırı
"Hesabınız yok mu? Kayıt Ol" ve "Zaten hesabınız var mı? Giriş Yap" —
ikisi de esnek olmayan iki `Text`'ten oluşan bir `Row`'du. 320pt'de kayıt
ekranındaki çift gerçek fontla ~241px alan kaplıyor, mevcut genişlik
264px: varsayılan boyutta sığıyor ama Dynamic Type'ın bir kademesi taşırmaya
yetiyor. İkisi de `Wrap`.

### Şifre sıfırlama akışı teste alındı
İki adımlı ve bloc durumuna göre değişiyor, yani sessizce bozulabilecek
cinsten. Özellikle kod uzunluğu doğrulaması sabitlendi: Supabase'in e-posta
OTP uzunluğu proje ayarı (6-10) ve bir kez uygulamada 6, sunucuda 8'ken
her sıfırlama başarısız olmuştu. Test 6, 8 ve 10 haneyi kabul ettiğini,
5 haneyi reddettiğini doğruluyor.

### Bir ölçüm notu
Tahsilat diyaloğunun klavyeli testi 320pt yerine 375pt'de çalışıyor. 320'de
taşan tek şey `DropdownButtonFormField`'in kendi iç satırı ve sebebi
`flutter_test`'in her karakteri tam em karesi çizmesi — "Kredi Kartı"
gerçeğin iki katı genişlikte ölçülüyor. Bu bir ölçüm eseri, uygulamada
değiştirilecek bir şey değil; testin yorumunda da böyle yazıyor.

Toplam 78 test (60 → 78).




## 2026-09-24 — Türkçe harf hataları, ödeme duvarı ve iki yasal 404

Dördüncü tur. Bu kez test edilmemiş dört ekran (onam formu, ayarlar, ödeme
duvarı) ele alındı ve mercek ilk kez düzenden dile kaydı.

### Dart'ın büyük/küçük harf metotları Türkçe bilmiyor
`String.toUpperCase()` Unicode'un **varsayılan** eşlemesini uyguluyor, yani
`i` → `I`. Türkçede `i`'nin büyüğü `İ`. Sonuç: ayarlar ekranındaki bölüm
başlıkları **"DIL"** ve **"ABONELIK"** yazıyordu. Bunu bir Türk kullanıcı
ilk bakışta görür.

`lib/core/utils/turkish_case.dart` üç ayrı sorunu topluyor:

- **`toUpperCaseForLocale`** — başlıklar ve müşteri/sanatçı baş harf
  rozetleri. Yalnız `tr`/`az` için özel davranıyor.
- **`foldForSearch`** — `'Işık'.toLowerCase()` `'işık'` veriyor (noktasız I
  nokta kazanıyor), yani "ışık" yazan stüdyo sahibi müşterisini bulamıyordu.
  Müşteri, envanter ve personel aramaları artık i/ı/İ/I'yı tek harfe
  indirgiyor, hangisini yazdığı fark etmiyor.
- **`compareNamesForLocale`** — kod birimi sıralaması diyakritikli her harfi
  `z`'den sonraya atıyor, yani A-Z sıralamasında Çağla, Ömer, Şule ve Ülkü
  listenin dibinde bir blok oluşturuyordu. Türk alfabesi sırası, q/w/x
  sözlüklerdeki yerlerine yerleştirilmiş hâlde.

Tam Unicode collator değil, bilerek: Türkçe dışı diyakritikli harfler kod
birimine düşüyor. 11 birim testi davranışı sabitliyor.

Ayrıca envanter kartındaki gömülü İngilizce `'Expired'`/`'Expiring'` l10n'e
taşındı (bir önceki turun notu). `inkExpiredBadge` zaten vardı,
`inkExpiringBadge` eklendi. Uygulamada başka gömülü metin kalmadı — `Text(...)`,
`labelText`, `hintText` desenlerinin tümü tarandı.

### Ödeme duvarının alt bilgisi taşıyordu
"Kullanım Koşulları" ve "Gizlilik Politikası" yan yana sabit genişlikteydi;
kart 440pt'ye sınırlı olduğu için telefon ne kadar geniş olursa olsun **95px
taşıyordu**. `Wrap`. Bu ikisi App Review'ın tıkladığı bağlantılar.

### ⛔ O iki bağlantı zaten 404 dönüyor
`https://booking.inkflowpro.studio/terms.html` ve `/privacy.html` — ikisi de
GitHub Pages "Page not found". Otomatik yenilenen abonelik satan bir
uygulamada bunların çalışması App Store incelemesinin aradığı şeylerden
biri; **bu hâliyle gönderilirse reddedilir.** TestFlight için engel değil.

Sayfalar `public/` içinde hazır duruyor ama 23 yer tutucu içeriyorlar
(şirket adı, adres, e-posta, fiyat, yetkili mahkeme) — hiçbiri uydurulamaz.
`public/publish-legal.sh` yedi değeri alıp doldurulmuş kopyaları üretiyor,
eksik kalırsa duruyor. Yani iş, "yedi değeri yaz ve bir komut çalıştır"a
indirgendi.

### Temiz çıkanlar
Onam formu ekranı ilk kez teste alındı — dört şablon, üç uyum bölgesi
(KVKK/GDPR/ABD para birimine göre), iki doğrulama kapısı ve imzalanmış
formun salt-okunur olması. Hata çıkmadı. Ayarlar ekranı da düzen olarak
temiz; tek sorunu yukarıdaki harf hatasıydı.

Toplam 60 test (27 → 60).




## 2026-09-24 — Aynı mercek eski ekranlara: ödeme ve envanter kartları

Üçüncü tur. Ödemeler, personel ve envanter ekranları da dar telefonda
sınandı. Personel ekranı temiz çıktı; diğer ikisi aynı deseni taşıyordu.

- **Ödeme kartı**: tür rozeti ve ödeme yöntemi etiketi sabit genişlikte bir
  `Row`'daydı. `Wrap`'e çevrildi — sığmadıklarında alt alta geçiyorlar.
- **Mürekkep kartı**: lot numarası ve son kullanma tarihi satırları
  ikonlarının yanında sabit genişlikteydi ve epey taşıyorlardı. `Expanded` +
  ellipsis.

Bu iki ekran da #3-#6b ile değişmedi; bulgular önceden de oradaydı.

### Testin kendi tuzağı
Yardımcı fonksiyonun parametresi `List<BlocProvider>` olarak yazılmıştı. Tip
argümanı olmayan `BlocProvider`, `BlocProvider<dynamic>` demek — bloc'lar
yanlış tiple kaydoluyor ve her `context.read<PaymentBloc>()` başarısız
oluyordu. Doğru tip `SingleChildWidget` ama o `provider` paketinde ve bu
proje ona doğrudan bağımlı değil, o yüzden sağlayıcılar yerinde kuruluyor.
Ekranlar zaten patladığı için fark edildi; patlamasalardı "hiçbir şeyi test
etmediği için geçen" testler olurlardı.

Rapor ekranı ve ana panel de altı haneli tutarlarla dar telefonda sınandı;
ikisi de temiz çıktı. Toplam 27 test.

### Not
`inventory_screen.dart`'ta 'Expired'/'Expiring' metinleri l10n'dan değil,
gömülü İngilizce. Bu turda dokunulmadı.

---


## 2026-09-24 — Testler genişletildi; formlar kaydırılamıyordu

Bir önceki turun yöntemi işe yaradığı için aynı mercek kullanılan ekranlara
tutuldu. Dört bulgu daha çıktı, biri ciddi.

### Formlarda kaydırma yoktu
Randevu ekleme ve müşteri ekleme sayfalarının ikisi de çıplak bir `Column`'du
— ne `SingleChildScrollView` ne `ListView`. İçerik sığmadığında altı
kesiliyor ve **Kaydet düğmesine ulaşılamıyordu**; kaydırma olmadığı için
kullanıcının yapabileceği bir şey de yoktu.

En kötü anı tam da işe yarayacağı an: klavye açıkken kullanılabilir yükseklik
neredeyse yarıya iniyor, yani tutar yazarken. Üstelik #4 ile #5 randevu
formuna iki alan birden ekledi, yani durum yakın zamanda kötüleşti. İkisi de
`SingleChildScrollView` içine alındı.

### Bakiye kartı ve müşteri kartı taşıyordu
Bakiye kartındaki üç satırın da iki `Text`'i sabit genişlikteydi; Türkçe
etiketler uzun ("Toplam anlaşılan tutar") ve büyük bir tutarla yan yana dar
telefonda taşıyorlardı. Etiketler `Expanded`'a alındı — kısaltılacak taraf
her zaman etiket olmalı, tutar değil.

Müşteri listesi kartında telefon ve e-posta satırları aynı sorundaydı. Bu
#4'ten önce de vardı. `Expanded` + ellipsis; kartta kısalıyorlar, detay
sayfasında tam hâlleri duruyor.

### Doğrulanan davranış
Hizmet seçici ile tutar alanı arasındaki bağ test edildi: hizmet seçmek boş
tutarı dolduruyor, **elle yazılmış tutarı ezmiyor**, ve varsayılan fiyatı
olmayan bir hizmet alana hiç dokunmuyor. Üçü de tasarlandığı gibi çalışıyor.

Randevu formunun `ServiceBloc`'u nereden bulduğu da kontrol edildi: sayfayı
açan `MultiBlocProvider` onu geçirmiyor, `main.dart:199`'daki genel
sağlayıcıdan geliyor. Çalışıyor ama sayfanın kendi sağlayıcı listesine
bakarak anlaşılmıyor.

Toplam 17 test. `flutter analyze` temiz.

---


## 2026-09-24 — Yeni ekranlar için widget testleri; üç gerçek hata

#3-#6b arası eklenen ekranların hiçbiri hiçbir cihazda açılmamıştı ve bu
hâlleriyle TestFlight'a gittiler. `flutter analyze` temiz olduğu için
"çalışıyor" varsayılmıştı; oysa analiz ne boş listede patlayan bir null
kontrolünü, ne eksik bir l10n anahtarını, ne de Türkçede taşan bir satırı
görebiliyor.

Doğrulamanın yolu uygulamayı açmaktı ama bu parola gerektiriyor; onun yerine
ekranları doğrudan sahte veriyle kuran widget testleri yazıldı. Yeni paket
eklenmedi: her repository zaten `SupabaseClient? client` alıyor, o yüzden
alt sınıf yapıp metotları override etmek yetti.

### Testin çıkardığı üç hata

**1. `AnalyticsService` açılışta uygulamayı öldürebiliyordu.** `main.dart`
`Firebase.initializeApp()` başarısız olursa devam etsin diye özellikle
try/catch içinde — yorumu da bunu söylüyor. Ama hemen sonraki satır
`AnalyticsService()` çağırıyordu ve kurucu `FirebaseAnalytics.instance`'a
dokunuyordu: o try/catch'in dışında, `runApp`'tan önce. Yani bozuk bir
Firebase yapılandırması, tam da kendisine karşı yazılmış korumayı aşıp
uygulamayı açılışta düşürüyordu. Firebase erişimi artık tembel; kurucu hiçbir
koşulda patlamıyor, gözlemci de Firebase yoksa düz bir `NavigatorObserver`
dönüyor.

**2. Inbox talep kartı taşıyordu.** Ad, tarih hapı ve kanal rozeti tek bir
`Row`'daydı; yalnızca ad `Expanded`'dı, iki hap da sabit genişlikteydi.
Türkçede "Tercih Edilen Tarih: 24 Eyl 2026" ile "instagram üzerinden" yan
yana 375pt'lik bir telefonda zaten sınırdaydı — ve `source` 40 karaktere
kadar olabildiği için uzun bir kanal etiketi taşmayı garanti ediyordu. Ad
kendi satırına alındı (iki satır + ellipsis), haplar altında bir `Wrap`'e
taşındı; artık hiçbir metin uzunluğunda taşmıyor.

**3. `ServicesScreen`'de dokunma dalgası görünmüyordu.** `ListTile`, arka
plan rengi olan bir `Container`'ın içindeydi; mürekkep en yakın `Material`'a
çiziliyor, o da rengin altında kalıyordu. Flutter bunu assertion ile
bildiriyor. Proje zaten beş yerde `Material(type: MaterialType.transparency)`
kullanıyor — bu ekran tek istisnaydı.

### Yol boyunca
Inbox kartının onay/ret düğmeleri satırı da dar ekranda taşıyordu. Bu #6b ile
gelmedi, önceden de vardı; aynı kartta olduğu için `Wrap`'e çevrildi.

Ölçüm notu: `flutter_test` her karakteri tam kare çizen bir yazı tipi
kullanıyor, dolayısıyla testteki piksel rakamları gerçeğin yaklaşık iki katı.
Testler bilerek bu sıkı sınırla bırakıldı — geçmeleri gerçek cihazda bol pay
olduğu anlamına geliyor.

**Doğrulanmayan**: bu testler ekranların çökmediğini ve taşmadığını gösteriyor,
güzel göründüklerini değil. Görsel kontrol hâlâ yapılmadı.

---


## 2026-09-24 — Açılış sayfası + bekleme listesi (P1)

Pazarlama listesinin ilk maddesi. Rakibin bizden önde olduğu tek alan buydu
ve ürünle ilgisi yoktu: onların cilalı bir açılış sayfası var, bizim
`booking.inkflowpro.studio` dışında hiçbir tanıtım yüzeyimiz yoktu.

### Sayfa
`public/index.html` — tek dosya, build adımı yok, hiçbir Supabase anahtarı
içermiyor. TR/EN (tarayıcı diline göre varsayılan), altı özellik kartı,
bekleme listesi formu. `?src=` kanal etiketi `booking.html` ile aynı
sözleşmede.

**Uydurma sosyal kanıt yok**: rakip "50+ stüdyo" ve "4.9 puan" diyor ama
kendi sitesinde çelişen rakamlar var. Sayfa "kapalı beta, TestFlight'ta test
ediliyor" diyor — doğru olan bu ve arkasında gerçekten çalışan bir ürün var.

### Arka uç
`waitlist_signups` + `waitlist_signup_log` tabloları ve `join-waitlist` Edge
Function'ı. Korumalar `create-booking-request` ile aynı: honeypot alanı, IP
başına saatte 5 istek (IP ham saklanmıyor, yalnızca SHA-256 hash'i), sıkı
doğrulama, `source` temizleme.

Bir ayrıntı bilerek böyle: mükerrer kayıt **başarı** dönüyor, hata değil.
Hata dönmek "bu adres listede mi" sorusunun sorulabilmesi demek olurdu.

### İki hata, ikisi de testte yakalandı
1. `onConflict: 'email'` ile `lower(email)` üzerine kurulmuş fonksiyonel
   indeks eşleşmiyor — ON CONFLICT bir ifadeyi ancak birebir tekrar
   edilirse çıkarsayabiliyor, PostgREST'in `onConflict=` parametresi bunu
   ifade edemiyor. Kısıt düz kolona alındı, normalleştirme fonksiyona
   taşındı.
2. **Migration eksik yazılmıştı**: bu projede yeni tablolara otomatik grant
   verilmiyor, her rolün açık ve asgari izinleri var. `service_role`
   BYPASSRLS olsa da tablo izni olmadan hiçbir şey yazamıyor, bu yüzden her
   insert 500 dönüyordu. Ayrı bir migration ile `select, insert` verildi.
   `anon`/`authenticated`'a hiçbir izin verilmedi — buradaki e-posta
   adresleri hiçbir stüdyoya ait değil ve Data API'den görünmemeli.

Deploy edilmiş uç noktaya gerçek istek atılarak doğrulandı: büyük harfli
adres küçüğe indi, aynı adres ikinci kez tek satır kaldı,
`Instagram!! <script>` → `instagramscript`, honeypot dolu istek 200 döndü
ama veritabanına hiç girmedi. Test kayıtları silindi.

### Fastlane: locale yüzünden düşen lane
`fastlane beta` `Encoding::InvalidByteSequenceError` ile patlıyordu. Sebep
Fastfile değil kabuk: Ruby `Encoding.default_external`'ı açılışta locale'den
alıyor, `LANG` tanımsız bir kabukta bu US-ASCII oluyor ve xcodebuild
çıktısındaki ilk ASCII olmayan bayt lane'i öldürüyor — üstelik hata gym'in
platform tespitinin içinde patladığı için hiçbir şey anlatmıyor. Fastfile
artık encoding'i kendisi UTF-8'e sabitliyor; ileride CI'da da aynı tuzak
vardı.

**Yayınlanmadı**: `public/` doğruluk kaynağı. Sayfanın alt bilgisi henüz
yayınlanmamış `terms.html`/`privacy.html`'e bağ veriyor, bu yüzden üçü
birlikte yayınlanmalı. Ayrıntı `public/README.md`'de.

---


## 2026-09-24 — Kalan Edge Function kaynakları + `verify_jwt` repoya alındı

Bir önceki girdinin açıkta bıraktığı maddeyi kapatıyor. `get-studio-info`,
`invite-artist`, `send-appointment-reminders` ve `send-aftercare` yalnızca
bulutta yaşıyordu — Supabase panelinden silinse geri getirecek hiçbir kopya
yoktu. Dördü de `supabase functions download` ile birebir indirildi, artık
beşi de versiyonlu.

### `verify_jwt` ayarı sessiz bir tuzaktı
Fonksiyonların dördü canlıda `verify_jwt = false` ile çalışıyor, ama bu bilgi
yalnızca Supabase panelinde duruyordu. Repoda karşılığı olmadığı için
`supabase functions deploy` demek, CLI varsayılanı olan `verify_jwt = true`'yu
uygulayıp **dördünü birden kıracaktı**: booking sayfası oturumsuz çağırıyor,
hatırlatma ve bakım fonksiyonlarını ise pg_cron/pg_net çağırıyor ve ikisi de
Supabase JWT üretemiyor. `config.toml`'a `[functions.*]` blokları eklendi,
gerekçesiyle birlikte.

`invite-artist` bilerek dışarıda: çağıranın kendi JWT'sini `invite_artist`
RPC'sine geçiriyor, sahiplik kontrolü orada yapılıyor — yani JWT kapısının
açık kalması gerekiyor.

### Android araç zinciri yükseltildi
Flutter bir süredir AGP ≥ 8.11.1 ve Kotlin ≥ 2.2.20 istiyordu; ikisi de
altındaydı ve her derlemede uyarı düşüyordu. AGP 8.9.1 → 8.11.1, Kotlin
2.1.0 → 2.2.20, Gradle 8.12 → 8.14.3 (AGP 8.11 Gradle 8.13+ şartı koşuyor,
o yüzden üçü birlikte). Java kaynak/hedef 11'de bırakıldı — yükseltmenin
gerektirdiği bir şey değil, dokunulmadı.

**Doğrulandı**: temiz `flutter clean` sonrası `flutter build apk --debug`
geçti ve Flutter'ın sürüm uyarısı çıktıdan tamamen kayboldu.

---


## 2026-09-23 — Kaynak etiketleme (#6b) + Edge Function kaynakları repoya alındı

#6a ve P2'nin işe yarayıp yaramadığını **ölçen** madde. Booking linki Instagram biyografisine, WhatsApp'a ve QR koda konuyor ama hangisinin gerçekten talep getirdiği bilinmiyordu — bu olmadan "Instagram entegrasyonu" gibi pahalı bir işe girmek körlemesine yatırım olurdu.

- `appointment_requests.source` kolonu. **Check constraint yok, uzunluk sınırı var**: kanallar zamanla değişir ve kısıtlı bir liste her yeni kanalda migration gerektirirdi.
- `booking.html` `?src=` parametresini okuyup gönderiyor.
- Edge Function değeri **temizliyor**: küçük harfe çeviriyor, `[a-z0-9_-]` dışındaki her şeyi atıyor, 40 karaktere kesiyor. Burası kimlik doğrulamasız bir uç nokta, gelen veri hiçbir koşulda ham geçmemeli.
- `BookingLinkScreen`'e kanal seçici (Genel / Instagram / WhatsApp / QR). Seçim **QR kodu da etiketliyor** — kod dükkânda okutuluyor, yani ayrı bir kanal.
- Inbox kartında kanal rozeti; yalnızca etiketli taleplerde görünüyor, eski kayıtlar olduğu gibi kalıyor.

### Edge Function kaynakları artık repoda
`create-booking-request` şimdiye kadar yalnızca deploy edilmiş hâlde vardı, kaynağı hiçbir yerde versiyonlanmıyordu. `supabase/functions/create-booking-request/` altına alındı (`index.ts` + `fcm.ts`) ve güncel sürüm CLI ile oradan deploy edildi. Kalan üç fonksiyon (`get-studio-info`, `send-appointment-reminders`, `send-aftercare`) hâlâ yalnızca bulutta.

### Doğrulandı
Gerçek bir çağrıyla uçtan uca test edildi. Bilerek kötü bir değer gönderildi (`Instagram!! <script>`), veritabanına `instagramscript` olarak düştü — temizleme çalışıyor. Test kaydı silindi. `flutter analyze` temiz, iki platform da derleniyor.

---

## 2026-09-23 — Booking linkini paylaşma (#6a) + booking sayfası büyüme döngüsü (P2)

### Uygulama tarafı (#6a)
Link zaten vardı ama stüdyonun onu Instagram biyografisine koyması için uygulamadan kopyalayıp başka yere yapıştırması gerekiyordu. Yeni `BookingLinkScreen`: QR kod, seçilebilir link, kopyala ve paylaş.

- QR her temada **beyaz zemin üzerinde**; okuyucular koyu zeminde zorlanıyor.
- Ayarlardaki satır artık kopyalamak yerine bu ekranı açıyor; kopyalama içeride duruyor.
- Yüz yüze paylaşım (dükkânda, kartvizitte) QR ile tek adıma indi.

### Pazarlama (P2)
`public/booking.html` sonuna ölçülü bir "InkFlow ile hazırlandı" bağı eklendi (TR/EN, dil geçişine bağlı). Gerekçe yol haritasında: bu sayfayı her stüdyo kendi biyografisine koyuyor, dolayısıyla sayfayı gören her müşteri potansiyel bir kanal — ve bu kanal zaten elimizdeydi, kullanmıyorduk. Stüdyonun kendi markasının önüne geçmemesi için %45 opaklıkta ve en altta.

**Yayınlanmadı**: `public/` doğruluk kaynağı, canlıya çıkması için `inkflow-booking` reposuna kopyalanması gerekiyor (`public/README.md`).

### Yol boyunca: yanlış teşhis edilen bir derleme hatası
`qr_flutter`/`share_plus` eklenince Android derlemesi `GeneratedPluginRegistrant.java: cannot find symbol` ile kırıldı — `device_info_plus` ve `package_info_plus` sınıfları bulunamıyordu.

İki yanlış teşhis yapıldı ve ikisi de test edilerek elendi:
1. **"pub add bunları majör sürüm atlattı, yeni sürümler Kotlin 2.2+/AGP 8.11+ istiyor."** Sürümler gerçekten 12→13 ve 9→10 yükselmişti, ama eski sürümlere sabitlemek hatayı **çözmedi**.
2. **"Registrant v1 embedding konumunda kalmış eski bir artefakt."** Dosya silindi, Flutter aynı yere yeniden üretti — konum doğruymuş.

Gerçek sebep **bozuk Gradle önbelleğiydi**; `flutter clean` sonrası her şey derlendi. Sabitlemeler ve bu arada çıkarılan `share_plus` geri alındı, çünkü yanlış gerekçeye dayanan bir kısıtı repoda bırakmak ileride yanıltırdı. Sabitlemesiz ve `share_plus` dahil temiz derleme ayrıca doğrulandı.

Ders: bağımlılık değişiminden sonra Android'de açıklanamayan "cannot find symbol" görülürse **önce `flutter clean`**, sürüm avına sonra çıkılmalı.

### Doğrulanmadı
`flutter analyze` temiz, iki platform da derleniyor. QR ekranı ve booking sayfası değişikliği canlı görülmedi.

---

## 2026-09-23 — Hizmet/fiyat kataloğu (yol haritası #5)

Randevunun ne işi olduğu şimdiye kadar yalnızca serbest metin notlarda duruyordu. Katalog iki şeyi birden açıyor: randevu formunda fiyatın kendiliğinden dolması ve ileride "hangi hizmet daha çok satıyor" analizi.

- Yeni `services` tablosu: ad, varsayılan fiyat (nullable), süre (nullable), `is_active`. RLS + dört politika. Aynı stüdyoda aynı isimden iki hizmet olmasın diye **büyük/küçük harf duyarsız** tekil indeks — davet e-postası kontrolündeki desenle aynı.
- `appointments.service_id`, **`on delete set null`** ile. Silinen bir hizmet geçmiş randevuları götürmemeli; tutar zaten `appointments.price`'a kopyalandığı için kayıt bozulmuyor.
- `ServiceModel` / `ServiceRepository` / `ServiceBloc`.
- Ayarlar → Stüdyo bölümüne "Hizmetler ve Fiyatlar" satırı; liste, ekleme/düzenleme, aktif-pasif ve silme.
- Randevu formuna hizmet seçici. **Fiyat yalnızca alan boşken dolduruluyor** — kullanıcının elle girdiği tutarı hizmet değişiminde ezmek yanlış olurdu (indirim, ek iş).
- Pasif hizmetler seçiciye düşmüyor ama listede soluk görünüyor; silinmiş değiller.
- l10n: 18 yeni anahtar, TR + EN.

### Üç yerde aynı ayrım
Fiyat alanları (`services.price`, `appointments.price`) nullable ve bu üç yerde de bilinçli: **null = konuşulmadı/değişken, 0 = ücretsiz.** Bunları birbirine indirgemek borç hesabını ve "fiyat değişken" hizmetleri bozardı.

### Doğrulanmadı
`flutter analyze` temiz, iki platform da derleniyor. Ekranlar canlı görülmedi. Migration prod'a uygulandı; dev hâlâ `INACTIVE` ve artık **üç migration geride** (`20260923120000`, `20260923140000`, `20260923160000`).

---

## 2026-09-23 — Ürün analitiği (Firebase Analytics)

Testçi aşamasının asıl sorusu için: hangi özellikler gerçekten açılıyor ve tamamlanıyor?

Amplitude/Pendo yerine Firebase Analytics seçildi — Firebase zaten kurulu, tek paket, yeni hesap ve yeni anahtar gerektirmiyor, Crashlytics'in yanına doğal oturuyor.

- `AnalyticsService`: ince bir sarmalayıcı. **Dev derlemelerinde kapalı**, Crashlytics'le aynı gerekçe — geliştirici trafiği birkaç gerçek stüdyonun sinyalini boğardı.
- Ekran görüntülemeleri `FirebaseAnalyticsObserver` ile otomatik (`navigatorObservers`). "Hangi ekran açılıyor" sorusunu bedavaya cevaplıyor.
- Tamamlanan eylemler ayrıca işaretlendi: randevu oluşturma (fiyat girilmiş mi bilgisiyle), ödeme alma (tip), gider ekleme (kategori), müşteri ekleme. Ekran görüntülemesi "açtı"yı, bunlar "bitirdi"yi söylüyor; ikisi farklı sorular.
- Olaylar **arayüzün başarı yolundan** gönderiliyor, bloc'lardan değil — bloc'lar analitikten habersiz kalıyor.
- Her çağrı `try/catch` içinde ve prod değilse hiç gönderilmiyor: analitik hiçbir koşulda kullanıcı eyleminin başarısız olmasının sebebi olmamalı.

### Doğrulanmadı
`flutter analyze` temiz, iki platform da derleniyor. Gerçek olay akışı **görülmedi** — Firebase konsolunda olaylar birkaç saat gecikmeyle görünür, ilk testçi kullanımı doğrulayacak.

---

## 2026-09-23 — Müşteri borç/alacak görünümü (yol haritası #4)

### Yol haritası tahmini yanlıştı
"Yeni tablo gerekmiyor, hesaplanan bir görünüm" yazmıştım. `appointments` tablosunda **fiyat alanı olmadığı** ortaya çıktı: `payments` ödenen tarafı tutuyordu ama karşılığında ne kadar anlaşıldığı hiçbir yerde yazmıyordu, dolayısıyla borç hesaplanamıyordu. Şema değişikliği zorunluydu.

- Yeni migration: `appointments.price numeric(10,2)`, nullable ve negatif olamaz. **Nullable bırakılması kasıtlı** — fiyatı henüz konuşulmamış randevular var ve 0 yazmak "ücretsiz" ile "belirsiz"i aynı şeye indirger. Toplamlarda null'lar atlanıyor; 0 sayılsaydı müşteri borçsuz görünürdü.
- `AppointmentModel`: `price` alanı, ayrıca `paidTotal` ve `balanceDue` yardımcıları. `paidTotal`, `payments` join'i yüklenmemişse **null** dönüyor — 0 dönmek "hiç ödenmedi" ile "bilmiyoruz"u karıştırırdı.
- Randevu formuna "Anlaşılan tutar (isteğe bağlı)" alanı; boş bırakılırsa null kalıyor.
- `CustomerRepository.fetchBalance()`: anlaşılan ve ödenen toplamları ayrı ayrı döndürüyor, farkı hesaplamıyor — çağıran taraf ikisini de gösteriyor çünkü "anlaşıldı ama ödenmedi" ile "hiç randevu yok" kullanıcı için farklı şeyler.
- Müşteri detayına bakiye kartı: anlaşılan / ödenen / kalan. Borç varsa kırmızı, yoksa "bekleyen borç yok". **Hiç veri yoksa kart hiç gösterilmiyor** — sıfırlarla dolu bir kart yanlış bir "borçsuz" izlenimi verirdi.
- Virgüllü tutar girişi burada da normalize ediliyor.
- l10n: 5 yeni anahtar, TR + EN.

### Doğrulanmadı
`flutter analyze` temiz, iki platform da derleniyor. Ekranlar canlı çalıştırılıp **görülmedi**. Migration prod'a uygulandı; **dev'e uygulanmadı** — dev projesi `INACTIVE` (ücretsiz Supabase projeleri duraklatılıyor). Dev bir sonraki kullanımda uyandırılıp `supabase db push` ile iki migration birden yetiştirilmeli (`20260923120000` ve `20260923140000`).

---

## 2026-09-23 — Sanatçı komisyon oranı (yol haritası #3, ikinci yarı)

Gider takibinin tamamlayıcısı. Dövme stüdyolarında sanatçılar genelde komisyonla çalışır; bu oran olmadan ne kârlılık ne sanatçı bazlı hakediş hesaplanabiliyordu.

- `ArtistModel.commissionRate` (yüzde, 0-100). **`toJson`'a bilerek konmadı** — o metot yalnızca sanatçının kendi düzenleyebildiği kolonları taşıyor.
- `ArtistRepository.updateCommission()` düz bir `update` değil, `update_artist_commission` RPC'sini çağırıyor. Gerekçe migration'da da yazılı: `commission_rate` kolon yetkisi listesinde yok, çünkü `artists_update_own` politikası sanatçının kendi satırını güncellemesine izin veriyor ve yetki verilseydi sanatçı kendi oranını %100 yapabilirdi. RPC sahip kontrolü + stüdyo eşleşmesi yapıyor.
- `StaffBloc`: `UpdateArtistCommission` olayı, rol değişikliğiyle aynı hata toparlama deseniyle (hata durumunda önceki `StaffLoaded` geri yükleniyor).
- Personel eylem sayfasına "Komisyon Belirle" satırı — **yalnızca sahibe görünür** ve alt satırda mevcut oran yazıyor, böylece sahip ayarladığı değeri teyit edebiliyor. Arayüzdeki bu gizleme yalnızca kolaylık; asıl zorlama sunucuda.
- Virgüllü giriş burada da normalize ediliyor (Türkçe klavye varsayılanı).
- l10n: 5 yeni anahtar, TR + EN.

### Doğrulanmadı
`flutter analyze` temiz, iOS ve Android derlemeleri geçiyor. Gider ekranında olduğu gibi **canlı çalıştırılıp görülmedi**; ayrıca komisyonun yetkisiz bir sanatçı tarafından değiştirilemediği RPC üzerinden pratikte denenmedi — kolon yetkilerinin doğru olduğu prod'da SQL ile doğrulandı ama gerçek bir sanatçı oturumuyla test edilmedi.

---

## 2026-09-23 — Gider takibi (yol haritası #3, birinci yarı)

Finans tarafında yalnızca `payments` (gelir) vardı; kârlılık gider olmadan hesaplanamıyordu. Rakip analizinde çıkan en somut eksiklerden biriydi.

- Yeni `expenses` tablosu: kategori (kira/malzeme/ekipman/maaş/fatura/pazarlama/diğer, check constraint ile), tutar (pozitif zorunlu), açıklama, tarih. RLS + dört politika + `(studio_id, expense_date desc)` indeksi.
- `ExpenseModel` / `ExpenseRepository` / `ExpenseBloc` — `payments` katmanının birebir deseni.
- Finans sekmesi ikiden üçe çıktı: Genel Bakış / Ödemeler / **Giderler**. Gider görünümü ödemelerinkiyle aynı yapıda (ay toplamı kartı + liste), ama kırmızı tonda; gelir ve gider aynı şekilde okunuyor.
- l10n: 21 yeni anahtar, TR + EN.

### Sanatçı komisyonu — güvenlik notu
Migration `artists.commission_rate` kolonunu da ekliyor ama **kolon yetkisi verilmiyor**. Sebebi önemli: `artists_update_own` politikası sanatçının kendi satırını güncellemesine izin veriyor, dolayısıyla `grant update (commission_rate)` verilseydi bir sanatçı kendi komisyonunu %100 yapabilirdi. Rol değişikliğindeki desen izlenip sahip kontrollü bir RPC yazıldı: `update_artist_commission(uuid, numeric)`. Prod'da `authenticated` rolünün güncelleyebildiği kolonların hâlâ yalnızca `name, working_hours` olduğu doğrulandı.

### İki düzeltme
- Tutar alanı virgüllü girişi (Türkçe klavye varsayılanı) parse edemiyordu; normalize ediliyor.
- Gider ekleme alt sayfası klavye açıkken küçük ekranlarda taşıyordu; kaydırılabilir yapıldı.

### Doğrulanmadı
`flutter analyze` temiz, iOS ve Android derlemeleri geçiyor, widget ağacı sınırsız yükseklik hatalarına karşı gözden geçirildi — ama **ekran canlı çalıştırılıp görülmedi**. Bu projede daha önce `analyze`'ın yakalamadığı bir layout hatası simülatörde ortaya çıkmıştı; gider ekranı ilk açılışta gözle kontrol edilmeli.

### Dev veritabanı uyarısı
Migration prod'a uygulandı ve doğrulandı. **Dev projesi `INACTIVE`** — ücretsiz Supabase projeleri hareketsizlikten sonra duraklatılıyor ve uyanması zaman alıyor, sorgular timeout veriyor. Migration'ın dev'e gidip gitmediği doğrulanamadı; dev bir sonraki kullanımda uyandırılıp `supabase db push` ile kontrol edilmeli.

---

## 2026-09-23 — Çökme raporlama (Crashlytics)

Yol haritasında Sentry yazıyordu; **Crashlytics'e çevrildi**. Firebase zaten push için kurulu ve yapılandırma dosyaları yerinde — Sentry yeni bir satıcı, yeni hesap ve yeni anahtar demekti. Aynı işi yeni bağımlılık eklemeden yapıyor.

- `main.dart`: Firebase başlatma artık başarısını izliyor ve başarılıysa çökme raporlama kuruluyor. İki ayrı yakalayıcı var çünkü farklı şeyleri yakalıyorlar: `FlutterError.onError` çerçeve içindeki hatalar (build/layout/paint), `PlatformDispatcher.instance.onError` ise çerçeveye hiç ulaşmayan asenkron hatalar.
- **Dev derlemelerinde kapalı** (`AppConfig.isProd`). Geliştirirken üretilen çökmeler gerçek testçi raporlarıyla aynı panele karışsa sayılar anlamsızlaşırdı.
- Kurulum kendisi `try/catch` içinde: raporlama kurulumu hiçbir koşulda uygulamanın açılmasını engellemez.
- Android: `com.google.firebase.crashlytics` Gradle eklentisi eklendi (google-services'te olduğu gibi, eklenti olmadan mapping dosyası yüklenmez ve release yığın izleri okunmaz kalır).
- `main.dart`'taki eskimiş yorum düzeltildi: "yapılandırma dosyaları repoda değil" diyordu, ikisi de repoda.

### Doğrulanmadı
Kablolama doğru ve iki platformda da derleniyor, ama **uçtan uca gerçek bir çökmeyle denenmedi**. Crashlytics ilk veriyi aldığında Firebase konsolunda kendiliğinden etkinleşir; ilk gerçek testçi çökmesi hem özelliği hem panelin açılışını doğrulayacak.

iOS'ta **native** çökmelerin sembolize edilmesi için dSYM yüklemesi gerekiyor (Xcode'a bir run script build phase'i). Eklenmedi: Dart tarafındaki hatalar yığın izini metin olarak taşıdığı için dSYM olmadan da okunabiliyor ve testçilerden beklenen asıl sinyal bu. Native sembolizasyon ayrı bir iş olarak bırakıldı.

---

## 2026-09-23 — Rakip analizi ve yol haritası

`tattooappy.com` tarandı ve `docs/ROADMAP.md` yazıldı.

**Bulgu: rakibin ürünü yok.** Tek eylem bekleme listesi; giriş, uygulama, mağaza bağlantısı yok, üç fiyat paketi de ₺0 "yakında". Sitede değiştirilmemiş şablon artıkları var (`hello@startus.com`, `hello@prismo.com`, bekleme sayfasında şablonun ürün adı "Wait"), sosyal linkler profil değil site ana sayfaları, footer'daki SSS ve Referanslar bölümleri sayfada yok, kullanıcı sayısı kendi içinde çelişiyor (30+ beta / 300k users). Özellik listeleri teslim edilmiş yetenek değil, vaat.

**Buradan çıkan gerçek eksiklerimiz:** gider takibi (yalnızca gelir var), sanatçı komisyon oranı (hiç yok), müşteri borç/alacak görünümü, hizmet/fiyat kataloğu, Instagram/WhatsApp kanalı, çift yönlü mesajlaşma, çoklu şube.

**Doğrulanan artılarımız:** native mobil uygulama (onlarınki "mobil uyum" = responsive web), muvafakatname + imza, envanter/mürekkep takibi, public booking sayfası, KVKK uyumu — bu dördü rakibin listesinde hiç geçmiyor; gizlilik politikalarında KVKK kelimesi dahi yok.

**Ürün dışı eksik:** pazarlamada onlar önde. Cilalı bir açılış sayfaları var ve e-posta topluyorlar; bizim tanıtım yüzeyimiz yok. Yol haritasına ayrı bir pazarlama izi eklendi — en yüksek getiri/emek oranlı madde, zaten sahip olduğumuz booking sayfasını büyüme kanalına çevirmek (1 saat).

Yönlendirici ilke olarak "en büyük özellik" değil "zamanlama avantajını en hızlı nakde çeviren" sırası benimsendi: rakip bekleme listesi toplarken bizim çalışan uygulamamız var ve bu avantaj bekleyerek korunmuyor.

---

## 2026-09-10 — İlk TestFlight sürümü yüklendi (build 1)

`fastlane beta` çalıştı; sürüm 1.0.0, build 1 TestFlight'ta. Doğrulama: `fastlane verify` artık son build'i 1 olarak okuyor ve bir sonraki yüklemenin 2 olacağını söylüyor.

### İki adımda çözülen imzalama sorunu

**1. Dağıtım sertifikası yoktu.** Arşiv alınıyor ama dışa aktarma `No signing certificate "iOS Distribution" found` ve `No profiles for 'studio.inkflowpro' were found` ile düşüyordu. Makinede yalnızca *Apple Development* sertifikası vardı; TestFlight yüklemesi *Apple Distribution* ve bir App Store provisioning profile'ı istiyor.

Sertifikayı elle oluşturmak yerine `-allowProvisioningUpdates` eklendi — App Store Connect kimlik doğrulamasıyla birlikte Xcode ikisini de kendisi üretiyor. `xcargs` arşivleme adımına, `export_xcargs` dışa aktarma adımına gidiyor; asıl gereken ikincisi.

**2. Kimlik doğrulama parametreleri mükerrer oldu.** İlk denemede `-authenticationKeyPath/ID/IssuerID` elle eklenmişti ve xcodebuild `option '-authenticationKeyPath' may only be provided once` dedi. Sebep: gym, yukarıdaki `app_store_connect_api_key` çağrısını görüp bu parametreleri xcodebuild'e **kendisi** geçiyor. Elle eklenenler kaldırıldı, yalnızca `-allowProvisioningUpdates` bırakıldı. Fastfile'da bu bir yorumla işaretlendi.

### Not
Dağıtım sertifikası hesap başına sınırlı (genelde 3). Bu ilk üretilendi; ileride "sertifika limiti" hatası görülürse eskiler developer.apple.com'dan temizlenmeli.

---

## 2026-09-10 — Uygulama ikonu

Varsayılan Flutter logosu değiştirildi. Kaynak `assets/icon/app_icon.svg`; PNG'ler `rsvg-convert` ile, platform boyutları `flutter_launcher_icons` ile üretiliyor.

### Tasarım
Dönel (rotary) tipi dövme makinesi silueti, mor degrade üzerinde beyaz. Klasik bobinli makine tercih edilmedi: bobin ve armatür detayları 40 pikselde okunmaz hâle geliyor, kalem gövdeli rotary ise silueti koruyor — ayrıca modern stüdyolarda fiilen kullanılan tip bu.

**İlk deneme atıldı.** İğnenin altında ayrı duran simetrik bir yay vardı; makineyle birlikte **gülen bir yüz** gibi okunuyordu ve iğne küçük boyutta tamamen kayboluyordu. İkinci sürümde iz, iğne ucundan **geçen** yükselen ve asimetrik tek bir hamleye çevrildi — hem yüz illüzyonu kalktı hem makinenin çizim yaptığı anlatılmış oldu. İğne kısaltılıp kalınlaştırıldı. 96 pikselde okunurluk ayrıca doğrulandı.

### Teknik
- iOS 1024x1024 ikonunda alfa kanalı yok (`remove_alpha_ios`); App Store alfa kabul etmiyor.
- Android adaptive icon için ayrı bir ön plan katmanı (`app_icon_foreground.svg`) var, içerik %62'ye küçültülüp ortalandı — maske kenarlardan kırpıyor. Arka plan düz renk (`#5D17C4`).
- 21 iOS ikonu + 5 Android mipmap + adaptive icon XML üretildi; `Contents.json`'daki 25 girdinin tamamı yerinde.

### flutter_launcher_icons'ın bozduğu ayar (düzeltildi)
Araç `ASSETCATALOG_COMPILER_APPICON_NAME` yazmayı hedeflerken, bu ayarın bulunmadığı iki **RunnerTests** yapılandırmasında yanlış anahtarı ezdi: boolean bekleyen `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` `YES` yerine `AppIcon` oldu. İki satır elle geri alındı; `project.pbxproj` commit'lenmiş hâline döndü. **İkon yeniden üretilirse bu kontrol tekrarlanmalı** — `git diff ios/Runner.xcodeproj/project.pbxproj` boş olmalı.

Doğrulama: `flutter analyze` temiz, iOS ve Android derlemeleri geçiyor.

---

## 2026-09-10 — App Store Connect bağlandı; Fastfile'da kaçış hatası

- Uygulama kaydı ve App Store Connect API anahtarı hazır. `verify` lane'i eklendi: hiçbir şey derlemeden ve yüklemeden ASC'ye bağlanıp son TestFlight build numarasını okuyor. İlk çalıştırmada `studio.inkflowpro` için 0 döndü — uygulama kaydı yerinde, henüz yükleme yok.
- `ASC_KEY_ID` / `ASC_ISSUER_ID` / `ASC_KEY_PATH` `~/.zshrc`'ye eklendi. Bunlar tanımlayıcı, gizli değil; `.p8` dosyası `~/.appstoreconnect/private_keys/` altında ve `.gitignore`'da `*.p8` var.

### Fastfile'da kaçış hatası (kendi hatam)
`sh` çağrısı argümanları ayrı ayrı veriyordu; fastlane her argümanı kaçışlarken `=` işaretini de kaçışlıyor ve bayrak Flutter'a `--dart-define-from-file\=config/prod.json` olarak ulaşıyordu. Derleme, **dağıtım hedefiyle ilgili tamamen yanıltıcı bir hatayla** düştü ("increase your app's minimum platform version to 15.0") — oysa hedef üç build config'inde de zaten 15.0'dı. Aynı komut elle çalıştırıldığında sorunsuz derlendi (37 MB, imzalı), yani sebep bayraktı.

`sh` artık tek dize alıyor. `fastlane check` geçiyor.

Ders: fastlane'in `sh`'ine argümanları ayrı ayrı vermeyin; kaçışlama bayrakları bozuyor ve ortaya çıkan hata sebebi göstermiyor.

---

## 2026-09-10 — Dev veritabanı kuruldu; migration dosyaları yetkili içerikle değiştirildi

### `supabase migration fetch` — doğru araç
Migration dosyaları önce elle, uzak geçmiş tablosundan okunarak yazılmıştı. CLI'da tam bu iş için **`supabase migration fetch`** komutu varmış; çalıştırıldı ve 28 dosya yetkili içerikle üzerine yazıldı. Elle yazılanlarla farkın yalnızca baştaki boş satır ve sondaki noktalı virgül olduğu `diff -w -B` ile doğrulandı — içerik doğruydu, ama komut baştan bulunmalıydı.

### Baseline: `supabase/baseline/schema.sql`
Docker kurulunca `supabase db dump` çalıştı (38 KB, `public` şeması). Zincir boş bir veritabanını ayağa kaldıramadığı için — dokuz çekirdek tablo hiçbir migration'da `create table` ile yaratılmıyor — bu anlık görüntü `supabase/baseline/` altına, **migration olarak değil**, ortam kurma aracı olarak kondu. `migrations/` altına konulsaydı sonraki migration'lar çakışırdı: `add column form_type` `if not exists` içermiyor ve `add constraint` ifadeleri tekrarlanamaz.

### Dev projesi kuruldu (`hjmcdvnxhhorbieguqby`)
1. Baseline geçici bir çalışma klasöründen `db push` ile uygulandı (ana repo prod'a bağlı bırakıldı).
2. `db dump` `storage` şemasını kapsamadığı için iki bucket (`signatures`, `tattoo-photos`, ikisi de private) ve sekiz politika elle oluşturuldu.
3. **Aftercare tetikleyicisi dev'in kendi URL'ine çevrildi.** Dump prod URL'iyle geldiği için, düzeltilmeseydi dev'de tamamlanan bir test randevusu **gerçek müşteriye** bakım e-postası gönderecekti. Bu, dev ortamının en somut riskiydi.
4. Migration geçmişi 28 gerçek kayıtla eşitlendi (baseline satırı silindi), böylece sonraki `db push` her iki ortamda da artımlı çalışıyor.
5. `cron` şeması dump'a dahil olmadığı için dev'de cron işi yok — istenen de bu: dev'deki bir zamanlama prod'un hatırlatma fonksiyonunu çağırmamalı.

Doğrulama: dev'de 12 tablo, 38 politika, 12 fonksiyon, 2 özel bucket, 8 storage politikası, 0 cron işi; `supabase migration list` yerel ile dev geçmişinin tamamen eşleştiğini gösteriyor.

### Dev'de hâlâ eksik olanlar (kasıtlı)
Vault secret'ları, Edge Function'ların deploy'u ve auth ayarları (SMTP, e-posta şablonları). Dev'de push veya e-posta denenecekse gerekli; yoksa Edge Function'lar zaten sessizce devre dışı kalıyor. `supabase/baseline/README.md`'de yazılı.

---

## 2026-09-09 — Backend migration geçmişi repoya alındı (28 migration)

`supabase db pull` bu projede çalışmadı: yerel `supabase/migrations/` boşken uzak geçmişle uyuşmadığı için `LegacyDbPullMigrationConflictError` verdi ve çözüm olarak 28 kaydı `--status reverted` ile işaretlemeyi önerdi. **Bu öneri izlenmedi**: her migration'ın SQL'inin tek kopyası o tabloda duruyordu, komutlar çalıştırılsa kalıcı olarak kaybolacaktı. `supabase db dump` de denendi, Docker gerektirdiği için (`LegacyDockerRunError`) çalışmadı.

Dosyalar bunun yerine uzak `supabase_migrations.schema_migrations` tablosundaki `statements` kolonundan doğrudan yazıldı. `supabase migration list` artık 28 satırın tamamında `local` ve `remote` sütunlarının eşleştiğini gösteriyor; `db pull`/`db push` bundan sonra normal çalışır.

Bu, dev ortamının önkoşulu olmasının ötesinde tek başına bir risk kapatıyor: 2 Temmuz'dan bu yana yapılan tüm şema, RLS, RPC ve tetikleyici değişikliklerinin kaynağı artık yalnızca bulutta değil.

### Bulunan asıl sorun: zincir boş bir veritabanını ayağa kaldıramaz

Migration takibi, tablolar **zaten oluşturulduktan sonra** başlamış. Dokuz çekirdek tablo — `studios`, `artists`, `customers`, `appointments`, `appointment_requests`, `inventory`, `consent_forms`, `payments`, `appointment_inks` — hiçbir migration'da `create table` ile yaratılmıyor; ilk migration doğrudan `alter table public.customers alter column studio_id set default ...` ile başlıyor. Muhtemelen panelin tablo editöründen oluşturulmuşlar.

Sonuç: `supabase db push` boş bir projede ilk `alter table` satırında patlar, yani **dev projesi henüz kurulamaz**. Eksik baseline'ı doğru üretmenin yolu `supabase db dump` (Docker gerektiriyor); elle `create table` yazmak kısıtlar, varsayılanlar ve yabancı anahtarlar bakımından sessiz sapma riski taşıdığı için tercih edilmedi. Adımlar `docs/RELEASE.md`'de.

### İkinci bulgu: iki migration prod URL'ini sabit içeriyor

`schedule_appointment_reminders` ve `auto_aftercare_setup`, Edge Function adresi olarak prod projesinin URL'ini gömülü tutuyor. Dev'e olduğu gibi uygulanırsa **dev'deki cron ve tetikleyici prod'un fonksiyonlarını çağırır** — yani dev'de tamamlanan bir randevu, gerçek müşteriye bakım e-postası gönderebilir. Dev'de bu ikisi atlanmalı veya URL değiştirilmelidir. `docs/RELEASE.md`'ye yazıldı.

---

## 2026-09-09 — dev/prod ortamları + fastlane ile TestFlight

### Ortam ayrımı
- Yeni Supabase projesi **InkFlow Dev** (`hjmcdvnxhhorbieguqby`, eu-central-1, ücretsiz kota — aylık $0 olduğu oluşturmadan önce doğrulandı).
- `lib/core/config/app_config.dart`: `APP_ENV`, `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` `--dart-define`'dan okunuyor. **Varsayılan prod** — bayrağı unutulmuş bir release derlemesi asla dev'e yazmamalı; ters hata zararsız ve görünür.
- `config/dev.json` ve `config/prod.json`: `--dart-define-from-file` ile tek bayrakla ortam seçimi. İçlerindeki anahtarlar publishable (public) anahtarlar, repoda durmaları sorun değil.
- Dev derlemelerinde sağ üstte turuncu **DEV** şeridi. Prod'a karşı demo yapıp farkına varmama klasik hatasına karşı ucuz sigorta.
- Tek bundle ID ve tek Firebase projesi korundu. Tam flavor ayrımı (ayrı bundle ID, ayrı App ID, ikinci Firebase uygulaması, ikinci APNs yapılandırması) MVP için ağır bulundu; iki uygulamanın telefonda yan yana durması karşılığında iki kat imzalama yönetimi gerekiyordu.

### fastlane
- Homebrew ile `fastlane 2.239.0` ve `supabase CLI 2.117.0` kuruldu. fastlane brew'dan geldiği için ayrıca Gemfile/bundler kurulmadı — aynı ikiliden iki kurulum yolu olmaması bilinçli (bkz. fvm'de yaşanan brew/pub-global çakışması).
- `ios/fastlane/Fastfile`, iki lane: `beta` (derle + TestFlight'a yükle) ve `check` (yalnızca release derlemesi, yükleme yok).
- Kimlik doğrulama App Store Connect **API anahtarıyla**; Apple ID parolası ve 2FA istemiyor, yani gerçekten betiklenebilir. Anahtar ve kimlikler ortam değişkenlerinden okunuyor, repoda durmuyor (`.gitignore`'a `*.p8` eklendi).
- Build numarası TestFlight'taki son numaradan türetiliyor. Sabit bırakılırsa ikinci yükleme reddedilir ve pubspec'teki `+1` kendiliğinden değişmez.
- `opt_out_usage` ile fastlane'in analitik gönderimi kapatıldı.

### CI kararı: şimdilik yok
Tek kişilik bir projede hosted runner'ın asıl faydası ekip koordinasyonu; karşılığında imzalama sertifikalarını CI'a taşıma külfeti geliyor. GitHub Actions'ta macOS dakikası private repoda 10x sayılıyor (ücretsiz kota pratikte ayda ~200 macOS dakikası, bu projede build 10-20 dk). Lane'ler CI'a taşınmaya hazır yazıldı; gerektiğinde aynı `beta` lane'i bir runner'da çalışır.

### Ortaya çıkan asıl bulgu: backend versiyonlanmıyor
`supabase/` klasörü repoda **yoktu**. Şema, RLS politikaları, RPC'ler, tetikleyiciler ve dört Edge Function'ın kaynağı yalnızca bulutta duruyor. Bu, dev ortamının önkoşulu olmasının ötesinde tek başına bir risk: bugün proje silinse geri getirecek kaynak yok.

`supabase init` ile yapı kuruldu ama migration'lar **indirilmedi**: `supabase db pull` Supabase girişi ve veritabanı parolası istiyor, ikisi de kimlik bilgisi. Komutlar `docs/RELEASE.md`'de adım adım yazılı, çalıştırılması kullanıcıya bırakıldı.

### docs/RELEASE.md
Ortam tablosu, günlük komutlar, şema değişikliği akışı (önce dev, sonra prod), dev projesinde elle yapılması gerekenler (Vault secret'ı, Edge Function'lar, auth ayarları — migration'lar bunları taşımaz), TestFlight hazırlığı ve Android'in neden henüz kurulmadığı.

---

## 2026-09-09 — Güvenlik: muvafakatname imzaları herkese açıktı

Backend'i repoya indirme çalışması sırasında, `signatures_bucket_rls_policies` migration'ının yorumunda fark edildi: bucket `public = true` olarak oluşturulmuştu.

**Etkisi:** muvafakatname imzaları — müşterinin gerçek el yazısı imzası, yani hem kişisel veri hem hukuki belge — `getPublicUrl` ile üretilen **kalıcı ve kimlik doğrulaması gerektirmeyen** adreslerden okunabiliyordu. Public bucket'ta RLS tamamen devre dışıdır; adresi ele geçiren herkes dosyaya erişebilirdi.

Aynı projede `tattoo-photos` bucket'ı doğru şekilde özel yapılmış ve 300 saniyelik imzalı URL'lerle okunuyordu; imzalar bu desenden atlanmış. Yani eksik olan bilgi değil, tutarlılıktı.

Ayrıca dün yazılan `public/privacy.html` "fotoğraflar ve imzalar herkese açık olmayan özel depolama alanlarında tutulur" diyordu — bu, düzeltmeden önce **imzalar için doğru değildi**. Politikanın yanlış olmaması için metin değil, davranış düzeltildi.

### Yapılanlar
- `ConsentFormRepository.getSignatureUrl(path)` eklendi; `tattoo-photos`'takiyle aynı 300 saniyelik `createSignedUrl` desenini kullanıyor.
- `consent_form_screen.dart` artık `getPublicUrl` yerine `FutureBuilder` + imzalı URL kullanıyor (projedeki fotoğraf gösterimiyle birebir aynı desen).
- Migration `make_signatures_bucket_private`: `storage.buckets.public = false`. Mevcut `signatures_select_authenticated` politikası `createSignedUrl` için yeterli olduğundan uygulama akışı bozulmuyor.

### Doğrulama
Her iki bucket de artık `public = false`; `flutter analyze` temiz; iOS derlemesi geçiyor.

### Kalan, daha küçük bir konu
Storage politikaları bucket düzeyinde: `authenticated` rolündeki herkes, **hangi stüdyoda olursa olsun**, yolu bilirse iki bucket'taki dosyaları okuyabilir. Yollar UUID tabanlı olduğu için tahmin edilebilir değil, ama çok kiracılı bir üründe doğru çözüm dosya yollarını stüdyo kimliğiyle öneklemek ve politikaları buna göre daraltmaktır. Depolanmış dosyaların taşınmasını gerektirdiği için ayrı bir iş olarak bırakıldı.

---

## 2026-09-09 — Tüm proje review'ü: bulgular ve düzeltmeler

MVP öncesi bütün proje gözden geçirildi (83 Dart dosyası / ~12.600 satır, veritabanı, RLS, Edge Function'lar, platform yapılandırmaları).

### Düzeltilen gerçek hatalar

**1. Çıkışta cihaz bildirim kaydı silinmiyordu.** Kullanıcı çıkış yaptıktan sonra `device_tokens` satırı duruyordu; cihaz, artık erişimi olmayan stüdyonun bildirimlerini almaya devam ediyordu. Stüdyodan ayrılan bir sanatçı için bu doğrudan bir gizlilik sorunu.

`PushNotificationService.unregisterDevice()` eklendi ve `AuthBloc`'un çıkış akışında `signOut()`'tan **önce** çağrılıyor — satır `user_id = auth.uid()` RLS kuralıyla korunduğu için oturum kapandıktan sonra silme sessizce hiçbir şey yapmazdı. Çıkış üç ekrandan tetiklendiği için (ayarlar, paywall, abonelik yeniden deneme) temizlik çağrı yerlerine değil bloc'a konuldu; ileride eklenecek dördüncü bir çıkış yolu aksi hâlde sessizce kaydı bırakırdı.

**2. Stüdyo değişince cihaz kaydı eskide kalıyordu.** `device_tokens.studio_id` kolonunun varsayılanı `current_studio_id()`, ama varsayılanlar yalnızca INSERT'te işler. `upsert(onConflict: 'token')` çakışmada UPDATE yapıyor ve `studio_id` gönderilmediği için kolon ilk oluşturulduğu stüdyoyu göstermeye devam ediyordu. Sonuç: başka bir stüdyoya geçen sanatçı eski stüdyonun bildirimlerini alır, kendi stüdyosununkini hiç almazdı.

`upsertToken` bilinçli olarak delete-then-insert'e çevrildi; silme RLS ile çağıranın kendi satırlarıyla sınırlı olduğu için başka bir hesabın kaydına dokunamaz, insert ise varsayılanı yeniden uygular.

**3. İki dilli uygulamada sabit İngilizce metin.** `calendar_screen.dart`'taki randevu menüsünde `Delete / Cancel` doğrudan gömülüydü; Türkçe kullanıcı burada İngilizce görüyordu. `appointmentDeleteOrCancel` anahtarı eklendi (TR/EN).

**4. `rls_auto_enable()` API rollerine açıktı.** `anon` ve `authenticated` bu `SECURITY DEFINER` işlevi REST üzerinden çağırabiliyordu. İşlev bir **event trigger** olduğu için PostgREST tarafından zaten çalıştırılamaz — yani sömürülebilir değildi — ama yetkinin durması için bir sebep de yoktu. `revoke execute` uygulandı ve `has_function_privilege` ile doğrulandı.

**5. 16 yabancı anahtar indekssizdi.** Performans denetçisinin işaretlediği tüm FK kolonlarına kapsayıcı indeks eklendi. Tamamen eklemeli, davranış değişikliği yok.

### İncelendi, sağlam bulundu (değişiklik yapılmadı)

- **`SECURITY DEFINER` işlevlerin tamamında yetki kontrolü var.** `invite_artist`, `remove_artist`, `update_artist_role` hem `owner` rolünü hem stüdyo eşleşmesini doğruluyor; `remove_artist` ayrıca kişinin kendini silmesini engelliyor; `anonymize_customer` müşterinin çağıranın stüdyosuna ait olduğunu kontrol ediyor. Yetki yükseltme yolu yok.
- **`handle_new_user`** iki yolu da doğru ele alıyor: davetli sanatçı kaydolduğunda mevcut `artists` satırına bağlanıyor (yeni stüdyo açılmıyor), yeni sahip kaydolduğunda stüdyo + owner satırı oluşturuluyor. Yani her testçi kesinlikle bir stüdyoya ve 14 günlük denemeye sahip oluyor.
- **`get-studio-info`** (kimlik doğrulamasız) yalnızca `name` seçip yalnızca onu döndürüyor; PII veya iç kimlik sızdırmıyor.
- **`create-booking-request`** honeypot + IP başına saatlik sınır + doğrulama içeriyor, IP asla ham saklanmıyor.
- **Abonelik kontrolü başarısız olursa** `SubscriptionCheckFailed` → yeniden deneme ekranı; çökme değil.
- **`booking_request_log`** RLS açık ama politikası yok — bu kasıtlı ve doğru: yalnızca service role yazıyor, kimse okumamalı, politikasız RLS "hepsini reddet" demek.
- **`artists_email_lower_idx`** denetçide "kullanılmamış" görünüyor ama `invite_artist`'teki büyük/küçük harf duyarsız yinelenen kontrolünü destekliyor; az davet yapıldığı için istatistiği boş. Silinmemeli.
- Kaynaktaki Supabase anahtarı **publishable** (public) anahtar; yayınlanmak üzere tasarlanmış, sorun değil.
- Boş `catch` blokları kasıtlı: geçersiz renk kodunda griye düşüş.

### Bilerek yapılmadı (kullanıcı uyurken dokunulmaması gerekenler)

- **`auth_rls_initplan`** — 5 politikada `auth.uid()`'nin `(select auth.uid())` ile sarılması. Yalnızca performans; mevcut ölçekte (tek stüdyo, küçük veri) ölçülebilir bir faydası yok. Üretimdeki RLS politikalarını gözetimsiz yeniden yazmak, mikro-optimizasyon için alınacak bir risk değil.
- **`artists` tablosunda çift permissive UPDATE politikası** (`artists_update_own` + `artists_update_owner`) — birleştirmek yetkilendirme mantığını değiştirir.
- **`pg_net` public şemada** — eklenti taşımak bağımlılıkları kırabilir.
- **Sızdırılmış parola koruması kapalı** — Supabase panelinden açılacak bir ayar (Auth → Password settings), kod tarafı değil.
- **Kalan cihaz-jetonu uç durumu:** oturum açıkça çıkış yapılmadan süresi dolarsa satır kalır; o cihazda başka bir kullanıcı giriş yaptığında RLS UPDATE'i engellediği için kayıt **sessizce** başarısız olur ve o kullanıcı push almaz. Sağlam çözüm, satırı devralan bir `register_device_token` SECURITY DEFINER RPC'si. Bugün çalışır hâle yeni getirdiğimiz bir özelliği gözetimsiz değiştirmemek için yapılmadı.

### Hâlâ açık (kullanıcı kararı/eylemi gerekiyor)

1. **Uygulama ikonu varsayılan Flutter logosu.** Testçinin ana ekranında mavi Flutter kuşu görünür. Tasarım kararı.
2. **Android release imzalama debug anahtarıyla yapılıyor** (`build.gradle.kts`'te `TODO`). Gerçek keystore parola gerektirdiği için kullanıcıda.
3. **Yasal sayfalardaki 23 yer tutucu** doldurulup sayfalar yayınlanmalı.
4. **Test yok** — `widget_test.dart` boş bir placeholder. Testçiye vermeyi engellemez ama gerçek bir eksik.
5. **Çökme raporlama yok.** Testçilerden gelen "açılmıyor" tarzı geri bildirimleri teşhis etmek zorlaşır.

### Doğrulama
`flutter analyze` temiz; iOS simülatör ve Android debug APK derlemeleri geçiyor.

---

## 2026-09-09 — MVP hazırlığı: uygulama adı, iOS privacy manifest, yasal sayfalar

Testçilere vermeden önceki eksiklerin taranmasıyla çıkan üç madde kapatıldı.

### Uygulama adı tutarsızdı
iOS'ta `Inkflow` (`CFBundleDisplayName`) ve `inkflow` (`CFBundleName`), Android'de `inkflow`. Üçü de **`InkFlow`** yapıldı. Derlenmiş pakette `CFBundleDisplayName = InkFlow` doğrulandı.

### iOS privacy manifest eklendi
`ios/Runner/PrivacyInfo.xcprivacy` yoktu; Apple bunu App Store Connect yüklemesinde arıyor. Eklendi ve **Xcode target'ının Resources fazına bağlandı** — bugün `GoogleService-Info.plist` ile yaşanan hatanın tekrarı olmasın diye derlenmiş `.app` içinde varlığı ayrıca doğrulandı (3094 bayt).

İçerik uygulamanın gerçek davranışını yansıtıyor: `NSPrivacyTracking = false`, izleme alanı yok, toplanan veri tipleri (e-posta, ad, telefon, fotoğraf, kullanıcı içeriği) yalnızca "App Functionality" amacıyla ve izleme için kullanılmıyor olarak işaretli. Required-reason API'leri olarak UserDefaults (`CA92.1`) ve FileTimestamp (`C617.1`) beyan edildi; eklentiler kendi manifest'lerini zaten taşıyor.

### Yasal sayfalar yazıldı
`paywall_screen.dart` sahte bir domaine link veriyordu (`https://inkflow.app/terms` — bu domain projeye ait değil) ve kodda `TODO` olarak duruyordu.

- `public/terms.html` ve `public/privacy.html` yazıldı; `booking.html` ile aynı desende (tek dosya, bağımlılıksız, TR/EN dil seçici, aynı koyu tema).
- İçerik uygulamanın gerçek işleyişine göre yazıldı, genel şablon metni değil: Supabase'in **AB (Frankfurt, eu-central-1)** bölgesi, özel bucket'lar ve dakikalarla sınırlı imzalı URL'ler, RLS, booking formunda IP'nin ham değil **SHA-256 özetinin** saklanması, uygulamadaki anonimleştirme/silme işlevi, ve kullanılan üçüncü taraflar (Supabase, Resend, FCM, RevenueCat, Apple/Google).
- **Veri sorumlusu / veri işleyen ayrımı** her iki metinde de açıkça yazıldı: müşteri verileri bakımından sorumlu stüdyonun kendisi, InkFlow işleyen. Bu, B2B bir üründe atlanırsa gerçek hukuki risk doğuran bir nokta.
- `terms.html` madde 3, Apple'ın otomatik yenilenen abonelikler için incelemede aradığı bilgileri içeriyor (dönem, otomatik yenileme, 24 saat kuralı, iptal yolu, iade politikasının mağazaya ait olması).
- Paywall'daki sabitler gerçek adreslere (`booking.inkflowpro.studio/terms.html` ve `/privacy.html`) çevrildi.

**Yayınlanmadı ve bilerek yayınlanmayacak.** Metinler taslak; şirket adı, adres, iletişim e-postası, abonelik fiyatı ve yetkili mahkeme köşeli parantezli yer tutucu olarak duruyor (toplam 23 adet). Sayfalar okunmadan ve bu alanlar doldurulmadan canlıya alınmamalı; yayın adımı `public/README.md`'de komutuyla birlikte yazılı. O yayına girene kadar paywall linkleri 404 verir — ama daha önce de çalışmıyorlardı, bir gerileme yok.

---

## 2026-09-09 — Şifre sıfırlama e-postası zenginleştirildi ve repoya alındı

Header'lar SPF / DKIM / DMARC üçünde de **PASS** gösterdi, yani kimlik doğrulama tarafında yapılacak bir şey kalmamıştı; mailin spam'e düşmesi itibar ve içerik kaynaklı. Buna göre şablon yeniden yazıldı.

- Şablonun kaynağı artık `docs/email-templates/reset-password.html` içinde. Daha önce yalnızca Supabase panelinde duruyordu — sürüm kontrolünde görünmeyen, bir makine değişiminde kaybolacak türden bir yapılandırmaydı. Dosyanın başındaki yorum hangi ekrana yapıştırılacağını ve kullanılan değişkenleri açıklıyor.
- İçerik dengesi: eski hali pratikte tek başına duran dev bir sayıydı; bu, spam filtrelerinin klasik sinyali. Yeni şablonda marka başlığı, isteğin ne olduğunun açıklaması, kodun tek kullanımlık ve kısa ömürlü olduğu notu, "siz istemediyseniz" bölümü ve alıcı adresi ({{ .Email }}) ile domain'i içeren bir footer var. Metin/sayı oranı artık normal bir transactional maile benziyor.
- Tablo düzeni ve satır içi CSS kullanıldı — e-posta istemcileri flexbox/grid desteklemiyor. Görsel eklenmedi: yeni bir domain için metin ağırlıklı sade mail daha iyi duruyor ve resim engelleme sorunları yaşanmıyor.
- Konu satırı önerisi `InkFlow — Şifre sıfırlama kodunuz`. Kod bilerek konuya konmadı; kilit ekranı bildiriminde görünmesin.
- `{{ .ConfirmationURL }}` kullanılmıyor (kod yöntemi seçildiği için) ve şablonda hiç link yok — booking domain'ine giden footer bağlantısı dışında.

Not: spam yerleşimi tek bir değişiklikle çözülmez. Sıradaki adım Google Postmaster Tools'a domain'i ekleyip gerçek itibar verisine bakmak; yeni bir domain'de bu haftalar içinde oturuyor.

---

## 2026-09-09 — Doğrulama kodu tek dokunuşla dolduruluyor + DMARC eklendi

- Kod alanına `AutofillHints.oneTimeCode` eklendi. iOS ve Android gelen koddaki rakamları tanıyıp klavyenin üstünde öneri olarak sunuyor; kullanıcı uygulamadan çıkıp maili okumak yerine tek dokunuşla dolduruyor. `AutofillGroup` sarmalı bilerek kullanılmadı — tek alanlı OTP için gerekmiyor ve tüm bloğun yeniden girintilenmesine yol açıyordu.
- Bu dosya bir ara `dart format` ile biçimlendirilmişti; **geri alındı**. Projenin geri kalanı dart-format'lı değil (kontrol edildi: `login_screen`, `register_screen`, `main.dart`, `push_notification_service` — hiçbiri format'lı değil), dolayısıyla tek dosyayı biçimlendirmek onu geri kalanından ayırıyor ve 9 satırlık bir değişikliği 238 satırlık bir diff'e çeviriyordu.

### Spam sorunu çözüldü: DMARC eksikmiş
İlk gerçek sıfırlama maili spam'e düştü. DNS kontrolünde DKIM (`resend._domainkey`) ve SPF/MX (`send.inkflowpro.studio`) yerindeydi ama **DMARC kaydı hiç yoktu**. Gmail ve Yahoo Şubat 2024'ten beri gönderen domain'de DMARC arıyor; kaydı olmayan domain'ler SPF/DKIM geçse bile spam'e düşüyor. `_dmarc.inkflowpro.studio` TXT → `v=DMARC1; p=none;` eklendi ve yayıldığı doğrulandı. Hizalama zaten doğru olduğu için (DKIM `inkflowpro.studio` adına imzalıyor, gönderen `no-reply@inkflowpro.studio`) DMARC "pass" veriyor. `p=none` izleme modu; birkaç hafta sonra `p=quarantine`'e sıkılaştırılabilir.

### Parola sıfırlama uçtan uca doğrulandı
Gerçek e-posta + kod + yeni şifre ile akış baştan sona çalıştı, şifre başarıyla değişti.

---

## 2026-09-09 — Parola sıfırlama: aynı şifre girilince kullanıcı dışarı atılıyordu

Gerçek e-postayla yapılan ilk tam denemede çıktı. Supabase auth log'u zinciri net gösterdi: `/verify` 200 (kod doğru), `PUT /user` 422 `same_password` ("New password should be different from the old password."), ardından `/logout` 204. Yani akışın kendisi çalışıyordu; kullanıcı yeni şifre olarak mevcut şifresini girmişti.

İki sorun vardı:
- `same_password` hata eşlemesinde yoktu, `unexpected`'a düşüyordu — kullanıcı "Beklenmeyen bir hata oluştu" görüyor, ne yapması gerektiğini anlamıyordu.
- Bu durumda `signOut` çağrılıyordu, dolayısıyla kullanıcı giriş ekranına atılıyor ve baştan yeni bir kod istemek zorunda kalıyordu.

Düzeltme: `AuthErrorCode.samePassword` eklendi ve bu durumda **oturum kapatılmıyor**. Gerekçe: kod doğrulanmış, oturum geçerli ve hesabın şifresi gerçekten kullanıcının yazdığı değer — yani kırık bir durum yok. Kullanıcı içeride kalıyor, sadece bir şeyin değişmediği bildiriliyor. `signOut` yalnızca gerçekten tutarsız durumlar için korundu.

Yan not: aynı denemede bir `otp_expired` de görüldü — art arda iki kez kod istenirse ilki geçersizleşiyor. Beklenen davranış, kod değişikliği gerektirmedi.

---

## 2026-09-09 — Parola sıfırlama: kod uzunluğu sabit varsayılmıştı

Supabase'in e-posta OTP uzunluğu bir **proje ayarı** (6-10 arası); bu projede 8'e ayarlıymış. Akış 6 hane varsayarak yazılmıştı: giriş alanı 6 karakterde kesiyor, doğrulayıcı `length != 6` arıyor, metinler de "6 haneli" diyordu. Gerçek e-postayla ilk denemede ortaya çıktı — gelen 8 haneli kod uygulamaya hiç girilemiyordu.

- Giriş alanı 10 karaktere kadar kabul ediyor, doğrulama 6-10 aralığına açıldı. Supabase'i 6'ya çekmek de bir çözümdü ama uygulamanın bir sunucu ayarına kırılgan olmaması tercih edildi.
- Metinlerden sabit "6 haneli" ifadesi kaldırıldı (TR + EN); `validationCodeInvalid` artık uzunluk saymak yerine "kodu e-postadaki haliyle girin" diyor.

---

## 2026-09-09 — Android'de ön plan bildirimi (flutter_local_notifications)

iOS'ta `setForegroundNotificationPresentationOptions` ile çözülen sorunun Android karşılığı kapatıldı. Android'de böyle bir anahtar yok: uygulama ön plandayken gelen mesaj doğrudan uygulamaya teslim ediliyor ve sistem bildirim çekmecesine hiç düşmüyor, dolayısıyla elle bir yerel bildirim çizmek gerekiyor.

- `flutter_local_notifications` ^22.3.0 eklendi. Bu sürümün API'si eski sürümlerden farklı: `initialize({required settings})` ve `show({required id, ...})` artık **adlandırılmış** parametre alıyor.
- `PushNotificationService`: Android'de yüksek öncelikli bir bildirim kanalı (`inkflow_high_importance`) oluşturuluyor ve `FirebaseMessaging.onMessage` dinlenip yerel bildirim gösteriliyor. iOS bu yolu kullanmıyor — orada bildirimi sistem kendisi çiziyor, ikisi birden çalışsa bildirim iki kez görünürdü.
- Kanal adı ve açıklaması Android sistem ayarlarında kullanıcıya göründüğü için sabit metin olarak gömülmedi; l10n'dan geliyor ve `main.dart`'taki çağrı yerinden parametre olarak veriliyor (2 yeni anahtar, TR + EN).
- **Yan bulgu — mevcut bir hata düzeltildi:** `initialize()` her girişte çağrılıyor ama `onTokenRefresh` dinleyicisini koşulsuz ekliyordu. Çıkış yapıp tekrar giren bir kullanıcıda dinleyiciler üst üste birikiyordu. `_listenersAttached` bayrağı eklendi; bu olmadan yeni `onMessage` dinleyicisi de aynı şekilde birikip her bildirimi iki kez gösterecekti.
- **AndroidManifest**: `com.google.firebase.messaging.default_notification_channel_id` meta-data'sı eklendi. Uygulama çalışmıyorken gelen bildirimler kanalı manifest'ten okuyor; bu satır olmadan düşük öncelikli varsayılan kanala düşüp sessiz kalırlardı.
- **Gradle**: `flutter_local_notifications` core library desugaring zorunlu kılıyor (`java.time` kullanıyor). `isCoreLibraryDesugaringEnabled = true` + `desugar_jdk_libs:2.1.4` eklendi — bunlar olmadan derleme `checkDebugAarMetadata` adımında kırılıyor.

### Test kapsamı
- `flutter analyze` temiz; Android debug APK ve iOS simülatör derlemeleri geçiyor.
- Android'de gerçek bildirim görüntüsü **denenmedi** — fiziksel Android cihaz gerekiyor.

### Parola sıfırlama: beklenen engel
Supabase **Free planda e-posta şablonları salt okunur** ("Set up custom SMTP to edit templates"). Yani `{{ .Token }}` eklenemiyor ve kod yöntemi şu an çalışamaz. Çözüm, zaten kurulu olan Resend'i custom SMTP olarak bağlamak (`smtp.resend.com:465`, kullanıcı adı `resend`, parola bir Resend API key'i, gönderen `no-reply@inkflowpro.studio`). Bu üretim için zaten gerekli: Supabase'in yerleşik e-posta servisi sıkı bir hız sınırına sahip ve üretim için önerilmiyor.

---

## 2026-09-09 — Android'de Firebase (FCM) devreye alındı

- Firebase'e Android app kaydedildi (package `studio.inkflowpro`, iOS ile aynı), `google-services.json` `android/app/` altına kondu. SHA-1 parmak izi istenmedi: yalnızca Google ile Giriş, Dynamic Links ve telefon doğrulaması için gerekli, FCM için değil.
- **Gerçek eksik:** `google-services.json` tek başına hiçbir şey yapmıyor — `com.google.gms.google-services` Gradle eklentisi projede **yoktu**. Eklenti olmadan dosya hiç okunmaz, Firebase Android'de başlatılamaz ve `main.dart`'taki try/catch yüzünden uygulama sessizce push'suz kalırdı. Bu, iOS'ta plist'in Xcode target'ına ekli olmaması sorununun birebir Android karşılığı.
- `settings.gradle.kts`'e eklenti tanımı (sürüm 4.4.2), `app/build.gradle.kts`'e uygulaması eklendi.
- `applicationId` artık gerçek bir değer olduğu için Flutter şablonundan kalan `TODO: Specify your own unique Application ID` yorumu kaldırıldı.

### Doğrulama
- `flutter build apk --debug` geçiyor.
- Eklentinin config'i gerçekten işlediği, ürettiği kaynaklardan doğrulandı — `build/app/generated/res/processDebugGoogleServices/values/values.xml`: `google_app_id = 1:1061911035565:android:4c84...`, `project_id = inkflowpro-f6e11`, `gcm_defaultSenderId = 1061911035565`.
- Android'de gerçek push teslimatı **denenmedi** — fiziksel bir Android cihaz gerekiyor. Ayrıca Android'de ön plan bildirimini göstermek `flutter_local_notifications` istiyor, o paket projede yok; iOS'taki `setForegroundNotificationPresentationOptions` düzeltmesinin Android karşılığı henüz yapılmadı.

### Not
`google-services.json` bir önceki commit'e (parola sıfırlama) `git add -A` yüzünden sehven dahil olmuştu; commit push edilmeden önce oradan çıkarılıp bu commit'e taşındı.

---

## 2026-09-09 — Parola sıfırlama akışı eklendi (e-posta ile 6 haneli kod)

Push testi sırasında ortaya çıkan eksik kapatıldı: uygulamada parola sıfırlama hiç yoktu — `lib/` altında ne `resetPasswordForEmail` çağrısı ne de "şifremi unuttum" bağlantısı vardı. Parolasını unutan bir kullanıcının uygulamaya girmesi imkânsızdı.

### Neden kod, neden link değil
İki yöntem değerlendirildi. E-postadaki linke tıklama (deep link) daha az adımlı ama iOS URL scheme + Android intent-filter + Supabase redirect allowlist yapılandırması ve cihazda ayrı test gerektiriyor. **6 haneli kod** yöntemi tamamen uygulama içinde kalıyor, iki platformda birebir aynı çalışıyor ve hiçbir platform yapılandırması istemiyor. Kullanıcı kararı: kod.

### Akış
Giriş ekranı → "Şifremi unuttum" → e-posta gir → kod e-postayla gelir → kod + yeni şifre → oturum açılmış olarak Ana Ekran.

### Değişiklikler
- **`auth_event.dart`**: `PasswordResetCodeRequested`, `PasswordResetSubmitted`.
- **`auth_state.dart`**: `PasswordResetCodeSent` state'i; `AuthErrorCode`'a `resetRequestFailed`, `resetCodeInvalid`, `resetFailed`.
- **`auth_bloc.dart`**: `resetPasswordForEmail` ile kod gönderimi; `verifyOTP(type: recovery)` + `updateUser(password:)` ile sıfırlama.
- **`forgot_password_screen.dart`** (yeni): tek ekranda iki adım; `_sentToEmail` doluysa form kod+şifre adımına geçiyor. Kod alanı yalnızca rakam kabul ediyor ve 6 haneyle sınırlı. Görsel dil giriş/kayıt ekranlarıyla aynı; `_GlassCard`/`_PrimaryButton` bu projedeki mevcut desene uyularak ekranın kendi private kopyaları olarak duruyor (üç ekranı refactor etmek bu işin kapsamı değildi).
- **`login_screen.dart`**: giriş düğmesinin altına "Şifremi unuttum" bağlantısı.
- **l10n**: 14 yeni anahtar, TR + EN.

### Dikkat edilen iki nokta
- **Yarım başarı durumu**: `verifyOTP` başarılı olduğu anda Supabase oturum açıyor. Ardından `updateUser` başarısız olursa kullanıcı **eski parolasıyla** giriş yapmış olurdu — kafa karıştırıcı bir yarı-başarı. Bu durumda `signOut` edilip hata gösteriliyor.
- **Hesap sızdırma**: `resetPasswordForEmail` bilinmeyen adresler için de başarı döndürüyor; akış bunu olduğu gibi bırakıyor, yani bir e-postanın kayıtlı olup olmadığı dışarıdan anlaşılmıyor.

### Gereken tek manuel adım
Supabase Dashboard → Authentication → Emails → **Reset Password** şablonuna `{{ .Token }}` eklenmeli. Varsayılan şablon yalnızca `{{ .ConfirmationURL }}` içeriyor; **şablon güncellenmeden kullanıcıya kod gitmez ve akış çalışmaz.**

### Test kapsamı
- `flutter analyze` temiz, iOS derlemesi geçiyor.
- Uçtan uca akış (gerçek e-posta + kod) henüz denenmedi — e-posta şablonu güncellendikten sonra yapılacak.

### Ayrıca
- Firebase'deki ölü app kayıtları (`com.example.inkflow`, `studio.inkflowpro.app`) kullanıcı tarafından silindi.

---

## 2026-09-09 — Push kurulumu uçtan uca doğrulandı + ön plan bildirimi düzeltmesi

Firebase/APNs/Vault kurulumu tamamlandı ve cihaza kurmadan önce imza zinciri kanıtlandı.

### Gerçek eksik: ön plandayken bildirim hiç görünmüyordu
- `PushNotificationService.initialize()` içinde `setForegroundNotificationPresentationOptions` çağrısı yoktu ve `onMessage` dinleyicisi de yok. iOS'ta bunun sonucu: uygulama **açıkken** gelen bildirim sessizce teslim edilir, ekranda hiçbir şey görünmez.
- Bu doğrudan birincil senaryoyu vuruyordu — stüdyo sahibi uygulama açıkken gelen randevu talebini fark edemezdi. Ayrıca test sırasında "push çalışmıyor" yanılgısının en yaygın sebebi budur.
- `alert/badge/sound: true` eklendi. Android'de ön plan bildirimi ayrıca `flutter_local_notifications` gerektiriyor (paket projede yok); Android zaten opsiyonel listede.

### Sunucu tarafı doğrulamaları
- Vault secret'ı `fcm_service_account_json` adıyla kayıtlı; **içeriği okunmadan** yalnızca biçim doğrulandı: geçerli JSON, `project_id = inkflowpro-f6e11` (Firebase projesiyle aynı), `type = service_account`, `private_key` `-----BEGIN PRIVATE KEY-----` ile başlıyor (satır sonları bozulmamış), PEM uzunluğu 1704.
- Edge Function'ın dayandığı iki şey yerinde: `get_vault_secret(secret_name text)` RPC'si mevcut, `device_tokens` tablosunda `studio_id` kolonu var.
- `device_tokens` boş — eski bundle ID'den kalan bayat token yok.

### iOS imza zinciri (cihaza kurmadan kanıtlandı)
`flutter build ios --debug` ile gerçek imzalı derleme alındı; imzalanan uygulamanın entitlements'ı:
- `application-identifier` = `4H5NGLGC23.studio.inkflowpro`
- `aps-environment` = `development`
- `com.apple.developer.team-identifier` = `4H5NGLGC23`

Gömülü provisioning profile da `aps-environment` taşıyor. Yani App ID'deki capability, `Runner.entitlements`, `CODE_SIGN_ENTITLEMENTS` bağı ve Xcode'un ürettiği profil birbiriyle tutarlı.

### Uçtan uca test — BAŞARILI (fiziksel iPhone, iOS 26.6.1)
Push bildirimi artık gerçekten çalışıyor; bu özellik 2026-07-05'ten beri doğrulanmayı bekliyordu.

- Uygulama fiziksel cihaza kuruldu, owner hesabıyla giriş yapıldı, bildirim izni verildi.
- `device_tokens`'a satır düştü: `platform=ios`, 142 karakterlik FCM token'ı, doğru `studio_id`.
- `create-booking-request` gerçek bir talep ile tetiklendi → `POST | 200`, 2952 ms, hata logu yok.
- **Bildirim cihaza ulaştı ve uygulama ön plandayken banner olarak göründü** — yukarıdaki `setForegroundNotificationPresentationOptions` düzeltmesinin doğrudan kanıtı; o satır olmasaydı hiçbir şey görünmeyecekti.
- Test amaçlı oluşturulan `appointment_requests` kaydı sonrasında silindi.

**iOS tuzağı (zaman kaybettirdi, not edilmeye değer):** Flutter'ın **debug** derlemesi fiziksel cihazda ana ekrandan bağımsız açılamaz — JIT kullanıyor, iOS ise JIT'e yalnızca debugger bağlıyken izin veriyor. `flutter run` ile kurulup debugger beklerken uygulama **beyaz ekranda** kalır ve bu bir uygulama hatası sanılır. Kablosuz bağlantıda LLDB'nin bağlanması ayrıca yavaş. Cihazda elle test için `--release` (veya `--profile`) kullanın.

### Kalan
1. [ ] (Opsiyonel) Android için `google-services.json` → `android/app/`.
2. [ ] Firebase'deki ölü app kayıtlarını sil (`com.example.inkflow`, `studio.inkflowpro.app`).
3. [ ] Uygulamada **parola sıfırlama akışı yok** — `lib/` altında `resetPasswordForEmail` çağrısı veya "şifremi unuttum" bağlantısı bulunmuyor. Test sırasında fark edildi; App Store'a çıkmadan önce eklenmeli (Supabase `resetPasswordForEmail` + deep-link).

---

## 2026-09-08 — Bundle ID düzeltmesi: `studio.inkflowpro.app` → `studio.inkflowpro`

Aynı gün içindeki ikinci bundle ID değişikliği. Sebep: Apple portalı `studio.inkflowpro.app` App ID'sini kaydetmeyi reddetti — *"An App ID with Identifier 'studio.inkflowpro.app' is not available"*. App ID'ler Apple'da tüm hesaplar arasında global olarak benzersiz; bu dize başkasında. Portalın onay ekranı benzersizliği **Register'a basılana kadar denetlemiyor**, o yüzden hata ancak son adımda ortaya çıktı (Xcode ise sadece "cannot be registered" diyip sebebi göstermiyordu).

- Yeni değer `studio.inkflowpro`: sahip olunan `inkflowpro.studio` alan adının birebir ters-DNS karşılığı. İki segment; Apple da Android de bunu kabul ediyor.
- iOS `project.pbxproj` (6 yer), Android `namespace`/`applicationId`, `MainActivity.kt` paketi; dosya `kotlin/studio/inkflowpro/` altına taşındı.
- App ID Apple portalında **elle** kaydedildi (Xcode'un otomatik kaydı portal hatası veriyordu) ve App ID üzerinde **Push Notifications** capability'si işaretlendi. Bu, Xcode'daki capability'den ayrı bir şey: biri portal tarafını, diğeri `Runner.entitlements` bağını açıyor.
- Xcode, `Runner.entitlements` dosyasını `CODE_SIGN_ENTITLEMENTS` ile Runner target'ının üç build config'ine bağladı. Bu bağ daha önce **yoktu**: dosya `ios/Runner/` içinde duruyordu ama projeye bağlı olmadığı için entitlement fiilen uygulanmıyordu.
- Firebase'de yeni bundle ID ile iOS app kaydedildi, yeni `GoogleService-Info.plist` alındı (`GOOGLE_APP_ID` → `...b9c747b...`). Konsolda artık iki ölü kayıt var: `com.example.inkflow` ve `studio.inkflowpro.app`.
- APNs Authentication Key (Key ID `PL7KL3KMPB`, Team ID `4H5NGLGC23`) yeni uygulamanın **development + production** slotlarının ikisine de yüklendi. Anahtar Sandbox & Production kapsamlı ve takım geneli olduğu için Apple tarafında yeniden üretilmesi gerekmedi. Firebase'in bu sürümü auth key için iki ayrı slot gösteriyor; aynı `.p8` ikisine de yükleniyor. `APNs Certificates` bölümü (eski `.p12` yöntemi) bilerek boş bırakıldı.

### Test kapsamı
- iOS simülatör derlemesi ✓, Android debug APK derlemesi ✓.
- `Runner.app` içinde `GoogleService-Info.plist` → `BUNDLE_ID` ile `Info.plist` → `CFBundleIdentifier` eşleşiyor (`studio.inkflowpro`).
- Dart kodu bu turda hiç değişmedi; önceki temiz `flutter analyze` sonucu geçerli.

### Kalan adımlar
1. [x] Xcode → Signing & Capabilities → entitlements bağı kuruldu (`CODE_SIGN_ENTITLEMENTS`). Sekmede imza hatası kalmadığı gözle teyit edilmeli.
2. [ ] Google Cloud Console (`inkflowpro-f6e11`) → IAM & Admin → Service Accounts → FCM için servis hesabı JSON key indir.
3. [ ] JSON'u Supabase Vault'a `fcm_service_account_json` adıyla **Dashboard üzerinden** kaydet — kimlik bilgisi, sohbete yapıştırılmayacak.
4. [ ] Fiziksel iPhone ile gerçek push testi (simülatör gerçek APNs push alamaz).
5. [ ] (Opsiyonel) Android için `google-services.json` → `android/app/`.
6. [ ] Firebase'deki ölü app kayıtlarını sil (`com.example.inkflow`, `studio.inkflowpro.app`).

---

## 2026-09-08 — Bundle ID gerçek değere taşındı + Firebase config'i Xcode target'ına bağlandı

Apple Developer Program aktifleştikten sonra, APNs adımlarına geçmeden önce yapılması gereken düzeltmeler.

### Bundle ID: `com.example.inkflow` → `studio.inkflowpro.app`
- `com.example` Apple'ın rezerve örnek alan adı (RFC 2606); App Store'a çıkacak bir uygulamada kullanılamaz ve App ID kaydında sorun çıkarır. Yeni değer, sahip olunan `inkflowpro.studio` alan adının ters-DNS karşılığı. Adım 1-7'yi bitirdikten sonra değiştirmek Firebase kurulumunu ve cihaz testini baştan yaptıracağı için **önce** bu yapıldı.
- iOS: `Runner.xcodeproj/project.pbxproj`, 6 yer (RunnerTests dahil).
- Android: `app/build.gradle.kts` (`namespace` + `applicationId`); `MainActivity.kt` paketi güncellendi ve dosya `kotlin/studio/inkflowpro/app/` altına taşındı.
- Firebase'de bu bundle ID ile **yeni** bir iOS app kaydedildi (nickname `InkFlowPro iOS`), yeni `GoogleService-Info.plist` indirildi — `GOOGLE_APP_ID` değişti (`...c5df29c...` → `...16d5405...`). Eski `com.example.inkflow` kaydı konsolda duruyor, uçtan uca doğrulama sonrası silinecek.
- macOS/Linux/Windows scaffold'larında `com.example` hâlâ duruyor; bu platformlar kullanılmadığı için bilinçli olarak dokunulmadı.

### Team ID: `BA9RRV978J` → `4H5NGLGC23`
- pbxproj'daki `DEVELOPMENT_TEAM` değeri ücretli üyelik öncesindeki kişisel takımdan kalmıştı. Membership sayfasındaki gerçek Team ID ile değiştirildi (3 yer). Aynı değer APNs anahtarı Firebase'e yüklenirken de kullanılacak.

### Gerçek bug: `GoogleService-Info.plist` Xcode projesine hiç eklenmemişti
- Dosya `ios/Runner/` içinde duruyordu ama `project.pbxproj`'da **hiçbir referansı yoktu**, dolayısıyla `Runner.app` bundle'ına kopyalanmıyordu (derlenmiş pakette Firebase SDK bundle'ları vardı, config dosyası yoktu).
- Sonucu sinsi olurdu: `Firebase.initializeApp()` config'i bulamayıp hata verecek, `main.dart`'taki try/catch bunu yutacak, push **sessizce** devre dışı kalacaktı. `.p8`, capability ve Vault secret'ı doğru kurulsa bile cihaza bildirim gelmeyecek, ortada görünür bir hata da olmayacaktı.
- Dosya `xcodeproj` kütüphanesiyle Runner target'ının Resources build phase'ine eklendi (elle pbxproj düzenlenmedi).

### Diğer (araç kaynaklı, commit'e dahil)
- `android/gradle.properties`: Flutter migrator'ın eklediği `android.builtInKotlin=false` + `android.newDsl=false`.
- `project.pbxproj`: Flutter'ın Xcode uyumluluk migrator'ı `objectVersion`'ı 60 → 54 yaptı.

### Test kapsamı
- `flutter analyze` temiz.
- iOS simülatör derlemesi ✓; Android debug APK derlemesi ✓ (Kotlin paket taşımasını doğruluyor).
- `Runner.app` içinde `GoogleService-Info.plist` var; içindeki `BUNDLE_ID`, `Info.plist`'teki `CFBundleIdentifier` ile birebir eşleşiyor (`studio.inkflowpro.app`).
- Push teslimatı hâlâ doğrulanmadı — aşağıdaki adımları ve fiziksel cihazı bekliyor.

### Kalan adımlar (2026-07-05 girdisindeki listenin güncel hali)
1. [ ] developer.apple.com → Keys → APNs Authentication Key (.p8) oluştur; **yalnızca bir kez indiriliyor**, Key ID'yi not et.
2. [ ] Firebase Console → Cloud Messaging → Apple app configuration → `.p8` + Key ID + Team ID `4H5NGLGC23` yükle.
3. [ ] Xcode → Runner target → Signing & Capabilities → **+Capability → Push Notifications** (`Runner.entitlements` hazır ama pbxproj'a bağlı değil; bağlamayı Xcode yapacak).
4. [ ] Google Cloud Console (`inkflowpro-f6e11`) → IAM & Admin → Service Accounts → FCM için servis hesabı JSON key indir.
5. [ ] JSON'u Supabase Vault'a `fcm_service_account_json` adıyla **Dashboard üzerinden** kaydet — kimlik bilgisi olduğu için sohbete yapıştırılmayacak.
6. [ ] Fiziksel iPhone ile gerçek push testi (simülatör gerçek APNs push alamaz).
7. [ ] (Opsiyonel) Android kullanılacaksa `google-services.json` → `android/app/`.
8. [ ] Uçtan uca doğrulama sonrası Firebase'deki eski `com.example.inkflow` app kaydını sil.

---

## 2026-07-05 — UI/UX cilalama paketi + Push bildirimi (Firebase+APNs)

Rakip/UI-UX analizinden çıkan bulguların tamamı + kullanıcının özellikle istediği push bildirimi (gerçek uzak push, Firebase+APNs).

### FAB çakışması (gerçek bir eksiklik giderildi)
- 4 ekranda (`calendar_screen.dart`, `customers_screen.dart`, `inventory_screen.dart`, `staff_screen.dart`) son liste kartı FAB'ın arkasında kalıyordu. Liste padding'i `EdgeInsets.all(16)` → `EdgeInsets.fromLTRB(16,16,16,96)` yapıldı.

### Randevu kartı sadeleştirme + detay sayfası
- Takvim'deki randevu kartı artık tek satır özet (durum+ödeme birleşik rozet, saat, müşteri adı, varsa küçük fotoğraf ikonu); dokununca tam detay (tüm rozetler, tam not, büyük fotoğraf) bir alt sayfada açılıyor. Hızlı işlemler (durum değiştir, ödeme al, sil...) menüsü kartta kaldı.

### Yeni Ana Ekran (Dashboard) — artık ilk sekme
- Bugünkü randevu sayısı, bu ayın cirosu, bekleyen talep sayısı — üç kart, aşağı çekince yenileniyor. Mevcut bloc'ların (Payments/Inbox) verisini yeniden kullanıyor, Takvim/Kasa'daki dönem seçimlerine dokunmuyor.
- Navigasyon yeniden sıralandı: Ana Ekran / Takvim / Müşteriler / Gelen Kutusu / Envanter / Personel / Kasa / Ayarlar. Telefonda ilk 4'ü sekme, gerisi "Diğer" sayfasında (bilinçli ödün, önceki oturumdaki 5-sekme kararıyla tutarlı).
- **Bulunan ve düzeltilen gerçek bug**: Dashboard'daki `Row(crossAxisAlignment: CrossAxisAlignment.stretch)` bir `ListView` içinde sonsuz yükseklik istiyordu (her karede layout hatası fırlatıyordu), bu da tüm gövdeyi görünmez bırakıyordu. `flutter analyze` bunu yakalayamadı — simülatörde `flutter run` ile canlı log izlenerek bulundu. `stretch` kaldırıldı.

### Envanter ve Personel'e arama
- Müşteriler ekranındaki arama deseniyle birebir aynı (AppBar'da TextField, bellekte client-side filtre). Kasa'ya bilinçli olarak eklenmedi (anlamlı serbest-metin alanı yok).

### Push bildirimi (Firebase Cloud Messaging v1, gerçek uzak push)
- **DB**: yeni `device_tokens` tablosu (kullanıcı başına, `token` unique — upsert ile yeniden yükleme/hesap değişiminde güncelleniyor), RLS: herkes yalnızca kendi satırlarını görebilir/yazabilir.
- **Edge Function** (`create-booking-request` v4): yeni booking talebi geldiğinde, stüdyonun kayıtlı cihazlarına FCM v1 push gönderiliyor. Google'ın eski server-key API'si kapandığı için FCM v1 + servis hesabı JWT akışı Deno'nun `crypto.subtle`'ı ile elle yazıldı (`fcm.ts`) — `npm:firebase-admin`'in Deno Edge Runtime uyumluluğu belirsiz olduğundan tercih edilmedi. Push adımı `try/catch` ile sarmalı: Vault secret'ı henüz girilmemişse veya gönderim başarısız olsa bile booking talebi kaydediliyor, hiçbir zaman ana işlemi bozmuyor.
- **Flutter**: `firebase_core`+`firebase_messaging` eklendi; `PushNotificationService` giriş yapınca izin isteyip FCM token'ı alıyor ve `device_tokens`'a upsert ediyor, token yenilenince tekrar upsert ediyor. `Firebase.initializeApp()` `main()`'de try/catch içinde — config dosyaları henüz eklenmediği için (kullanıcının kendi Firebase kurulumu bekleniyor) hata app'i çökertmiyor, push sessizce devre dışı kalıyor.
- **iOS**: `Runner.entitlements` (yeni, `aps-environment`), `Info.plist`'e `UIBackgroundModes: [remote-notification]`. **`IPHONEOS_DEPLOYMENT_TARGET` 13.0 → 15.0 yükseltildi** — Firebase'in SPM paketleri 15.0 altını desteklemiyor (build hatasıyla ortaya çıktı, kaçınılmaz bir sonuç).
- `analysis_options.yaml`'a `build/**` exclude eklendi — SPM, `firebase_messaging` paketinin kendi test/example klasörlerini `build/` altına çekiyor, bu da `mockito` gibi projede olmayan bağımlılıklar yüzünden 170 sahte analyzer hatası üretiyordu.

### Kullanıcının tamamlaması gereken adımlar (kod/altyapı tarafı burada bitiyor)
1. firebase.google.com/console → proje oluştur, iOS app ekle (bundle ID `Runner.xcodeproj`'daki ile birebir aynı olmalı) → `GoogleService-Info.plist` → `ios/Runner/`'a koy.
2. (Android kullanılacaksa) `google-services.json` → `android/app/`'e koy.
3. developer.apple.com → APNs Authentication Key (.p8) oluştur, Key ID + Team ID not et.
4. Firebase Console → Cloud Messaging → Apple app config → `.p8`+Key ID+Team ID yükle.
5. Xcode → Runner target → Signing & Capabilities → **+Capability** → Push Notifications + Background Modes (Remote notifications) — bu adım elle pbxproj düzenlemek yerine Xcode'dan yapılmalı (kırılgan olmasın diye bilerek koda dokunulmadı).
6. Google Cloud Console → IAM & Admin → Service Accounts → FCM için servis hesabı JSON key indir.
7. O JSON'u Supabase Vault'a `fcm_service_account_json` adıyla kaydet (Dashboard üzerinden veya SQL ile — içeriği hiçbir zaman transcript'e yazılmayacak).
8. Bundle ID/package name'in Xcode/Gradle ile Firebase'dekiyle birebir aynı olduğunu teyit et.
9. **Gerçek uçtan uca teslimat testi için fiziksel bir iOS cihaz gerekiyor** — simülatör gerçek APNs push alamaz.

### Test kapsamı
- `flutter analyze` her adımdan sonra temiz.
- Simülatörde gerçek ekran görüntüleriyle doğrulandı: FAB fix, nav sıralaması, Dashboard'ın gerçek veriyle dolu render'ı (bug bulunup düzeltildikten sonra).
- Push: DB migration + RLS `get_advisors` ile temiz; Edge Function deploy edildi (v4). **Gerçek push teslimatı kullanıcının Firebase/APNs kurulumunu tamamlamasını ve fiziksel cihazda test etmesini bekliyor** — henüz doğrulanmadı.

---

## 2026-07-05 — Dövme fotoğrafı özelliği + Inbox/Müşteri iyileştirmeleri

Full test koşumunda istenen üçlü: randevuya cihazdan/kameradan fotoğraf ekleme, public booking formundan fotoğraf yükleme, Inbox'ta talep detay görünümü. Sonrasında kullanıcı testinde çıkan ek isteklerle (booking formu zorunlu alanları, müşteri detay/rozet/sıralama, booking sayfası dil seçici) genişledi.

### DB
- `appointments.photo_path`, `appointment_requests.photo_path`, `customers.notes`/`photo_path`/`viewed_at` kolonları eklendi.
- Yeni **private** Storage bucket `tattoo-photos` + `authenticated` için 4 CRUD policy (signatures bucket'ındaki desenle aynı). Gösterimde her zaman kısa ömürlü (5 dk) signed URL kullanılıyor — hiçbir yerde public URL üretilmiyor (dövme fotoğrafı kişisel veri, guideline §3.2 ruhu).

### Booking formu (`public/booking.html`, canlı: booking.inkflowpro.studio)
- Ad, telefon, email, açıklama artık **zorunlu** (hem tarayıcıda hem `create-booking-request` Edge Function'ında doğrulanıyor); tarih ve fotoğraf isteğe bağlı kaldı.
- Fotoğraf alanı: seçilen görsel tarayıcıda canvas ile 1600px'e küçültülüp JPEG olarak base64 gönderiliyor (~200-500KB), Edge Function 4MB üst sınırla decode edip `tattoo-photos` bucket'ına yazıyor. Upload başarısız olsa bile talep fotoğrafsız kaydediliyor.
- **TR/EN dil seçici** eklendi (sağ üstte düğmeler, tercih tarayıcıda hatırlanıyor) — önceki "tarayıcı diline göre otomatik, seçenek yok" davranışı kaldırıldı. Zorunlu alan yıldızları artık tek bir `applyLanguage()` fonksiyonundan uygulanıyor, dil değişse de kaybolmuyor.

### Inbox → onay akışı (gerçek bir eksiklik giderildi)
- Önceden onay yalnızca müşteri kaydı oluşturuyordu, randevu asla oluşmuyordu ("takvimden elle planlayın" mesajı kolayca gözden kaçıyordu). Artık: **tercih edilen tarih varsa** o tarihe (öğlen 12:00) otomatik "Bekliyor" durumunda bir randevu da oluşturuluyor, talebin açıklaması nota ve fotoğrafı randevuya taşınıyor. Tarih yoksa yalnızca müşteri oluşuyor (rastgele tarih uydurmak yanlış olurdu) — ama bu durumda da açıklama+fotoğraf artık **müşteri kaydına** kopyalanıyor, kaybolmuyor.
- Talep kartına dokununca **detay sayfası**: tam açıklama (kartta 2 satırla kırpılıyor), tarih, iletişim, fotoğraf (tam ekran açılır), Onayla/Reddet.

### Müşteriler ekranı
- Kart dokunulabilir → **detay sayfası**: notlar (booking'den gelen açıklama) + fotoğraf + tam iletişim bilgisi.
- Yeni eklenen / talepten onaylanan müşterilerde `viewed_at IS NULL` olduğu sürece sağ üstte mor **YENİ** rozeti + hafif vurgulu çerçeve; detay ilk açıldığında DB'de damgalanıp kalkıyor (cihazlar arası tutarlı).
- Sağ üstte **sıralama menüsü**: İsim A→Z / Z→A / Önce en yeni / Önce en eski.

### Takvim
- Randevu formuna fotoğraf satırı (Fotoğraf Çek / Galeriden Seç), kartta küçük resim → tam ekran görüntüleme, kart menüsünde "Fotoğraf Ekle/Değiştir".
- `image_picker` bağımlılığı + iOS `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription` izin metinleri eklendi.

### Test kapsamı
- Edge Function fotoğraf yükleme yolu curl ile smoke-test edildi (Storage'da dosya + `photo_path` doğrulandı).
- Kullanıcı iki simülatörde (owner + sanatçı) uçtan uca test etti: randevu fotoğrafı ekleme/değiştirme, booking formundan fotoğraflı/tarihli ve tarihsiz talep, Inbox detay + onayın randevu/müşteri oluşturması, müşteri detay + YENİ rozeti + sıralama, booking formunun zorunlu alan doğrulaması ve dil seçici — hepsi onaylandı.

---

## 2026-07-05 — Full test koşumu düzeltmeleri (2 tur, kullanıcı doğrulamalı)

Faz 2 sonrası iki cihazlı (iPad owner + iPhone sanatçı) tam kapsamlı test koşumunda bulunan sorunlar, iki turda düzeltilip kullanıcı tarafından tekrar test edilerek doğrulandı.

### Kök neden 1: veri tazeleme mekanizmasının hiç olmaması
Bloc'lar açılışta bir kez yükleyip süresiz cache'liyordu; `IndexedStack` ekranları hep canlı tuttuğu için `initState` de tekrar çalışmıyordu. Belirtiler: yeni booking talepleri Inbox'a hiç düşmüyor, alınan ödeme/no-show Genel Bakış'a yansımıyor, çalışma saati değişiklikleri cihazlar arası görünmüyor, takvimdeki durum değişiklikleri diğer cihazda güncellenmiyordu. Çözüm iki katman:
- **Sekmeye girişte yenileme** (`home_screen.dart` `_onDestinationSelected`): Müşteriler/Inbox/Envanter/Personel/Kasa sekmesine her geçişte ilgili bloc yeniden yükleniyor (Takvim hariç — kendi ay bazlı yüklemesini yönetiyor, "şimdi"ye zorlamak kullanıcının gezdiği ayı bozardı).
- **Aşağı çekerek yenileme**: Inbox, Personel, Genel Bakış ve Takvim randevu listesi `RefreshIndicator` aldı (boş durumlar dahil kaydırılabilir).

### Kök neden 2: çift onay yarışı → mükerrer müşteri
İki cihaz aynı bekleyen talebi onaylayınca ikisi de müşteri kaydı oluşturuyordu (müşteri, talep sahiplenilmeden ÖNCE yaratılıyordu). Çözüm: `InboxRepository.claimRequest()` — `status='pending'` şartlı atomik compare-and-set UPDATE; kazanamayan cihaz hiçbir kayıt oluşturmadan "başka cihazda işlendi" mesajı gösterip listeyi sunucudan tazeliyor. Decline de aynı desene geçirildi.

### Diğer düzeltme ve eklemeler
- **Expired mürekkep uyarısı (REACH, roadmap'te eksik kalmıştı):** randevuya mürekkep bağlama sheet'inde SKT'si geçmiş mürekkepler kırmızı "SKT GEÇMİŞ" rozeti + kırmızı vurgularla gösteriliyor; seçilince uyarı snackbar'ı çıkıyor (engel değil uyarı — sanatçının geçerli bir sebebi olabilir). Sheet'teki hardcoded boş-durum metni de l10n'a alındı.
- **Ödeme rozeti:** randevu kartlarında tek rozet — Ödendi (tam ödeme) / Kaparo (yalnız depozito) / Ödenmedi. Randevu sorgusuna `payments(*)` join'i ve `AppointmentModel.payments` + `paymentStatus` getter'ı eklendi. Rozet satırı dar ekranda taşmasın diye `Wrap`'e çevrildi.
- **Uygulama içi dil seçici:** Settings → Dil artık Otomatik (cihaz dili) / Türkçe / English seçtiriyor. `LocaleCubit` (`shared_preferences`, ThemeCubit deseni) + `MaterialApp.locale` override; varsayılan davranış (cihaz dilini takip) korunuyor.
- **Telefonda alt menü 5 öğeye indirildi:** 7 sekme etiketleri kırpıyordu. İlk 4 sekme (Takvim/Müşteriler/Gelen Kutusu/Envanter) + "Diğer" — Personel/Kasa/Ayarlar bir bottom sheet'ten seçiliyor. Geniş ekrandaki `NavigationRail` tam listeyi korumaya devam ediyor.
- **Sheet ripple uyarıları:** form seçme, personel aksiyonları ve yeni "Diğer" sheet'lerine `Material(transparency)` sarmalayıcısı (guideline §6.9 — hata monitörünün koşum sırasında yakaladığı assertion).

### Bug olmayanlar (koşumda soruldu)
- "Too many requests": booking sayfasının bilinçli spam koruması (IP başına stüdyo başına saatte 3 talep). Test için log temizlendi.
- KVKK anonimleştirme: Müşteriler ekranındaki çöp kutusu ikonu — silme yerine KVKK onaylı kişisel veri anonimleştirmesi yapar (tasarım gereği).

### Ertelenen istekler (yeni özellik olarak planlanacak)
- Randevuya ve public booking formuna **dövme fotoğrafı ekleme** (cihazdan/kameradan; Storage + html upload gerektirir).
- Inbox'ta talep **detay görünümü** (tarih + açıklama + gelecekte fotoğraf) — fotoğraf özelliğiyle birlikte yapılacak.

---

## 2026-07-04 — Faz 2: Otomatik Aftercare (Faz 2 tamamlandı 🎉)

Roadmap madde 10: randevu "Tamamlandı" olarak işaretlendiğinde müşteriye otomatik bakım talimatları emaili. **Flutter değişikliği yok** — tamamen sunucu tarafı; mevcut Resend + pg_net/Vault desenleri yeniden kullanıldı.

### Mimari
- **Anlık DB trigger'ı** (cron taraması değil): `trg_appointment_completed_aftercare`, `AFTER UPDATE OF status` — koşul `NEW.status='completed' AND OLD.status IS DISTINCT FROM 'completed' AND NEW.aftercare_sent_at IS NULL`. pg_net asenkron kuyrukladığı için UPDATE'i bloklamaz; durum ileri-geri değiştirilse bile tekrar göndermez (canlıda test edildi: pending→completed ikinci turda HTTP çağrısı çıkmadı).
- `appointments.aftercare_sent_at` kolonu (grant'ler tablo düzeyinde olduğundan ek grant gerekmedi).
- Trigger fonksiyonu `notify_appointment_completed()` (SECURITY DEFINER, client EXECUTE'u tamamen kapalı) Edge Function'ı `x-cron-secret` header'ı Vault alt-sorgusuyla doldurarak çağırıyor — secret hiçbir yerde açığa çıkmıyor. Mevcut `cron_secret` yeniden kullanıldı (aynı güven alanı: DB-içi çağıran → Edge Function).
- **Yeni Edge Function `send-aftercare`** (`verify_jwt=false` + shared-secret, reminders deseni): randevu+müşteri+stüdyoyu çeker; completed değilse / zaten gönderilmişse / email yoksa sessizce `{sent:false, reason}` döner (trigger yarışlarına tolerans); iki dilli (TR/EN, `studios.currency`'den) 6 maddelik bakım talimatı emailini `no-reply@inkflowpro.studio`'dan gönderir; başarıda `aftercare_sent_at` yazar.

### Test kapsamı
- Canlı uçtan uca: geçici test müşterisi+randevusu ile `status='completed'` UPDATE → trigger → Edge Function → `{sent:true}` + email teslim + `aftercare_sent_at` doldu. Tekrar-göndermeme koruması doğrulandı. Test verisi temizlendi. Security advisors: yeni bulgu yok.
- İçerik şimdilik sabit genel dövme bakım talimatları; stüdyoya özel metin ileriki faza bırakıldı.

**Bu girdiyle Faz 2'nin 4 maddesi de (personel yönetimi, raporlama dashboard'u, şablonlu formlar, otomatik aftercare) tamamlanmış oldu.**

---

## 2026-07-04 — Faz 2: Şablonlu Formlar (form builder v1)

Roadmap madde 9. Kullanıcı kararları: **hazır şablon seti** (özel form tasarımcısı değil), her şablonda imza zorunlu. Dört gömülü şablon: Sağlık ve Kabul (intake — eski sabit form bu role evrildi), Veli/Vasi Onamı (guardian), Fotoğraf İzni (photo_release), Bakım Talimatları Onayı (aftercare). Bölge-uyum onayı (KVKK/GDPR/CCPA) her şablonda sabit bölüm.

### DB
- `add_form_type_to_consent_forms` migration'ı: `form_type varchar not null default 'intake'` + 4 değerli check constraint + `(appointment_id, form_type)` unique index (bir randevuya her şablondan en fazla bir form; duplicate insert canlıda test edilip reddedildiği doğrulandı). Mevcut 2 satır otomatik `intake` oldu — eski sabit form zaten sağlık/intake formuydu.
- Grant/policy değişikliği gerekmedi (tablo-düzeyi grant yeni kolonu kapsıyor).

### Mimari
- Yeni `lib/features/consent_forms/templates/form_templates.dart`: `ConsentFormType`/`ConsentFieldKind` enum'ları, alan tanımları, 4 şablonun içeriği. Alan türleri: statement (switch) + text (guardian adı/yakınlığı için). Opsiyonel alan desteği var — photo_release'teki "yüzüm görünebilir" bilinçli olarak opsiyonel (kayıtlı bir "hayır" hukuken anlamlı).
- **Geriye uyumluluk**: form_data düz anahtarlarla yazılıyor; intake'in alan id'leri eski sabit formun anahtarlarının aynısı (`isAdult`, `noBloodDisease`, ...) → migration öncesi satırlar veri dönüşümü olmadan, değişmeden görüntüleniyor.
- `consent_form_screen.dart` şablon-güdümlü renderer'a dönüştü: alan listesi şablondan geliyor, text controller'lar dinamik kurulup dispose ediliyor, AppBar başlığı şablon adı. Bölge onayı + imza + submit yapısı aynen.
- **Ölü kod silindi**: `fetchConsentFormByAppointment`/`LoadFormForAppointment`/`ConsentFormLoaded` hiçbir yerden çağrılmıyordu (tek gerçek veri yolu appointment join'i) — eski "randevu başına tek form" sözleşmesini kodlayan bu yol kaldırıldı. 5 artık-referanssız l10n anahtarı da temizlendi.
- İmza dosya adına form tipi eklendi (`signature_{appointmentId}_{formType}_{ts}`) — Storage'da şablon bazlı izlenebilirlik.

### Takvim UI
- Tek "Onam Formu" butonu yerine "Formlar {dolu}/4" chip'i; tıklanınca 4 şablonu Dolduruldu/Doldurulmadı rozetiyle listeleyen bottom sheet açılıyor, seçilen şablon form ekranına gidiyor (doluysa salt-okunur görüntüleme). Intake doldurulana kadar chip eski call-to-action vurgusunu koruyor.

### Test kapsamı
- `flutter analyze` sıfır uyarı; migration + duplicate-insert reddi canlı DB'de doğrulandı.
- Kullanıcı simülatör testi bekleniyor: eski randevunun formu intake olarak değişmeden açılmalı; taze randevuda 4 şablon doldurulup chip 1/4→4/4 ilerlemeli; guardian'ın text alanları ve photo_release'in opsiyonel toggle'ı denenmeli.

---

## 2026-07-04 — Faz 2: Raporlama Dashboard'u (Finance → Genel Bakış)

Roadmap madde 8: aylık gelir, randevu doluluk, no-show oranı, en çok kullanılan mürekkepler. Kullanıcı kararları: dashboard Finance sekmesinin içinde (Genel Bakış / Ödemeler alt görünümleri, uygulamanın ilk `SegmentedButton` kullanımı), grafikler `fl_chart` (^1.2.0, yeni bağımlılık), randevulara `completed` + `no_show` durumları eklendi.

### DB
- **Migration gerekmedi** — `appointments.status` kısıtsız varchar (canlı DB'de `pg_constraint` sorgusuyla doğrulandı), yeni durum değerleri doğrudan yazılabiliyor.

### Yeni randevu durumları
- Takvimdeki durum menüsüne "Tamamlandı" (tertiary renk) ve "Gelmedi" (mor ton) eklendi; rozet renk/metin eşlemeleri güncellendi. Mevcut `UpdateAppointmentStatus` yolu değişmeden persist ediyor. Bu durumlar hem no-show oranını besliyor hem de ileride otomatik aftercare (madde 10) için zemin.

### Raporlama mimarisi
- **Veri stratejisi:** `ReportsBloc` tek seferde son 6 tam ayın payments + (lean) appointments + artists verisini `Future.wait` ile çeker; dönem seçici (Bu Ay / Geçen Ay / Son 6 Ay) cache üzerinden anında yeniden hesaplar — ağ isteği tekrarı yok, SQL view/RPC yok (tek stüdyonun aylık hacmi için client-side yeterli, codebase stiliyle uyumlu).
- `AppointmentRepository.fetchAppointmentsLean()` eklendi: rapor için gereksiz olan customers/consent_forms join'lerini atlar, mürekkep join'ini korur.
- **Doluluk tanımı:** randevularda süre alanı olmadığı için (tek timestamp) saat bazlı kapasite hesaplanamıyor; doluluk = *aktif randevusu (confirmed/completed/no_show) olan gün ÷ dönemdeki açık gün*. Açık günler tüm sanatçıların `working_hours` birleşiminden türetiliyor (hiç tanımlı değilse tüm günler). Randevulara süre eklendiğinde kapasite bazlı ölçüme geçilebilir (kodda not).
- **No-show oranı** = no_show / (confirmed+completed+no_show); payda 0 ise "—".

### UI
- `finance_screen.dart` shell'e dönüştü (SegmentedButton + IndexedStack); mevcut gövde değişmeden `payments_view.dart`'a taşındı (bu sırada ödeme listesindeki yanlış boş-durum metni de düzeltildi — `noAppointmentsToday` yerine yeni `financeNoPayments`).
- Yeni `reports_overview_view.dart`: dönem seçici, gradient stat kartları (dönem cirosu / doluluk % / no-show %), 6 aylık ciro trendi `BarChart`'ı (dokunmatik tooltip'li), günlük randevu yoğunluğu `BarChart`'ı (Son 6 Ay'da aylık bucket), top-5 mürekkep listesi (hex renk noktası + kullanım sayısı). Tüm metinler l10n (EN+TR), tüm renkler theme-aware, Loading/Error/Empty durumları işleniyor.

### Test kapsamı
- `flutter analyze`: sıfır uyarı.
- Kullanıcı simülatör testi bekleniyor (kullanıcı talimatıyla commit onay beklenmeden atıldı): takvimde Tamamlandı/Gelmedi işaretleme, Genel Bakış cirosunun Ödemeler sekmesiyle eşleşmesi, dönem geçişinin spinner'sız olması, mürekkep bağlanınca Top Inks güncellenmesi.

---

## 2026-07-03 — Public booking sayfası canlıya alındı (booking.inkflowpro.studio)

Faz 1'den beri bekleyen deploy tamamlandı. `public/booking.html`, `inkflow-booking` adlı ayrı bir public GitHub reposunda (`index.html` olarak) GitHub Pages ile yayınlandı; özel alan adı `booking.inkflowpro.studio` (Squarespace DNS'te CNAME → `aliaydogdu000.github.io`), Enforce HTTPS açık. Sayfa hiçbir API anahtarı içermediği için public repoda durması güvenli.

- **Flutter:** `settings_screen.dart`'taki `_kBookingPageBaseUrl` placeholder'ı (`book.inkflow.app/booking.html`) gerçek adresle (`https://booking.inkflowpro.studio/`) değiştirildi — Settings'teki "Public Booking Link" artık paylaşılabilir gerçek bir link.
- **Docs:** `public/README.md` canlı deploy bilgisi + güncelleme prosedürüyle yenilendi (doğruluk kaynağı `public/booking.html`, değişiklikte `inkflow-booking` reposuna kopyalanır).
- **Test:** Canlı sayfa 200 dönüyor; formun kullandığı akış birebir aynı payload ile doğrulandı — `get-studio-info` stüdyo adını döndürdü, `create-booking-request` gerçek bir talep oluşturdu (`success:true`, uygulamanın Inbox'ına düştü).
- **Not:** İlk Pages deployment'ı GitHub Actions kuyruğunda ~20 dk takılı kaldı; boş bir commit ile taze run tetiklenerek çözüldü (bilinen GitHub aksaklığı, kod sorunu değil).

---

## 2026-07-03 — Faz 2: Personel Yönetimi (Staff Management)

Faz 2'nin ilk maddesi: sanatçı davet akışı, çalışma saatleri, takvimde sanatçı filtresi, owner/artist rol ayrımı. `artists` tablosu ve `appointments.artist_id` şemada zaten vardı ama hiçbir Flutter kodu bunlara dokunmuyordu — bu turda uçtan uca inşa edildi.

### Davet akışı (deep-link altyapısı olmadan)
Uygulamada URL scheme / Info.plist / AndroidManifest deep-link kurulumu hiç yok. Bunu şimdi kurmak yerine (kullanıcı kararı) basit bir yol seçildi: `invite_artist` RPC'si stüdyoya bekleyen (`user_id IS NULL`, `status='invited'`) bir `artists` satırı ekliyor, `invite-artist` Edge Function'ı (`verify_jwt=true`, çağıranın kendi JWT'sini forward ediyor — owner kontrolü RPC içinde, server-side) Resend üzerinden salt bilgilendirici bir email gönderiyor ("şu email ile kayıt ol"). Davetli kişi normal Register ekranından (hiç değişmeden) kaydolunca, yeniden yazılan `handle_new_user` tetikleyicisi email'i eşleştirip onu doğru stüdyoya otomatik bağlıyor — yeni stüdyo açmıyor. Normal (davetsiz) signup akışı regresyona uğramadı; her iki senaryo da canlı DB'de gerçek `auth.users` satırları eklenip silinerek test edildi.

### Bulunan ve düzeltilen güvenlik açığı
`artists_update_own` RLS policy'si yalnızca satır sahipliğini kontrol ediyordu (`user_id = auth.uid()`), hangi kolonların değişebileceğini kısıtlamıyordu — ve `authenticated` rolüne tablo genelinde (role, studio_id, user_id dahil) UPDATE grant'i açık durumdaydı. Yani herhangi bir sanatçı kendi `role` alanını `'owner'`'a çevirip kendini yükseltebilirdi. Column-level GRANT ile kapatıldı (`studios` tablosundaki aynı desen tekrarlandı): `authenticated` artık yalnızca `name`/`working_hours` kolonlarını UPDATE edebiliyor; `role`/`status`/`studio_id`/`user_id`/`email` yalnızca SECURITY DEFINER RPC'ler (`invite_artist`, `remove_artist`, `update_artist_role`) üzerinden değişebiliyor. Düzeltme canlı DB'de doğrulandı: owner kendi `role`'unu UPDATE etmeye çalışınca "permission denied" hatası alındı.

### DB
- `artists` tablosuna `email`, `status` ('invited'/'active'), `working_hours` (jsonb, haftalık tekrar eden basit program) kolonları eklendi.
- `current_user_role()` RPC'si (`current_studio_id()` ile aynı stil) — rol kontrolü için tek kaynak.
- `invite_artist` / `remove_artist` / `update_artist_role` SECURITY DEFINER RPC'leri, `anonymize_customer` stiliyle (studio-scoped, owner-only, yetkisizlikte exception).
- `handle_new_user()` tetikleyicisi davet-eşleştirme mantığıyla yeniden yazıldı (yukarıda detaylandırıldı).

### Edge Function
- `invite-artist` (yeni, `verify_jwt=true`) — çağıranın JWT'sini forward eden bir client ile `invite_artist` RPC'sini çağırıyor, başarılıysa `send-appointment-reminders`'daki Vault/Resend deseniyle bilingual (TR/EN) bir davet emaili gönderiyor.

### Flutter
- Yeni `lib/features/staff/` modülü: `ArtistModel`, `ArtistRepository`, `StaffBloc` (CustomerBloc ile aynı iskelet), `StaffScreen` (personel listesi, davet dialogu, çalışma saati editörü, rol değiştirme, kaldırma — hepsi owner-only, non-owner'a salt-okunur liste).
- `home_screen.dart`: yeni "Staff" tab'ı (herkese görünür), "Finance" tab'ı artık yalnızca owner'a görünür.
- `calendar_screen.dart`: randevu formuna opsiyonel "Assigned Artist" dropdown'ı, takvim gününün üstüne sanatçı bazlı `FilterChip` filtresi (2+ sanatçı varsa görünür).
- Rol-gating için ayrı bir Cubit icat edilmedi — `StaffBloc` zaten mevcut kullanıcının kendi `artists` satırını yüklüyor, `StaffLoaded.isOwner` tek kaynak.

### Kullanıcı testinde bulunan ve düzeltilen 4 sorun
1. **Owner başkasının çalışma saatini düzenleyemiyordu (RLS eksiği):** `artists_update_own` policy'si yalnızca `user_id = auth.uid()` satırlarını kapsıyordu; bekleyen davetlerin `user_id`'si NULL olduğu için owner'ın güncellemesi 0 satıra denk gelip `.single()` hata fırlatıyordu. Yeni `artists_owner_update_policy` migration'ı: owner kendi stüdyosundaki her satırı güncelleyebilir — kolom kısıtları (yalnızca name/working_hours) aynen yerinde, self-promotion kapısı açılmadı. Canlı DB'de owner-as-authenticated testiyle doğrulandı.
2. **Hesap değişiminde bayat veri (gerçek bir cross-account sızıntı):** Bloc'lar uygulama açılışında bir kez yükleniyor ve `_AppGate` üstünde yaşadıkları için logout/login'de yenilenmiyordu — davetli sanatçı hesabıyla girildiğinde önceki owner oturumunun verisi (yanlış `isOwner` → Finance sekmesi görünür, bayat "Bekliyor" rozeti, önceki stüdyonun müşteri listesi) ekranda kalıyordu. `_AppGate`'in auth listener'ına `Authenticated` olayında tüm ilgili bloc'ların (Staff/Customer/Appointment/Inbox/Inventory/Studio) yeniden yüklenmesi eklendi.
3. **Davet emaili sessizce gitmiyordu (Resend test kısıtı):** Domain doğrulanmadan Resend yalnızca hesap sahibinin kendi adresine gönderiyor; diğer adresler reddediliyordu ama UI "Davet gönderildi" diyordu. Çözüm iki katmanlı: (a) kullanıcı `inkflowpro.studio` domain'ini satın alıp Resend'de doğruladı (Squarespace DNS'e DKIM/SPF/MX kayıtları), her iki Edge Function'ın `FROM_ADDRESS`'i `no-reply@inkflowpro.studio` yapıldı; (b) Edge Function artık Resend hatasını logluyor ve `emailSent:false` dönüyor, UI bu durumda turuncu "Davet kaydedildi ama email iletilemedi" uyarısı gösteriyor (`StaffBloc.inviteEmailNotSent` marker + l10n).
4. **Çalışma saati özeti farklı saatli günlerde jenerik kalıyordu:** Özet artık aynı saatli günlerde "Pzt, Çar 10:00–19:00", karışık programlarda gün gün döküm ("Pzt 10:00–19:00 · Çar 09:00–18:00"), boşken "—" gösteriyor.

### Kullanıcı isteğiyle eklenen: herkes kendi saatini düzenleyebilir
Sunucu tarafı zaten izin veriyordu (`artists_update_own` + kolom kısıtları); UI hizalandı: sanatçılar artık kendi kartlarına dokunup yalnızca "Çalışma Saatlerini Düzenle" aksiyonunu görüyor — rol değiştirme/kaldırma owner-only kalmaya devam ediyor, başkalarının kartları sanatçılara salt-okunur.

### Test kapsamı
- `flutter analyze`: sıfır uyarı.
- `get_advisors(type: security)`: yeni RPC'lerin tek bulgusu `anonymize_customer`/`current_studio_id()`'de zaten kabul edilmiş "authenticated tarafından çağrılabilir SECURITY DEFINER" deseni (bilinçli, iç rol kontrolü asıl kapı) — aksiyon gerekmedi.
- `handle_new_user` regresyon testi: normal signup (yeni stüdyo + owner) ve davetli signup (mevcut stüdyoya bağlanma, yeni stüdyo YOK) önce canlı DB'de sentetik `auth.users` satırlarıyla, sonra kullanıcı tarafından gerçek cihaz akışıyla (davet emaili → Register ekranından kayıt → doğru stüdyoya otomatik bağlanma) uçtan uca doğrulandı.
- `invite_artist` owner/non-owner yetki kontrolü ve duplicate-email reddi canlı DB'de doğrulandı.
- Kullanıcı iPad simülatöründe iki hesapla (owner + davetli sanatçı) tam tur attı: davet, rozet geçişi, Finance'ın sanatçıya gizlenmesi, çalışma saati düzenleme (owner→başkası ve sanatçı→kendisi) — hepsi geçti.

### Notlar
- Resend domain'i artık `inkflowpro.studio` (doğrulandı, 2026-07-03). Sıradaki domain işleri: `public/booking.html`'i bu domain'e deploy etmek + `_kBookingPageBaseUrl` güncellemek, App Store için Terms/Privacy sayfalarını barındırmak (paywall_screen.dart TODO).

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

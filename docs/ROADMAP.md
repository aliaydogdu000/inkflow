# Yol haritası

Son güncelleme: 2026-09-24. Tetikleyen: `tattooappy.com` rakip analizi
(2026-09-23, bulgular en altta).

> ### ⛔ App Store yayını için tek açık bloker
> `booking.inkflowpro.studio/terms.html` ve `/privacy.html` **404 dönüyor**
> (2026-09-24'te doğrulandı). Uygulama otomatik yenilenen abonelik satıyor ve
> paywall ekranı bu iki bağlantıyı gösteriyor; çalışmadan gönderilen sürüm
> reddedilir. TestFlight testleri için engel değil.
>
> Sayfalar yazılmış hâlde `public/` içinde duruyor; eksik olan yedi hukuki
> değer (şirket adı, adres, e-posta, fiyat, yetkili mahkeme). Doldurma ve
> yayın tek komuta indirgendi: `public/publish-legal.sh` — ayrıntı
> `public/README.md`.

Bu dosya ne yapılacağını **ve neden o sırayla** yapılacağını tutar. Bir madde
öne alınıyorsa gerekçesi yazılır; ertelenen bir madde de gerekçesiyle ertelenir.

---

## Nerede duruyoruz

Çalışır ve doğrulanmış durumda: randevu takvimi, müşteri kayıtları, envanter
(son kullanma + lot), personel yönetimi (sahip/sanatçı rolleri, davet, çalışma
saatleri), gelir takibi (kapora/tam ödeme), muvafakatname + dijital imza,
public booking sayfası, push bildirimi, otomatik hatırlatma ve bakım talimatı
e-postaları, KVKK anonimleştirme, TR/EN, iOS TestFlight (1.0.0 build 1).

Analitik: no-show oranı, doluluk, yoğun günler, ciro trendi, en çok kullanılan
mürekkepler.

---

## Yönlendirici ilke

Rakibin henüz ürünü yok, bekleme listesi topluyor. **Tek gerçek avantajımız
zamanlama**, ve zamanlama avantajı bekleyerek korunmaz. Bu yüzden sıralama
"en büyük özellik" değil, "avantajı en hızlı nakde çeviren" mantığıyla kuruldu.

---

## Şimdi (bu hafta)

### 1. Testçilere çık
Ürün hazır, TestFlight hattı çalışıyor. Bekletmenin hiçbir getirisi yok; her
geçen hafta rakibin listesi büyüyor.

Önce kapatılması gerekenler:
- [ ] Yasal sayfalardaki 23 yer tutucuyu doldur ve `inkflow-booking` reposuna
      yayınla (`supabase/baseline/README.md` değil, `public/README.md`'deki komut)
- [ ] TestFlight → Internal Testing grubu, ilk 5-10 stüdyoyu davet et
- [ ] Geri bildirim için tek bir kanal belirle (WhatsApp grubu yeterli; form değil)

### 2. Çökme raporlama
Testçiden "açılmıyor" geri bildirimi geldiğinde elimizde hiçbir şey olmayacak.
Sentry ücretsiz katmanı yeterli, yarım gün.

---

## Sıradaki (2-4 hafta)

### 3. Gider takibi + sanatçı komisyonu
İkisi aynı işin parçası ve birlikte yapılmalı. Şu an yalnızca `payments` (gelir)
var; kârlılık gider olmadan hesaplanamaz ve dövme stüdyolarında sanatçılar
genelde komisyonla veya koltuk kirasıyla çalışır — bu sektörün temel muhasebe
kalemi, bizde hiç yok.

Kapsam: `expenses` tablosu (kategori, tutar, tarih, tekrarlayan mi), `artists`
üzerine komisyon oranı, Finans ekranına gider sekmesi ve sanatçı bazlı kâr
dağılımı. Raporlara net kâr eklenir.

Tahmin: 2-3 gün. Rakibin "ERP" iddiasındaki en büyük boşluğu bu kapatıyor.

### 4. Müşteri borç/alacak görünümü
`payment_type` ile kapora/tam ödeme ayrımı zaten var; eksik olan "bu müşteri şu
kadar borçlu" toplamı. Randevu tutarı ile ödenen toplam arasındaki fark.
Yeni tablo gerekmiyor, hesaplanan bir görünüm.

Tahmin: yarım gün.

### 5. Hizmet/fiyat kataloğu
"Hangi hizmet daha çok satıyor" analizi için önce hizmet tanımı gerekli.
Randevuya hizmet bağlanması, stüdyo bazlı fiyat listesi.

Tahmin: 1-2 gün. Aynı zamanda 3 ve 4'ü daha anlamlı kılıyor.

---

## Sonra

### 6. Instagram → booking akışı
**Ticari getirisi en yüksek madde, ama kademeli yapılmalı.** Türkiye'de dövme
randevularının büyük kısmı Instagram DM'den geliyor.

Tam entegrasyon (Instagram Graph API, mesaj okuma/yazma, iş hesabı bağlama)
haftalar sürer ve Meta uygulama incelemesi gerektirir. Önce ucuz adımlar:

- **6a.** Booking linkini paylaşmayı kolaylaştır: Ayarlar'da QR kod, "bio'ya
  kopyala" düğmesi, hazır story görseli. Yarım gün, entegrasyon gerektirmez.
- **6b.** Booking sayfasına gelen talebin kaynağını işaretle (`?src=instagram`),
  hangi kanalın çalıştığını ölç.
- **6c.** Ancak 6a/6b veriyle işe yaradığı görüldükten sonra gerçek entegrasyon.

### 7. Çift yönlü mesajlaşma — **kapsam dışı** (2026-09-24 kararı)
Bu maddenin yazılmamış bir önkoşulu vardı: müşterinin uygulaması yok. Ali
kararı verdi: **hiç olmayacak da.** inkflow stüdyolar ve sanatçılar için bir
araç; müşteri tarafında hiçbir yüzey hedeflenmiyor.

Bu, maddenin kendisini kapatıyor. Daha önce tartışılan üç seçenekten ikisi
(token'lı web sayfası, Resend inbound) müşteri tarafında bir yüzey
gerektirdiği için elendi. Üçüncüsü — stüdyo içi personel yazışması — ayrı
ve çok daha küçük bir madde; istenirse yeniden açılır, ama "çift yönlü
müşteri mesajlaşması" olarak değil.

Müşteriyle iletişim mevcut kanallarda kalıyor: booking sayfası talebi
getiriyor, Inbox'ta görünüyor, stüdyo telefon/WhatsApp/e-posta ile
dönüyor. Otomatik hatırlatma ve bakım talimatı e-postaları zaten tek yönlü
olarak çalışıyor ve bu akış için yeterli.

### 8. Çoklu şube — **bilerek en sona**
Rakip Pro/Enterprise paketlerini 2+ ve 5+ stüdyoya göre kurmuş. Bizim veri
modelimiz hesap başına tek stüdyo; RLS, `current_studio_id()` ve tüm
politikalar bu varsayıma dayanıyor. Değiştirmek şema, güvenlik ve UI'da geniş
bir iş.

Türkiye'de çok şubeli dövme stüdyosu sayısı az. Tek şubeli stüdyolarda pazar
payı almadan buraya yatırım yapmak erken.

---

## Açık kalan karar: müşteri silmeyi kim yapabilmeli?

2026-09-24'te RPC'ler denetlenirken çıktı. `anonymize_customer` yalnızca
"bu müşteri senin stüdyona mı ait" diye bakıyor, **sahiplik aramıyor** —
yani herhangi bir sanatçı herhangi bir müşterinin adını, telefonunu ve
e-postasını kalıcı olarak silebiliyor. Arayüzde de her müşteri kartında
çöp kutusu ikonu herkese görünüyor (onay diyaloğu var).

Bu bir hata değil, bir politika kararı — o yüzden değiştirmedim:

- **Böyle kalsın**: KVKK silme talebini karşılamak meşru bir personel
  işi, sanatçı kendi müşterisinin talebini karşılayabilmeli. `deletion_log`
  kimin sildiğini zaten kaydediyor, yani denetlenebilir.
- **Sahibe özel olsun**: geri alınamaz ve paylaşılan veriyi etkiliyor.
  Personel yönetiminde (rol, komisyon, çıkarma) zaten bu desen var:
  arayüz gizliyor + RPC reddediyor. Silme en az onlar kadar yıkıcı.

İkincisi tercih edilirse iş küçük: `anonymize_customer`'a
`current_user_role() = 'owner'` kontrolü, `customers_screen`'deki ikona
`if (isOwner)`.

---

## Pazarlama

**Rakibin bizden önde olduğu tek alan bu** ve ürünle hiç ilgisi yok. Onların
cilalı bir açılış sayfası var ve e-posta topluyorlar; bizim
`booking.inkflowpro.studio` dışında hiçbir tanıtım yüzeyimiz yok.

### P1. Açılış sayfası + bekleme listesi — **yazıldı, yayınlanmadı** (2026-09-24)
`public/index.html` hazır: tanıtım + bekleme listesi formu, TR/EN, `?src=`
kanal etiketi. Arkasında `waitlist_signups` tablosu ve `join-waitlist` Edge
Function'ı var; ikisi de prod'a alındı ve uçtan uca test edildi (honeypot,
IP başına saatte 5 istek sınırı, mükerrer kayıt sızdırmayan yanıt).

Sayfada bilerek uydurma sayı/puan/yorum yok — rakip bunu yapıyor ve kendi
sitesinde çelişen rakamlar var. Bizim ayırt edici tarafımız çalışan bir
ürünümüzün olması; sayfa "kapalı beta" diyor.

**Kalan iş Ali'de**: `inkflowpro.studio` kökünün nereye bakacağına karar
vermek ve yayınlamak. Alt bilgide `terms.html`/`privacy.html` bağlantıları
var, o yüzden üçü birlikte yayınlanmalı (ayrıntı: `public/README.md`).

O iki yasal sayfa zaten App Store için bekliyor (yukarıdaki blokere bakın),
yani aynı yayın adımı iki işi birden kapatıyor.

### P2. Booking sayfasını büyüme kanalına çevir (Şimdi, neredeyse bedava)
Bu **zaten sahip olduğumuz** en değerli kanal ve kullanmıyoruz. Her stüdyo kendi
booking linkini Instagram bio'suna koyuyor; o sayfayı gören her müşteri
potansiyel bir kanal. Sayfanın altına ölçülü bir "InkFlow ile hazırlandı" bağı
koymak organik edinim döngüsü kurar.

Tahmin: 1 saat. Getiri/emek oranı listedeki en iyisi.

### P3. Sosyal kanıt (Sıradaki)
Rakip "50+ stüdyo test ediyor" ve "4.9 puan" diyor — kendi sitesinde çelişen
rakamlar olduğu için muhtemelen uydurma, ama iddia etmiş olmanın kendisi
işe yarıyor. İlk 5-10 gerçek testçiden isim ve kısa yorum toplayın; gerçek
olanı daha güçlü.

### P4. App Store listelemesi (Sıradaki)
Ekran görüntüleri, açıklama, anahtar kelimeler. "dövme stüdyo yönetimi",
"randevu takip", "tattoo studio" aramaları. Şu an TestFlight'ta olduğumuz için
zorunlu değil ama yayına çıkarken hazır olmalı.

### P5. Fiyatlandırma kararı (Sıradaki)
Rakip fiyat açıklamadı — "yakında" diyor. Bu bir fırsat: pazarı biz
çıpalayabiliriz. Abonelik altyapısı (RevenueCat + Supabase) hazır, eksik olan
yalnızca karar ve `terms.html`'deki `[FİYAT VE DÖNEM]` yer tutucusu.

Not: RevenueCat anahtarları hâlâ girilmedi; girilene kadar tüm kullanıcılar
14 günlük denemeyle çalışıyor. Testçi aşamasında bu **isteneni yapıyor**,
ücretli yayına geçerken kapatılmalı.

### P6. İçerik (Sonra)
Bakım talimatı e-postaları zaten `no-reply@inkflowpro.studio` üzerinden gidiyor
ve müşterinin gördüğü bir marka teması. Aynı içerik blog/Instagram için
yeniden kullanılabilir.

---

## Rakip güncellemesi — 2026-10-08

**tattooappy.com artık bir ürün.** Aşağıdaki 23 Eylül notu eskidi: uygulama
App Store'da (id6778047372, v1.7.1, 7 Ekim; 5 puan / 5 oy) ve Google Play'de,
yayıncı Nuri Çetin ("Bir Aveny işi"). Site baştan yazılmış; şablon artıkları
gitmiş. Vaat ettiklerinin çoğunu teslim etmiş görünüyorlar:

- Fiyat açıklandı, KDV dahil aylık: Artist ₺990 (1 kullanıcı), Studio Basic
  ₺1.390 (6), Studio Plus ₺1.890 (12, "en çok seçilen"), Studio Pro ₺2.190
  (2 şube, 25), Studio Ultra ₺2.990 (4 şube, 50). Yıllıkta 2 ay bedava.
  7 gün ücretsiz deneme. **P5'teki "pazarı biz çıpalarız" fırsatı kapandı;**
  artık referans fiyat var.
- SMS hatırlatma (24 ve 2 saat kala) her planda ücretsiz — pazarlamanın
  merkezinde.
- Hakediş: sabit / primli / komisyonlu, ödenen-bekleyen ayrı; hakediş
  hesaplayıcı aracı.
- Sanatçıdan patrona **değişiklik talebi** akışı (saat/ücret değişikliğini
  patron onaylıyor), tamamlanan seans bildirimi.
- Referans görselden **transfer/stencil üretimi** (yapay zekâ, kredili).
- Müşteri onay formu (sağlık beyanı, tasarım/kalıcılık, fotoğraf izni),
  parmakla imza. Tek form, bölge uyumu belirtilmemiş.
- Çoklu şube, gün/hafta/ay filtreli genel bakış, ürün satışı cirosu.

Hâlâ listelerinde olmayanlar: müşteriye dönük **public randevu sayfası**
(indir-kullan modeli; randevu stüdyo içinden giriliyor), envanter/mürekkep
lot ve SKT, KVKK/GDPR bölge uyumu, anonimleştirme, aftercare e-postası,
İngilizce arayüz (mağaza metni İngilizce ama ürün Türkçe).

**Mia Porfiria Studio** (id6806224229, v1.1.1, 15 Eyl): Aydın'daki Mia
Porfiria Ink stüdyosunun (3 sanatçı, piercing + lazer silme + franchise)
kendi iç aracı; ücretsiz, davetle giriş. Onlarda olup bizde olmayanlar:
hakediş hesabı + ödenmemiş bakiye, gün sonu kapanışı ve nakit/POS/havale
mutabakatı, bölünmüş ödeme, stok adedi + min. stok + sarf reçetesi, randevu
süresi + çakışma engeli, piercing/silme/kına işlem tipleri, CSV, değişmez
denetim izi. Bizde olup onlarda olmayanlar: booking linki + Inbox, onam
şablonları, KVKK/GDPR/CCPA, SaaS (deneme + abonelik), TR/EN, açık tema.

**Ne değişiyor:** iki rakip de aynı şeyi söylüyor — Türk stüdyo sahibinin
günlük sorusu "kim ne kazandı". **Hakediş hesabı ve havale/bölünmüş ödeme
Faz 3'ün (loyalty, kupon, gift card) önüne alınmalı.** 1 saat önce ikinci
hatırlatma ucuz (cron saatlik). Randevu süresi + çakışma uyarısı orta.
Stencil üretimi ve piercing modülleri peşine düşülmez.

### Rakiplerden çıkan iş sırası (2026-10-08'de başlandı)

Sıra "kim ne kazandı" sorusuna en kısa yoldan cevap verecek şekilde kuruldu;
her madde bir öncekinin verisini kullanıyor.

1. [x] **Havale/EFT + bölünmüş ödeme + yönteme göre özet.** Ödeme Al
   diyaloğunda tek tahsilat birden fazla yönteme bölünebiliyor (her parça
   ayrı `payments` satırı, tek insert); Kasa → Ödemeler'de bu ayın
   nakit / kart / havale toplamı. Şema değişmedi: `payment_method` zaten
   serbest metin, yeni değer `bank_transfer`.
2. [x] **Hakediş hesabı** (kod + dev DB; **prod migration bekliyor**).
   Kasa → Hakediş: ay seçici, sanatçı başına tahsilat / hakediş / ödenen,
   tüm zamanların bekleyen bakiyesi, ödeme kaydı ve geçmişi. Kararlar
   (Ali, 2026-10-08): `commission_rate` sanatçının payı; matrah tahsil
   edilen ödeme. Sanatçı ve oran ödeme anında `payments` satırına
   yazılıyor (tetikleyici), oran değişikliği geçmişi kaydırmıyor.
   Migration: `20261008120000_artist_payouts.sql`. Özet'te Net kartı:
   ciro − gider − hakediş ödemesi (nakit esası).
3. [x] **1 saat önce ikinci hatırlatma** (kod; **prod migration + fonksiyon
   deploy'u bekliyor**, sıra: önce migration). `send-appointment-reminders`
   iki pencereye bakıyor (23–25 saat ve 30–90 dk), her birinin kendi
   damgası var; randevu saati değişince ikisi de sıfırlanıyor. Yan bulgu
   düzeltildi: e-postadaki saat UTC yazılıyordu (TR'de 3 saat erken).
4. [x] **Randevu süresi + çakışma uyarısı** (kod + dev DB; **prod migration
   bekliyor**). Formda süre seçici (hizmetin süresi otomatik dolar, elle
   seçileni ezmez); kartta ve detayda bitiş saati; aynı sanatçının çakışan
   randevusunda "Yine de kaydet" uyarısı. Süresi bilinmeyen randevu
   çakışmada 1 saat sayılıyor. Kayıtlı randevuda menüden "Süreyi değiştir"
   (aynı çakışma uyarısıyla).
5. [x] **Gün sonu kapanışı** (kod + dev DB; **prod migration bekliyor**).
   Kasa → Ödemeler'de "Gün sonu" kartı: günün kayıtlı nakit / kart /
   havale toplamları ile sayılanlar, canlı fark, not; kapanış kaydı ve
   geçmişi, yanlış kapanış silinip gün yeniden kapatılabilir. Sistem
   toplamları kapanış anında saklanıyor. Migration:
   `20261008150000_day_closings.sql`.

**Prod'a çıktı (2026-10-08 gece):** dört migration (`20261008120000` →
`…150000`) prod SQL Editor'den tek transaction'la uygulandı ve
`schema_migrations`'a yazıldı; `send-appointment-reminders` deploy edildi;
TestFlight 1.0.0 (12). Açık: prod geçmişinde yerelde karşılığı olmayan
`20260924020233` kaydı `supabase db push`'u tıkıyor (repair/pull
çalıştırılmamalı, bkz. RELEASE.md).

### Kalan rakip farkları — iş sırası (2026-10-09, Ali)

İlk beş madde bittikten sonra rakiplerde olup bizde olmayanlardan çıkan
ikinci liste. Sıra Ali'nin kararı.

1. [x] **Randevu düzenleme / erteleme** — kart menüsünde "Randevuyu
   düzenle": ekleme formu dolu açılır; tarih, saat, sanatçı, müşteri,
   hizmet, süre, tutar, not. Çakışma uyarısı aynı; saat değişince
   hatırlatmalar DB'de sıfırlanır. DB değişikliği yok.
2. [x] **Stok adedi + minimum stok uyarısı** (kod + dev DB; prod migration
   bekliyor). Envantere kategori (mürekkep / sarf malzeme), adet ve uyarı
   adedi; kartta −/+, "Azaldı"/"Tükendi", "Azalan (n)" filtresi. Sarf
   malzemede lot/SKT isteğe bağlı; randevuya yalnız mürekkep bağlanır.
   Migration: `20261009100000_inventory_stock.sql`. Sarf reçetesi:
   hizmete malzeme + adet; randevu tamamlanınca stoktan düşer, geri
   alınınca iade (`20261009190000_service_supplies.sql`).
3. [x] **CSV dışa aktarma** — Kasa üst çubuğunda "Dışa aktar": ay seçilir,
   ödemeler / giderler / hakediş sistem paylaşım sayfasıyla CSV olarak
   gönderilir. TR'de `;` + virgüllü ondalık + BOM (Türkçe Excel). DB yok.
4. [x] **Hakediş tipleri: sabit / sabit + prim / komisyon** (kod + dev DB;
   prod migration bekliyor). Personel → "Hakediş ayarı"; tip oran ve
   aylık sabitten çıkıyor. Sabit her ayın başında tam ay yazılır, geçmişi
   `artist_salaries`'te. Migration: `20261009110000_artist_salaries.sql`.
5. [x] **Değişiklik talebi akışı** (kod + dev DB; prod migration bekliyor).
   Stüdyo ayarı, varsayılan açık (Personel ekranında). Açıkken sahip
   olmayan personelin tarih/saat, süre ve ücret değişikliği talebe döner
   (sunucuda tetikleyiciyle de zorlanır); Talepler ekranında sahip onaylar
   ya da reddeder, talep eden geri çekebilir. Takvim kartında "Onay
   bekliyor". Migration: `20261009120000_appointment_change_requests.sql`.
   Anlık bildirim: yeni talep sahiplere, karar talebi açana push
   (`notify-change-request`, `20261009170000_change_request_push.sql`).
6. [x] **Değişmez denetim izi** (kod + dev DB; prod migration bekliyor).
   Ödeme, gider, hakediş ödemesi ve gün sonu tablolarında her ekleme /
   değişiklik / silme tetikleyiciyle `audit_log`'a; API'den yazılamaz,
   yalnız sahip okur. Kasa → "Kayıt geçmişi"; ödeme kartında silme.
   Migration: `20261009130000_audit_log.sql`.
7. [x] **Ürün satışı** (kod + dev DB; prod migration bekliyor). Envanterde
   "Satış ürünü" kategorisi + satış fiyatı; Envanter kartında ve Kasa →
   Ödemeler'de "Ürün sat". Satış bir ödeme satırı (randevusuz, hakedişe
   girmez); stok tetikleyiciyle düşer, silinince geri gelir. Özet'te
   ürün cirosu, CSV'de "Ürün" sütunu. Migration:
   `20261009140000_product_sales.sql`.
8. [x] **Saat bloklu gün görünümü** — takvimde seçili gün için liste ↔
   saat çizelgesi düğmesi; süreye göre bloklar, çakışanlar yan yana,
   bugünse şimdiki saat çizgisi, bloğa dokununca detay. DB yok.
9. [x] **Piercing ve dövme silme** (kod + dev DB; prod migration +
   `send-aftercare` deploy'u bekliyor, sıra: önce migration). Randevuya
   işlem tipi (Dövme / Piercing / Dövme silme) ve tipe özgü bilgiler
   (bölge, takı; seans x/y, lazer ayarı); kartta özet; tipe göre onam
   şablonları (iki yeni: Piercing, Lazer Silme); hizmete tip atanınca
   randevuya gelir; bakım e-postası tipe göre. Migration:
   `20261009150000_procedures.sql`.
10. [x] **Çoklu şube v1** (kod + dev DB; prod migration bekliyor).
   Ayarlar → Şubeler (ekle, düzenle, pasife al; yalnız sahip yazar).
   İki ya da daha fazla aktif şubede: randevuda şube alanı, takvimde şube
   filtresi, kartta şube adı, ürün satışında şube; ödeme şubesi randevudan
   tetikleyiciyle gelir; Kasa'da şube seçici Özet ve Ödemeler'i süzer
   (şube seçiliyken Net gizli). Tek şubeli stüdyoda hiçbir şey değişmez.
   Migration: `20261009160000_locations.sql`.
   **v2:** giderler şubeye yazılır (şube Net'i = şube cirosu − şube
   giderleri; ortaklar ve hakediş hariç), gün sonu şube başına, hakediş
   kartında şube kırılımı, personele ana şube (randevuda varsayılan),
   CSV'de şube sütunu. Migration: `20261009180000_locations_v2.sql`.

**Ertelendi (2026-10-09, Ali): SMS ve WhatsApp hatırlatma.** Şimdilik
e-posta hatırlatmaları yeterli; SMS daha sonra yeniden değerlendirilecek.
Açıldığında bilinenler: SMS için mesaj başı maliyet, onaylı gönderici adı,
İYS ve maliyetin planlara yansıması. WhatsApp için Meta Business
doğrulaması, ayrı numara, onaylı şablonlar ve müşteri izni gerekiyor; tek
InkFlow numarası modeli 1-2 günlük kod, stüdyo başına numara ise Tech
Provider süreci (haftalar).

## Rakip anlık görüntüsü — tattooappy.com (2026-09-23)

**Ürün yok.** Tek eylem bekleme listesi; giriş, uygulama, App Store/Play
bağlantısı yok. Fiyatlandırma "yakında", üç paketin de fiyatı ₺0.

Olgunluk sinyalleri zayıf: sitede değiştirilmemiş şablon artıkları var
(`hello@startus.com`, `hello@prismo.com`, bekleme sayfasında şablonun kendi ürün
adı "Wait"), sosyal medya linkleri profil değil sitelerin ana sayfaları, footer'da
SSS ve Referanslar linkli ama o bölümler sayfada yok. Kullanıcı sayısı kendi
içinde çelişiyor: ana sayfa "30+ beta", bekleme sayfası "300k Users".

Vaat ettikleri (teslim edilmiş değil): randevu takvimi, sanatçı yönetimi +
komisyon, müşteri takibi + borç/alacak, gelir-gider muhasebesi, mesajlaşma,
performans raporlama, çoklu şube, WhatsApp & Instagram entegrasyonu, anlık
bildirim, "mobil uyum" (native uygulama değil, responsive web).

Listelerinde **hiç geçmeyenler**: muvafakatname ve imza, envanter/mürekkep
takibi, müşteriye dönük booking sayfası, KVKK. Gizlilik politikaları jenerik bir
SaaS şablonu — şirket adı, adres ve KVKK atfı yok; Türkiye pazarına satış yapan
bir ürün için açık.

**Nasıl okumalı:** özellik listeleri bir vaat, rekabet kıyası değil. Ama birinin
pazar araştırmasının sonucu olarak yol haritası girdisi sayılır — gider,
komisyon ve Instagram maddeleri buradan geldi.

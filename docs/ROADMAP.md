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

### 7. Çift yönlü mesajlaşma — **karar gerekiyor, başlanmadı**
Bu maddenin yazılmamış bir önkoşulu var: **müşterinin uygulaması yok.** Çift
yönlü yazışma için müşteri tarafında bir yüzey gerekiyor ve seçenekler
birbirinden çok farklı işler:

- **(a) Token'lı web sayfası** — `booking.html` ile aynı mantık; müşteriye
  e-postayla tahmin edilemez bir link gidiyor, oradan yazıyor. Mevcut
  mimariye en yakın olanı: statik sayfa + Edge Function + service_role.
- **(b) E-posta üzerinden yanıtlama** — Resend inbound gerekiyor, ayrı bir
  altyapı ve ayrı bir maliyet.
- **(c) Yalnızca stüdyo içi** — personel arası; müşteriye hiç dokunmuyor,
  ama maddenin amacı bu değil.

Tahmin (a için): 1 migration, 2 Edge Function, 1 statik sayfa, model +
repository + bloc + ekran, iki dilde l10n, push ve e-posta bildirimi. Küçük
bir iş değil ve yarısı kalmış hali hiç olmamasından kötü — o yüzden karar
verilmeden başlanmadı.


Inbox şu an yalnızca gelen booking taleplerini gösteriyor. Müşteriyle yazışma
ayrı bir ürün yüzeyi ve bildirim, okundu bilgisi, geçmiş gerektirir.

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

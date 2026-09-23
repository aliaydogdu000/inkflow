# Public Pages

Bu klasördeki dört sayfa da tek dosyalık, bağımsız statik sayfalardır ve
**bu klasör doğruluk kaynağıdır** — hiçbiri kendiliğinden yayına çıkmaz.

| Dosya | Nerede yayınlanacak | Durum |
|---|---|---|
| `booking.html` | `booking.inkflowpro.studio` (kök) | Yayında |
| `index.html` | `inkflowpro.studio` (kök) | **Yayınlanmadı** |
| `terms.html` | `booking.inkflowpro.studio/terms.html` | **Yayınlanmadı** — yer tutucular dolu değil |
| `privacy.html` | `booking.inkflowpro.studio/privacy.html` | **Yayınlanmadı** — yer tutucular dolu değil |

---

## Açılış sayfası (`index.html`) — yol haritası P1

Tanıtım sayfası + bekleme listesi formu. `join-waitlist` Edge Function'ına
POST atar; sayfa hiçbir Supabase anahtarı içermez.

**Yayınlanmadı ve yayınlanmadan önce karar gerektiriyor.** İki şey:

1. **Nereye konacağı.** `inkflowpro.studio` kökü şu an başka bir yere
   bakıyor olabilir; `booking` alt alan adı Squarespace DNS'te
   `aliaydogdu000.github.io`'ya CNAME ile bağlı. Kök için ya ikinci bir
   GitHub Pages reposu ya da aynı repoda ikinci bir dosya gerekir.
2. **Alt bilgideki `/terms.html` ve `/privacy.html` bağlantıları.** Bu iki
   sayfa da yayında değil. Açılış sayfası onlardan önce yayınlanırsa iki
   ölü bağlantı olur — **üçü birlikte yayınlanmalı**.

Sayfada bilinçli olarak olmayan şeyler: uydurma müşteri sayısı, uydurma
puan, uydurma yorum. Rakip bunları yapıyor ve kendi sitesinde çelişen
rakamlar var; bizim ayırt edici tarafımız çalışan bir ürünümüzün olması.
"Kapalı beta" ifadesi doğru olanı söylüyor.

Kanal etiketi: `?src=` parametresi `booking.html` ile aynı sözleşmeyi
kullanıyor — örn. `https://inkflowpro.studio/?src=instagram`.

---

## Randevu sayfası (`booking.html`)

`booking.html` tek dosyalık, bağımsız bir statik sayfadır — hiçbir build adımı gerektirmez. Doğrudan InkFlow'un Supabase Edge Function'larına (`get-studio-info`, `create-booking-request`) fetch ile bağlanır.

## Canlı deploy (2026-07-03'ten beri)

**https://booking.inkflowpro.studio** — GitHub Pages üzerinden yayında:
- Repo: `github.com/aliaydogdu000/inkflow-booking` (public; `booking.html` orada `index.html` adıyla durur)
- Özel alan adı: Squarespace DNS'te `booking` → `aliaydogdu000.github.io` CNAME kaydı + repodaki `CNAME` dosyası, Enforce HTTPS açık.
- **Bu dosya (`public/booking.html`) doğruluk kaynağıdır** — değiştirdiğinizde `inkflow-booking` reposundaki `index.html`'e kopyalayıp push'lamak gerekir; Pages otomatik yeniden yayınlar.

## Link formatı

Her stüdyonun kendi benzersiz bağlantısı, `studios.slug` kolonundan gelir (uygulama içinde Settings > Public Booking Link'te gösterilir):

```
https://booking.inkflowpro.studio/?studio=<slug>
```

Örnek: `https://booking.inkflowpro.studio/?studio=ali-s-studio`

## Nasıl çalışır

1. Sayfa yüklenince `?studio=<slug>` parametresini okuyup `get-studio-info` fonksiyonuna GET atar, stüdyo adını gösterir.
2. Form gönderildiğinde `create-booking-request` fonksiyonuna POST atar. Bu fonksiyon:
   - Gizli bir "honeypot" alanı (botlar dolduruyor, gerçek kullanıcılar görmüyor) ile spam'i sessizce yok sayar.
   - IP başına stüdyo başına saatte 3 talep ile hız sınırlaması uygular (IP adresi asla ham olarak saklanmaz, yalnızca SHA-256 hash'i).
   - Doğrulanan veriyi `appointment_requests` tablosuna, uygulamanın kendi Inbox modülünün zaten okuduğu şekilde ekler.
3. Uygulamadaki **Inbox** sekmesi bu talepleri otomatik olarak gösterir — stüdyo sahibi onaylayıp reddedebilir.

Not: Bu sayfa herhangi bir Supabase API anahtarı **içermez** — tüm veritabanı erişimi Edge Function'lar içinde `service_role` ile yapılır, sayfa yalnızca public URL'lere fetch atar.

## Yasal sayfalar (`terms.html`, `privacy.html`)

`booking.html` ile aynı mantıkta duruyorlar: bu klasör **doğruluk kaynağıdır**,
yayın için `inkflow-booking` reposuna kopyalanmaları gerekir. Uygulamadaki
paywall ekranı bu iki adrese link veriyor:

```
https://booking.inkflowpro.studio/terms.html
https://booking.inkflowpro.studio/privacy.html
```

**Yayınlamadan önce doldurulması zorunlu yer tutucular** (ikisinde de köşeli
parantezle işaretli): `[ŞİRKET/ŞAHIS ADI]`, `[ADRES]`, `[İLETİŞİM E-POSTASI]`,
ve `terms.html` için ayrıca `[FİYAT VE DÖNEM]` ile
`[YETKİLİ MAHKEME/İCRA DAİRESİ]`.

Bu metinler **taslaktır**; yayına almadan önce okunmalı ve ideal olarak bir
hukukçu tarafından gözden geçirilmelidir. `terms.html`'in 3. maddesi
(otomatik yenilenen abonelik) Apple'ın App Store incelemesinde aradığı
bilgileri içerir — fiyat girilmeden yayınlanmamalı.

Yayın adımı:

```bash
# inkflow-booking reposu klonluysa
cp public/terms.html public/privacy.html /path/to/inkflow-booking/
cd /path/to/inkflow-booking && git add -A && git commit -m "add legal pages" && git push
```

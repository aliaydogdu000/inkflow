# Public Pages

Bu klasördeki dört sayfa da tek dosyalık, bağımsız statik sayfalardır ve
**bu klasör doğruluk kaynağıdır** — hiçbiri kendiliğinden yayına çıkmaz.

| Dosya | Nerede yayınlanacak | Durum |
|---|---|---|
| `booking.html` | `booking.inkflowpro.studio` (kök) | Yayında |
| `index.html` | `inkflowpro.studio` (kök) | Yayında (`inkflow-site`) |
| `terms.html` | `booking.inkflowpro.studio/terms.html` | **404 — sürüm blokeri**, yer tutucular dolu değil |
| `privacy.html` | `booking.inkflowpro.studio/privacy.html` | **404 — sürüm blokeri**, yer tutucular dolu değil |

---

## Açılış sayfası (`index.html`) — yol haritası P1

Tanıtım sayfası + bekleme listesi formu. `join-waitlist` Edge Function'ına
POST atar; sayfa hiçbir Supabase anahtarı içermez.

**Yayın yolu (2026-10-08'de karar verildi):** ayrı GitHub Pages reposu
`github.com/aliaydogdu000/inkflow-site` (`index.html` + `img/screens/` +
`CNAME=inkflowpro.studio`). Bu klasör doğruluk kaynağı; değişiklikte
`index.html` ve `img/screens/` oraya kopyalanıp push'lanır.

**Canlı (2026-10-08'den beri): https://inkflowpro.studio** — Squarespace
DNS'te apex için GitHub'ın dört A kaydı (185.199.108–111.153), `www` için
`aliaydogdu000.github.io` CNAME; Enforce HTTPS açık, `www` ve http köke
yönleniyor. Squarespace'in "Defaults" preset'i (A kayıtları + `ipv4hint`'i
Squarespace'i gösteren HTTPS kaydı) tamamen silindi; e-posta kayıtları
(MX/SPF/DKIM/DMARC) ve `booking` CNAME'i yerinde.

Sertifika takılırsa: GitHub API'den alan adını kaldırıp eklemek sertifika
talebini `authorization_created`'da bıraktı (1,5 saat); repo → Settings →
Pages'tan elle kaldırıp eklemek dakikasında `approved` yaptı. Bu işlem
repoya iki `CNAME` commit'i atar; yerel kopyada `git pull` gerekir.

Hâlâ açık: alt bilgideki `/terms.html` ve `/privacy.html` bağlantıları.
Bu iki sayfa yayında değil; yayınlanana kadar kök sayfada iki ölü bağlantı
olur (yer tutucular doldurulunca `publish-legal.sh` çıktısı hem
`inkflow-booking` hem `inkflow-site` reposuna kopyalanmalı).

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

### ⛔ Bu bir sürüm blokeri

2026-09-24 itibarıyla iki adres de **404 dönüyor** (doğrulandı: GitHub Pages
"Page not found"). Uygulama otomatik yenilenen abonelik satıyor ve paywall
ekranı bu iki bağlantıyı gösteriyor; App Store incelemesi bunların
çalışmasını arar. **Çalışmadan App Store'a gönderilirse reddedilir.**
TestFlight testçileri için engel değil, yayın için engel.

**Doldurulması zorunlu yedi değer.** Hepsi hukuki olarak bağlayıcı, hiçbiri
tahmin edilemez:

| Yer tutucu | Ne |
|---|---|
| `[ŞİRKET/ŞAHIS ADI]` / `[COMPANY / SOLE TRADER NAME]` | Vergi levhasındaki ad |
| `[ADRES]` / `[ADDRESS]` | Açık adres (KVKK + App Store) |
| `[İLETİŞİM E-POSTASI]` / `[CONTACT EMAIL]` | Alan adına bağlı bir adres tercih edilir |
| `[FİYAT VE DÖNEM]` / `[PRICE AND PERIOD]` | App Store'daki fiyatla birebir aynı |
| `[YETKİLİ MAHKEME/İCRA DAİRESİ]` / `[COMPETENT COURTS]` | Yetkili mahkeme |

Bu metinler **taslaktır**; yayına almadan önce okunmalı ve ideal olarak bir
hukukçu tarafından gözden geçirilmelidir.

### Yayın adımı

`publish-legal.sh` yedi değeri alıp doldurulmuş kopyaları `public/.build/`
içinde üretir, doldurulmamış yer tutucu kalırsa durur. Doğruluk kaynağı
yer tutuculu `public/*.html` olarak kalır; `.build/` git'e girmez.

```bash
COMPANY='...' ADDRESS='...' EMAIL='...' \
PRICE_TR='...' PRICE_EN='...' \
COURTS_TR='...' COURTS_EN='...' ./public/publish-legal.sh
```

Ardından script'in yazdığı cp/commit/push adımı ve doğrulama:

```bash
curl -s -o /dev/null -w '%{http_code}\n' https://booking.inkflowpro.studio/terms.html
```

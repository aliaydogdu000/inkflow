# Public Booking Page

`booking.html` tek dosyalık, bağımsız bir statik sayfadır — hiçbir build adımı gerektirmez. Doğrudan InkFlow'un Supabase Edge Function'larına (`get-studio-info`, `create-booking-request`) fetch ile bağlanır.

## Deploy

Herhangi bir statik hosting'e yüklenebilir:

- **Vercel / Netlify:** bu klasörü sürükleyip bırakın (drag & drop deploy), veya `vercel --prod` / `netlify deploy` ile deploy edin.
- **GitHub Pages:** `public/` klasörünü bir repo'nun `gh-pages` dalına veya `docs/` klasörüne kopyalayın.
- **Herhangi bir statik dosya sunucusu:** `booking.html` dosyasını olduğu gibi sunun.

## Link formatı

Her stüdyonun kendi benzersiz bağlantısı, `studios.slug` kolonundan gelir (uygulama içinde Settings > Public Booking Link'te gösterilir):

```
https://<deploy-domaininiz>/booking.html?studio=<slug>
```

Örnek: `https://book.inkflow.app/booking.html?studio=ali-s-studio`

## Nasıl çalışır

1. Sayfa yüklenince `?studio=<slug>` parametresini okuyup `get-studio-info` fonksiyonuna GET atar, stüdyo adını gösterir.
2. Form gönderildiğinde `create-booking-request` fonksiyonuna POST atar. Bu fonksiyon:
   - Gizli bir "honeypot" alanı (botlar dolduruyor, gerçek kullanıcılar görmüyor) ile spam'i sessizce yok sayar.
   - IP başına stüdyo başına saatte 3 talep ile hız sınırlaması uygular (IP adresi asla ham olarak saklanmaz, yalnızca SHA-256 hash'i).
   - Doğrulanan veriyi `appointment_requests` tablosuna, uygulamanın kendi Inbox modülünün zaten okuduğu şekilde ekler.
3. Uygulamadaki **Inbox** sekmesi bu talepleri otomatik olarak gösterir — stüdyo sahibi onaylayıp reddedebilir.

Not: Bu sayfa herhangi bir Supabase API anahtarı **içermez** — tüm veritabanı erişimi Edge Function'lar içinde `service_role` ile yapılır, sayfa yalnızca public URL'lere fetch atar.

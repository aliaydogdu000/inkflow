# Test planı — TestFlight build 8

Son güncelleme: 2026-09-24.

Bu plan **build 8** için yazıldı. Build 5, 6 ve 7 de TestFlight'ta ama
hepsinin düzeltmelerini kapsayan tek sürüm 8.

Sıralama bilinçli: **A bölümü 24 Eylül'de değişen kodun regresyon testi.**
Bunlar en riskli kısım çünkü dün akşam yazıldılar ve hiçbiri gerçek cihazda
görülmedi. B bölümü dokunulmamış ama tarafımdan hiç açılmamış akışlar.
C bölümü benim doğrulayamadığım, yalnızca insanın bakabileceği şeyler.

Her senaryoda **yapılacak** ve **beklenen** var. Beklenen çıkmazsa not al:
hangi ekran, ne yaptın, ne oldu, telefon modeli.

---

## Hazırlık

- [ ] TestFlight'tan **build 8**'i yükle (sürüm numarasını Ayarlar'ın altında
      değil, TestFlight uygulamasında gör).
- [ ] Test verisi: en az **2 müşteri**, **1 randevu**, **1 hizmet**,
      **1 mürekkep** olsun. Yoksa akış sırasında oluşturursun.
- [ ] Mümkünse **küçük ekranlı bir telefon** (iPhone SE / 13 mini) bul.
      Bulunan hataların çoğu dar ekranda ortaya çıkıyor.
- [ ] iPhone ayarlarından **yazı boyutunu bir kademe büyüt**
      (Ayarlar → Ekran ve Parlaklık → Metin Boyutu). Bazı taşmalar yalnızca
      orada görünüyor. Test bitince geri al.

---

## A. 24 Eylül'de düzeltilenler (öncelik)

### A1. Virgüllü tutar — **en önemlisi**

Bu, veritabanına yanlış veri yazan tek hataydı.

- [ ] Bir randevu aç → **Tahsilat Al**.
- [ ] Tutara **`1500,50`** yaz (nokta değil, **virgül**). Kaydet.
- [ ] **Beklenen:** ödeme **1.500,50** olarak kaydediliyor.
      *Eskiden: 0,00 TL kaydediliyor, hiçbir uyarı çıkmıyordu.*
- [ ] Finans → Ödemeler sekmesinde tutarı doğrula.
- [ ] Aynı diyalogda `1500.50` (nokta) da dene → aynı sonuç.

### A2. Tutar doğrulaması

- [ ] Tahsilat diyaloğunda tutara **`abc`** yaz, Kaydet.
- [ ] **Beklenen:** "Geçerli bir tutar girin" çıkıyor, diyalog **kapanmıyor**.
- [ ] Aynısını **boş**, **`0`** ve **`-100`** ile tekrarla → üçü de reddedilmeli.
- [ ] **Beklenen:** hiçbirinde ödeme kaydı oluşmuyor.

### A3. Klavye açıkken Kaydet'e ulaşma

Dört ayrı yerde aynı hata vardı. Her birinde klavyeyi açık tut ve
**aşağı kaydırabildiğini** kontrol et.

- [ ] **Tahsilat Al** diyaloğu → tutara yazarken Kaydet görünüyor mu?
- [ ] **Ayarlar → Hizmetler ve Fiyatlar → + (hizmet ekle)** → üç alan da (ad, fiyat, süre)
      erişilebiliyor mu? *Eskiden süre alanı tamamen kayboluyordu.*
- [ ] **Personel → + (sanatçı davet et)** → ad ve e-posta alanları + Kaydet.
- [ ] **Takvim → + (randevu ekle)** ve **Müşteriler → + (müşteri ekle)**
      → form sonuna kadar kayıyor mu?

### A4. Türkçe büyük harf

- [ ] **Ayarlar** ekranını aç, bölüm başlıklarına bak.
- [ ] **Beklenen:** **DİL** ve **ABONELİK** (noktalı İ).
      *Eskiden: "DIL" ve "ABONELIK".*
- [ ] HESAP, STÜDYO, GÖRÜNÜM başlıkları da doğru görünmeli.
- [ ] Müşteri ve personel kartlarındaki yuvarlak baş harf rozetleri:
      adı küçük harfle "irem" olan bir müşteri ekle → rozet **İ** olmalı, I değil.

### A5. Türkçe arama

- [ ] Müşterilere **"Işık"** adlı biri ekle (noktasız I ile).
- [ ] Arama kutusuna **`ışık`** yaz (noktasız ı ile).
- [ ] **Beklenen:** müşteri çıkıyor. *Eskiden hiç çıkmıyordu.*
- [ ] `isik` yaz → **çıkmamalı** (ş ile s farklı harfler, bu doğru davranış).
- [ ] Aynı testi **Envanter** ve **Personel** aramalarında da yap.

### A6. Türkçe sıralama

- [ ] Müşterilere şu adları ekle: **Ahmet, Çağla, Ömer, Şule, Ülkü, Zeynep**.
- [ ] Sırala → **İsim A → Z**.
- [ ] **Beklenen sıra:** Ahmet, Çağla, Ömer, Şule, Ülkü, Zeynep.
      *Eskiden: Ahmet, Zeynep, Çağla, Ömer, Şule, Ülkü — diyakritikli
      harfler listenin dibinde bir blok oluyordu.*
- [ ] **İsim Z → A** ile tersini kontrol et.

### A7. Son sahip koruması

- [ ] **Personel** → kendi satırına dokun.
- [ ] **Beklenen:** açılan sayfada **"Rol Değiştir" seçeneği YOK**
      (yalnızca "Çalışma Saatlerini Düzenle" ve "Komisyon" var).
      *Eskiden: rolünü "artist" yapabiliyordun ve stüdyo kalıcı olarak
      sahipsiz kalıyordu — geri dönüşü yoktu.*
- [ ] İkinci bir sahip varsa seçenek geri gelmeli (isteğe bağlı: bir
      sanatçıyı sahip yap, sonra kendi satırına bak).

> Not: sunucu tarafı koruma **tüm build'lerde zaten aktif** (24 Eylül'de
> veritabanına uygulandı). Eski bir build'de denesen bile hata mesajı alırsın,
> kilitlenmezsin.

### A8. Envanter rozetleri

- [ ] Son kullanma tarihi **geçmiş** bir mürekkep ekle.
- [ ] **Beklenen:** kırmızı **"SKT GEÇMİŞ"** rozeti (İngilizce "Expired" değil).
- [ ] Son kullanma tarihi **30 günden yakın** bir mürekkep ekle.
- [ ] **Beklenen:** turuncu **"SKT YAKIN"** rozeti (İngilizce "Expiring" değil).

### A9. Ödeme duvarı alt bilgisi

Aboneliğin aktif olduğu için bu ekranı görmen zor olabilir; görebilirsen:

- [ ] **Kullanım Koşulları** ve **Gizlilik Politikası** bağlantıları yan yana
      ya da alt alta düzgün duruyor, kesilmiyor.
- [ ] ⚠️ **İkisine de dokunma** — hedefleri şu an 404 dönüyor (bilinen durum,
      yasal sayfalar yayınlanmadı).

### A10. Giriş / kayıt ekranları

- [ ] Çıkış yap. Giriş ekranının altındaki
      **"Hesabınız yok mu? Kayıt Ol"** satırı kesilmiyor.
- [ ] **Kayıt Ol**'a bas. Oradaki **"Zaten hesabınız var mı? Giriş Yap"**
      satırı da kesilmiyor. *Bu ikisi dar ekranda ve büyük yazı boyutunda
      taşıyordu — hazırlık adımındaki yazı boyutu büyütmesiyle dene.*

### A11. Şifre sıfırlama

- [ ] Giriş ekranı → **Şifremi unuttum** → e-postanı gir.
- [ ] Gelen kodu gir + yeni şifre.
- [ ] **Beklenen:** kodun kaç haneli geldiği fark etmiyor (6–10 arası kabul
      ediliyor). *Daha önce sunucu 8 hane gönderirken uygulama 6 bekliyordu
      ve hiçbir sıfırlama çalışmıyordu.*
- [ ] E-posta **spam'e düştü mü** kontrol et.

---

## B. Ana akışlar (dokunulmadı ama baştan sona denenmedi)

### B1. Randevu

- [ ] Takvim → + → müşteri seç, saat seç, **hizmet seç**.
- [ ] **Beklenen:** hizmet seçilince **fiyat alanı otomatik doluyor**.
- [ ] Fiyatı **elle değiştir**, sonra **başka bir hizmet seç**.
- [ ] **Beklenen:** elle yazdığın tutar **korunuyor**, üzerine yazılmıyor.
- [ ] Randevuyu kaydet, takvimde göründüğünü doğrula.

### B2. Muvafakatname

- [ ] Bir randevudan onam formu aç. **Dört şablonu da** dene:
      Sağlık ve Kabul, Veli/Vasi, Fotoğraf İzni, Bakım Talimatları.
- [ ] Zorunlu alanları boş bırakıp Gönder → uyarı çıkmalı.
- [ ] Hepsini doldur ama **imzalamadan** Gönder → imza uyarısı çıkmalı.
- [ ] İmzala ve gönder → kaydediliyor.
- [ ] Kaydedilmiş formu tekrar aç → **salt okunur**, anahtarlar kapalı,
      imza görünüyor.
- [ ] **Veri Gizliliği** maddesi KVKK metnini gösteriyor (para birimi TL ise).

### B3. Müşteri bakiyesi

- [ ] Fiyatı olan bir randevu + kısmi ödeme gir.
- [ ] Müşteri detayını aç → **bakiye kartı** doğru hesaplıyor mu?
- [ ] Altı haneli bir tutar dene (ör. 125.000) → satırlar taşmıyor.

### B4. Inbox

- [ ] `booking.inkflowpro.studio/?studio=<slug>` sayfasından talep gönder.
      Slug'ı Ayarlar → Randevu Bağlantısı'nda bulursun.
- [ ] **Beklenen:** talep Inbox'ta görünüyor, **push bildirimi** geliyor.
- [ ] Kanal etiketli bağlantıyla da dene: `...&src=instagram`
      → kartta **"instagram üzerinden"** rozeti.
- [ ] Talebi **onayla** → randevuya dönüşüyor, takvimde görünüyor.
- [ ] Başka bir talebi **reddet**.

### B5. Personel

- [ ] Yeni bir sanatçı davet et → davet e-postası gidiyor mu?
- [ ] Komisyon oranı ayarla (0–100 dışını denediğinde reddetmeli).
- [ ] Çalışma saatlerini düzenle.
- [ ] Bir sanatçıyı çıkar.

### B6. Finans

- [ ] Üç sekme de açılıyor: **Genel Bakış / Ödemeler / Giderler**.
- [ ] Gider ekle, sil.
- [ ] Genel Bakış'taki rakamlar (no-show oranı, doluluk, ciro) makul mü?

### B7. Ayarlar

- [ ] Stüdyo adını değiştir → kaydediliyor.
- [ ] Para birimini değiştir → tutarların simgesi değişiyor.
- [ ] Dili **English** yap → uygulama İngilizce'ye geçiyor, sonra geri al.
- [ ] Temayı **Açık** yap → okunabilir mi? Sonra geri al.
- [ ] Randevu bağlantısı ekranı → QR kodu görünüyor, paylaş çalışıyor.

### B8. KVKK silme

- [ ] Bir test müşterisini sil (çöp kutusu ikonu).
- [ ] **Beklenen:** adı "Erased Customer" oluyor, telefon ve e-posta siliniyor.
- [ ] ⚠️ **Geri alınamaz** — gerçek müşteride deneme.

### B9. Otomatik e-postalar

- [ ] Yarın için bir randevu oluştur → **hatırlatma e-postası** geliyor mu?
      (cron sabah çalışıyor, yani ertesi gün bakılacak)
- [ ] Bir randevuyu tamamlandı yap → **bakım talimatı e-postası**.

---

## C. Yalnızca insanın bakabileceği şeyler

Yazdığım testler ekranların **çökmediğini ve taşmadığını** gösteriyor;
**güzel göründüklerini değil.**

- [ ] **Inbox kartının düzeni değişti** — ad artık kendi satırında, tarih ve
      kanal rozeti altında. Bu benim yaptığım bir tasarım kararı; hoşuna
      gitmezse söyle.
- [ ] Genel olarak: boşluklar, hizalamalar, renk kontrastı.
- [ ] Koyu ve açık temada aynı şeylere bak.
- [ ] Animasyonlar ve geçişler takılıyor mu?
- [ ] Uygulama açılış hızı.
- [ ] **Push bildirimi** gerçekten geliyor mu, kilit ekranında nasıl görünüyor?
- [ ] E-postaların **spam'e düşüp düşmediği**.

---

## Bilinen durumlar — hata değil

Bunları raporlamana gerek yok:

| Durum | Neden |
|---|---|
| `terms.html` / `privacy.html` **404** | Sayfalar hazır ama yayınlanmadı; yedi hukuki değer eksik. App Store yayını için bloker, TestFlight için değil. Ayrıntı: `public/README.md` |
| `inkflowpro.studio` "Coming Soon" | Açılış sayfası yazıldı, yayınlanmadı (yol haritası P1) |
| Çift yönlü mesajlaşma yok | Kapsam dışı — müşteri uygulaması olmayacak |
| Çoklu şube yok | Yol haritası #8, bilerek en sonda |
| Leaked Password Protection kapalı | Supabase Auth hesap ayarı, açılması gerek |

---

## Hata bildirirken

Şunları yaz, ekran görüntüsü ekle:

1. Hangi ekran, hangi adım
2. Ne bekliyordun, ne oldu
3. Telefon modeli + iOS sürümü + yazı boyutu ayarı
4. Build numarası (8 olmalı)

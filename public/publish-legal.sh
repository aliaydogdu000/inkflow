#!/usr/bin/env bash
#
# terms.html ve privacy.html içindeki yer tutucuları doldurup yayına hazır
# kopyalarını üretir. Hiçbir şeyi kendiliğinden yayınlamaz.
#
# Neden bir script: uygulamadaki paywall ekranı
#   https://booking.inkflowpro.studio/terms.html
#   https://booking.inkflowpro.studio/privacy.html
# adreslerine link veriyor ve ikisi de şu anda 404 dönüyor. Otomatik
# yenilenen abonelik satan bir uygulamada bu iki bağlantının çalışması
# App Store incelemesinin aradığı şeylerden biri — yani bu bir sürüm
# blokeridir, kozmetik bir eksik değil.
#
# Kullanım:
#   1. Aşağıdaki yedi değeri doldurun (ya da aynı adları taşıyan ortam
#      değişkenleriyle çağırın).
#   2. ./public/publish-legal.sh
#   3. Script'in söylediği cp/commit/push adımını çalıştırın.
#
set -euo pipefail

# ---------------------------------------------------------------------------
# DOLDURULACAK YEDİ DEĞER
# ---------------------------------------------------------------------------
# Şirket ya da şahıs adı — faturada/vergi levhasında yazan hâliyle.
COMPANY="${COMPANY:-}"
# Açık adres. Hem KVKK aydınlatma metni hem de App Store için gerekiyor.
ADDRESS="${ADDRESS:-}"
# İletişim e-postası. Kişisel Gmail yerine alan adına bağlı bir adres
# (ör. destek@inkflowpro.studio) hem daha kalıcı hem daha kurumsal.
EMAIL="${EMAIL:-}"
# Abonelik fiyatı ve dönemi — App Store'daki fiyatla birebir aynı olmalı.
PRICE_TR="${PRICE_TR:-}"          # ör. "aylık 249,99 TL veya yıllık 2.499,99 TL"
PRICE_EN="${PRICE_EN:-}"          # ör. "249.99 TRY / month or 2,499.99 TRY / year"
# Uyuşmazlıkta yetkili mahkeme ve icra daireleri.
COURTS_TR="${COURTS_TR:-}"        # ör. "İstanbul (Anadolu) Mahkemeleri ve İcra Daireleri"
COURTS_EN="${COURTS_EN:-}"        # ör. "the courts of Istanbul (Anatolian side), Türkiye"
# ---------------------------------------------------------------------------

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$here/.build"

missing=()
for var in COMPANY ADDRESS EMAIL PRICE_TR PRICE_EN COURTS_TR COURTS_EN; do
  [[ -n "${!var}" ]] || missing+=("$var")
done

if (( ${#missing[@]} )); then
  echo "Doldurulmamış değerler: ${missing[*]}" >&2
  echo >&2
  echo "Bunları uydurmak mümkün değil — hepsi hukuki olarak bağlayıcı." >&2
  echo "Script'in başındaki satırları düzenleyin ya da şöyle çağırın:" >&2
  echo >&2
  echo "  COMPANY='...' ADDRESS='...' EMAIL='...' \\" >&2
  echo "  PRICE_TR='...' PRICE_EN='...' \\" >&2
  echo "  COURTS_TR='...' COURTS_EN='...' $0" >&2
  exit 1
fi

mkdir -p "$out"

# Değerlerin içindeki | karakteri sed ayracını bozar; & ise eşleşen metni
# geri yazar. İkisini de kaçırıyoruz.
esc() { printf '%s' "$1" | sed -e 's/[&|\\]/\\&/g'; }

for page in terms privacy; do
  src="$here/$page.html"
  dst="$out/$page.html"
  sed \
    -e "s|\[ŞİRKET/ŞAHIS ADI\]|$(esc "$COMPANY")|g" \
    -e "s|\[COMPANY / SOLE TRADER NAME\]|$(esc "$COMPANY")|g" \
    -e "s|\[ADRES\]|$(esc "$ADDRESS")|g" \
    -e "s|\[ADDRESS\]|$(esc "$ADDRESS")|g" \
    -e "s|\[İLETİŞİM E-POSTASI\]|$(esc "$EMAIL")|g" \
    -e "s|\[CONTACT EMAIL\]|$(esc "$EMAIL")|g" \
    -e "s|\[FİYAT VE DÖNEM\]|$(esc "$PRICE_TR")|g" \
    -e "s|\[PRICE AND PERIOD\]|$(esc "$PRICE_EN")|g" \
    -e "s|\[YETKİLİ MAHKEME/İCRA DAİRESİ\]|$(esc "$COURTS_TR")|g" \
    -e "s|\[COMPETENT COURTS\]|$(esc "$COURTS_EN")|g" \
    "$src" > "$dst"

  # Kalan yer tutucu var mı? [data-lang] bir CSS seçicisi, o hariç.
  if leftover=$(grep -o '\[[^]]\{3,60\}\]' "$dst" | grep -v '^\[data-lang\]$' | sort -u); then
    if [[ -n "$leftover" ]]; then
      echo "HATA: $page.html içinde doldurulmamış yer tutucu kaldı:" >&2
      echo "$leftover" >&2
      exit 1
    fi
  fi
  echo "hazır: $dst"
done

cat <<EOF

Sonraki adım — yayınlamak (üretilen dosyalar $out içinde):

  cp "$out/terms.html" "$out/privacy.html" /path/to/inkflow-booking/
  cd /path/to/inkflow-booking
  git add terms.html privacy.html
  git commit -m "add legal pages"
  git push

GitHub Pages birkaç dakika içinde yayına alır. Ardından doğrulayın:

  curl -s -o /dev/null -w '%{http_code}\\n' https://booking.inkflowpro.studio/terms.html
  curl -s -o /dev/null -w '%{http_code}\\n' https://booking.inkflowpro.studio/privacy.html

İkisi de 200 dönene kadar uygulamayı App Store incelemesine göndermeyin.

Not: .build/ klasörü doldurulmuş, yani yayına hazır metinleri içerir ve
git'e girmez (.gitignore). Doğruluk kaynağı hâlâ yer tutuculu public/*.html.
EOF

#!/usr/bin/env bash
# Membuat kunci tanda tangan APK (sekali saja) lalu menyimpannya di GitHub Secrets.
# Kunci disimpan di ~/rayora-kunci, DI LUAR folder proyek supaya tidak ikut ter-push.
set -euo pipefail
REPO="rayyhn-tech/rayora-flutter"
DIR="$HOME/rayora-kunci"
mkdir -p "$DIR"
chmod 700 "$DIR"

if [ -f "$DIR/rayora.jks" ] && [ -f "$DIR/sandi.txt" ]; then
  echo "Kunci sudah ada, dipakai lagi."
elif [ -f "$DIR/rayora.jks" ] || [ -f "$DIR/sandi.txt" ]; then
  echo "Isi $DIR tidak lengkap. Jangan hapus apa pun, kirim pesan ini ke Claude."
  exit 1
else
  umask 077
  head -c 24 /dev/urandom | base64 | tr -d '/+=\n' > "$DIR/sandi.txt"
  KS_PASS="$(cat "$DIR/sandi.txt")"
  export KS_PASS
  keytool -genkeypair -keystore "$DIR/rayora.jks" -storetype PKCS12 \
    -storepass:env KS_PASS -alias rayora -keyalg RSA -keysize 2048 \
    -validity 10000 -dname "CN=Rayora"
  echo "Kunci baru dibuat."
fi
base64 -w0 "$DIR/rayora.jks" > "$DIR/kunci-base64.txt"

if command -v gh >/dev/null; then
  read -rsp "Tempel token GitHub lalu Enter (tidak terlihat): " GH_TOKEN
  echo
  export GH_TOKEN
  gh secret set KEYSTORE_BASE64 --repo "$REPO" < "$DIR/kunci-base64.txt"
  gh secret set KEYSTORE_PASS --repo "$REPO" < "$DIR/sandi.txt"
  echo "Selesai. Dua secret sudah tersimpan di GitHub."
else
  echo "Perintah gh tidak ada. Isi manual di:"
  echo "https://github.com/$REPO/settings/secrets/actions/new"
  echo "  KEYSTORE_BASE64 = isi $DIR/kunci-base64.txt"
  echo "  KEYSTORE_PASS   = isi $DIR/sandi.txt"
  echo "Buka dengan: cloudshell edit $DIR/kunci-base64.txt $DIR/sandi.txt"
fi

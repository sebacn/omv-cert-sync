#!/bin/bash
# NAS: download the encrypted bundle if it changed, check it, install it in OMV.
set -euo pipefail
umask 077

CONF="${CONF:-/etc/certsync}"          # holds config, curl.conf and nas.key
# shellcheck source=/dev/null
source "$CONF/config"                  # sets URL and DOMAIN
INSTALL="${INSTALL:-/usr/local/sbin/omv-cert.sh}"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Ask only for a version newer than the last one installed
since=()
[[ -f "$CONF/bundle.age" ]] && since=(-z "$CONF/bundle.age")
code=$(curl -sS -R --retry 3 -K "$CONF/curl.conf" "${since[@]}" \
  -o "$work/bundle.age" -w '%{http_code}' "$URL")

case "$code" in
  200) ;;
  304) echo "No new certificate."; exit 0 ;;
  *)   echo "Download failed: HTTP $code (302 or 403 means Cloudflare Access refused the token)" >&2; exit 1 ;;
esac

age -d -i "$CONF/nas.key" "$work/bundle.age" | tar -C "$work" -xf - fullchain.pem privkey.pem

# Accept only a trusted certificate issued for our own domain
openssl verify -verify_hostname "$DOMAIN" \
  -untrusted "$work/fullchain.pem" "$work/fullchain.pem" >/dev/null

"$INSTALL" "$work/fullchain.pem" "$work/privkey.pem"

# Remember this version only after a successful install
mv "$work/bundle.age" "$CONF/bundle.age"

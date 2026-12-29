#!/bin/bash
# CLOUD HOST: encrypt the certificate and key so only the listed NAS keys can read them.
# Called by acme.sh after each renewal (--reloadcmd).
set -euo pipefail

SRC="${SRC:-/etc/certsync}"            # fullchain.pem and privkey.pem from acme.sh
WEB="${WEB:-/srv/certsync}"            # folder served by nginx
RECIPIENT_FILE="$SRC/recipients.txt"   # one public age key per line, one per NAS

tmp=$(mktemp "$WEB/.bundle.XXXXXX")
trap 'rm -f "$tmp"' EXIT
tar -C "$SRC" -cf - fullchain.pem privkey.pem | age -R "$RECIPIENT_FILE" > "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$WEB/bundle.age"
echo "Published $WEB/bundle.age"

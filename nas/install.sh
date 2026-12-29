#!/bin/bash
# Install or update the NAS side. Safe to run again: keeps your key and settings.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
cd "$(dirname "$0")"

missing=()
for p in age curl jq openssl; do command -v "$p" >/dev/null || missing+=("$p"); done
if (( ${#missing[@]} )); then apt-get update; apt-get install -y "${missing[@]}"; fi

install -m 700 omv-cert.sh fetch-cert.sh /usr/local/sbin/
install -d -m 700 /etc/certsync
[[ -f /etc/certsync/nas.key ]]   || (umask 077; age-keygen -o /etc/certsync/nas.key 2>/dev/null)
[[ -f /etc/certsync/config ]]    || install -m 600 config.example /etc/certsync/config
[[ -f /etc/certsync/curl.conf ]] || install -m 600 curl.conf.example /etc/certsync/curl.conf

echo "This NAS's public key (add it to recipients.txt on the cloud host):"
age-keygen -y /etc/certsync/nas.key

if grep -q 'example\.com' /etc/certsync/config || grep -q 'YOUR_' /etc/certsync/curl.conf; then
  echo "Next: edit /etc/certsync/config and /etc/certsync/curl.conf, then run this again to turn on the daily job."
else
  install -m 644 omv-cert.cron /etc/cron.d/omv-cert
  echo "Daily job is on. Test now with: /usr/local/sbin/fetch-cert.sh"
fi

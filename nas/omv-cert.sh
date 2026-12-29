#!/bin/bash
# Install a certificate and key into OpenMediaVault 8 without the web interface.
# Usage (as root): omv-cert.sh /path/fullchain.pem /path/privkey.pem
set -euo pipefail

CRT="${1:?certificate file missing}"
KEY="${2:?private key file missing}"
SSL_DIR="${SSL_DIR:-/etc/ssl}"
NEW_UUID="fa4b1c66-ef79-11e5-87a0-0002b3a176b4"   # OMV's fixed "create new" ID

rpc() { omv-rpc -u admin "$@"; }
fp()  { openssl x509 -in "$1" -noout -fingerprint -sha256; }

# Stop if the new certificate is unreadable or already expired
openssl x509 -in "$CRT" -noout -checkend 0 >/dev/null || {
  echo "Certificate is invalid or expired: $CRT" >&2; exit 1; }

# Which certificate does the web interface use now?
settings=$(rpc WebGui getSettings)
uuid=$(jq -r '.sslcertificateref // ""' <<<"$settings")

# Nothing to do if this certificate is already installed
live="$SSL_DIR/certs/openmediavault-$uuid.crt"
if [[ -n "$uuid" && -f "$live" && "$(fp "$live")" == "$(fp "$CRT")" ]]; then
  echo "Already up to date."; systemctl reload nginx; exit 0
fi

# Replace the current certificate, or create one if none is selected.
# OMV checks that the key matches the certificate.
result=$(rpc CertificateMgmt set "$(jq -n \
  --arg uuid "${uuid:-$NEW_UUID}" --rawfile crt "$CRT" --rawfile key "$KEY" \
  '{uuid:$uuid, certificate:$crt, privatekey:$key, comment:"Managed by omv-cert.sh"}')")

# First run only: select the new certificate and turn on HTTPS
if [[ -z "$uuid" ]]; then
  uuid=$(jq -er .uuid <<<"$result")
  rpc WebGui setSettings "$(jq -c --arg u "$uuid" \
    '.sslcertificateref=$u | .enablessl=true' <<<"$settings")" >/dev/null
fi

# Write the files and load them
rpc Config applyChanges '{"modules":["certificates","nginx"],"force":true}' >/dev/null
nginx -t
systemctl reload nginx
echo "Installed: $(openssl x509 -in "$CRT" -noout -enddate)"

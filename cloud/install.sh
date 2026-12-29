#!/bin/bash
# Install or update the cloud side. Safe to run again: keeps your recipients and nginx site.
#
# Works from a clone, or directly (as root):
#   curl -fsSL https://raw.githubusercontent.com/sebacn/omv-cert-sync/main/cloud/install.sh | bash
# Set REF to a tag or commit to install that version instead of main.
set -euo pipefail

REPO="https://github.com/sebacn/omv-cert-sync"
self="${BASH_SOURCE[0]:-}"   # empty when piped into bash

# Everything runs from main(), so a download that is cut off does nothing.
main() {
  [[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }

  # Not in a clone: download the whole repo and run its installer
  if [[ -z "$self" || ! -f "$(dirname "$self")/publish-cert.sh" ]]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "$REPO/archive/${REF:-main}.tar.gz" | tar -xz --strip-components=1 -C "$tmp"
    [[ -f "$tmp/cloud/publish-cert.sh" ]] || { echo "Download is incomplete." >&2; exit 1; }
    bash "$tmp/cloud/install.sh" </dev/null
    return
  fi
  cd "$(dirname "$self")"

  command -v age >/dev/null || { apt-get update; apt-get install -y age; }

  install -m 700 publish-cert.sh /usr/local/sbin/
  install -d -m 700 /etc/certsync
  install -d -m 755 /srv/certsync
  [[ -f /etc/certsync/recipients.txt ]] || install -m 600 /dev/null /etc/certsync/recipients.txt

  site=/etc/nginx/conf.d/certsync.conf
  if [[ -d /etc/nginx/conf.d && ! -f $site ]]; then
    install -m 644 nginx-certsync.conf "$site"
    echo "Added $site. Check and load it: nginx -t && systemctl reload nginx"
  fi
  echo "Add one public key per NAS to /etc/certsync/recipients.txt, then run publish-cert.sh."
}

main

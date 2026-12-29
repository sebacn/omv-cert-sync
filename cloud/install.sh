#!/bin/bash
# Install or update the cloud side. Safe to run again: keeps your recipients and nginx site.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
cd "$(dirname "$0")"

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

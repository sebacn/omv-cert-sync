# omv-cert-sync

Sends an acme.sh certificate from a cloud host to one or more OpenMediaVault 8 NAS systems over HTTPS, through a Cloudflare Tunnel. No web interface and no open ports at home.

1. acme.sh renews the certificate on the cloud host.
2. `publish-cert.sh` encrypts it with `age` for every NAS you list.
3. Each NAS runs `fetch-cert.sh` daily. It downloads only a changed file, checks it, and installs it with `omv-cert.sh`.

**No secrets belong in this repo.** Keys, tokens and settings stay in `/etc/certsync` on each machine.

Run all commands as root.

## 1. Cloudflare

Do this before the address goes live.

1. In Zero Trust, create a service token for each NAS, so you can revoke one without affecting the others.
2. Add a self-hosted Access application for `certs.example.com`.
3. Add a policy with the action **Service Auth** that includes those tokens.

## 2. Cloud host

    curl -fsSL https://raw.githubusercontent.com/sebacn/omv-cert-sync/main/cloud/install.sh | bash
    nginx -t && systemctl reload nginx

Point the tunnel hostname `certs.example.com` to `http://localhost:8088`.

## 3. Each NAS

    curl -fsSL https://raw.githubusercontent.com/sebacn/omv-cert-sync/main/nas/install.sh | bash

1. Add the public key it prints to `/etc/certsync/recipients.txt` on the cloud host.
2. Edit `/etc/certsync/config` and `/etc/certsync/curl.conf` on the NAS.
3. Run the same command again to turn on the daily job.

## 4. Connect acme.sh (cloud host)

Do this after adding at least one NAS key.

    acme.sh --install-cert -d nas.example.com --ecc \
      --fullchain-file /etc/certsync/fullchain.pem \
      --key-file /etc/certsync/privkey.pem \
      --reloadcmd /usr/local/sbin/publish-cert.sh

Drop `--ecc` for an RSA certificate. This replaces any `--install-cert` settings the domain already has.

Then run `/usr/local/sbin/fetch-cert.sh` on each NAS to test.

## Add a NAS later

Repeat step 3, then run `publish-cert.sh` on the cloud host so the new NAS can open the file.

## Remove a NAS

Delete its key from `recipients.txt`, revoke its service token, and run `publish-cert.sh`. It still has the current private key, so if it was lost or stolen, reissue the certificate with a new key and revoke the old one.

## Update

Run the same install command again. Your key and settings are kept.

To install a fixed version instead of the latest `main`, set `REF` to a tag or commit:

    curl -fsSL https://raw.githubusercontent.com/sebacn/omv-cert-sync/main/nas/install.sh | REF=v1.0.0 bash

You can also clone the repo and run `nas/install.sh` or `cloud/install.sh` from there.

## Good to know

- Every NAS receives the same certificate and private key, so it must cover all their names (a wildcard or several `-d` names).
- Service tokens expire. Renew them in Cloudflare and update `curl.conf`.

## License

[MIT](LICENSE)

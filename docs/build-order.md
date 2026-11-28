# Build order checklist

Work top to bottom. Each step links to the detailed instructions.

## Edge VPS
- [ ] Create the VPS, add your SSH key, and set the provider firewall to 22, 80, 443 and 3478/udp
- [ ] DNS A records → VPS IP: `hs`, `n8n`, `nextcloud`, `vault`, `jellyfin`, `requests`
- [ ] `sudo bash scripts/harden-host.sh`, then **test a new SSH session before logging out**
- [ ] `cp .env.example .env`, fill it in, then `bash scripts/render-config.sh`
- [ ] Edit `headscale/config/acl.hujson` (username)
- [ ] `docker compose up -d headscale` and create a user
- [ ] Install tailscale on the VPS and join with `tag:edge`

## Pi 5: storage
- [ ] Flash Debian 13 to NVMe and install Docker
- [ ] Follow `luks-btrfs-nas/SETUP.md` to encrypt the disks and create the pool
- [ ] `guard-mountpoint.sh /srv/nas` **before** the first mount
- [ ] Back up the LUKS headers offline
- [ ] `/etc/nas.conf` with UUIDs, `STACK_DIR` and `STACK_PROFILES`

## Pi 5: services
- [ ] Install tailscale and join with `tag:home`. Note its `tailscale ip -4`
- [ ] `cp .env.example .env`. Generate every secret with `openssl rand -base64 32`
- [ ] `sudo unlock-nas.sh`
- [ ] Create your Vaultwarden account, then confirm `SIGNUPS_ALLOWED=false`
- [ ] Finish the Nextcloud web installer (the DB is pre-configured)

## Connect them
- [ ] VPS `.env`: `HOME_NODE_IP=<pi tailnet ip>`
- [ ] Pi `.env`: `EDGE_TAILNET_IP=<vps tailnet ip>`, then `docker compose up -d nextcloud`
- [ ] VPS: `docker compose up -d caddy` and watch the certificates get issued

## Backups
- [ ] On the VPS: create a `backup` user with SFTP-only access
- [ ] On the Pi: `/etc/restic.env` and `/root/.restic-pass` (**store this password off the Pi too**)
- [ ] Enable `stack-backup.timer` and run it once manually
- [ ] Do a test restore to `/tmp`

## Verify
- [ ] `headscale nodes list` shows both nodes online
- [ ] Every public URL loads over HTTPS
- [ ] `curl https://n8n.example.com/webhook/x` → 403 from outside the tailnet
- [ ] Reboot the Pi: containers stay down until `unlock-nas.sh`, then come up

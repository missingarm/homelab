# 🏠 homelab

**Our self-hosted infrastructure: a small VPS as the public front door, a Raspberry Pi 5 doing the work, and a private WireGuard tailnet between them. Zero ports open at home.**

This repo is the map. Each piece lives in its own repo so you can use it on its own.

| Component | What it does |
|---|---|
| 🛡️ [**tailnet-edge-gateway**](https://github.com/missingarm/tailnet-edge-gateway) | VPS: Caddy auto-HTTPS + self-hosted headscale + DERP relay, least-privilege ACLs, host hardening |
| 🍓 [**pi5-selfhosted-stack**](https://github.com/missingarm/pi5-selfhosted-stack) | Pi 5: Nextcloud, Vaultwarden, n8n, Jellyfin + media automation, encrypted nightly backups |
| 🔒 [**luks-btrfs-nas**](https://github.com/missingarm/luks-btrfs-nas) | Multi-disk LUKS2 + btrfs pool with manual unlock and Docker race protection |

## Architecture

```mermaid
flowchart LR
    I[🌐 Internet] -->|443| CADDY

    subgraph VPS["☁️ Edge VPS · Debian"]
      FW[ufw + fail2ban<br/>SSH keys only]
      CADDY[Caddy<br/>auto-HTTPS]
      HS[headscale<br/>+ DERP relay]
    end

    subgraph PI["🍓 Raspberry Pi 5 · home"]
      direction TB
      CORE[Nextcloud · Vaultwarden · n8n]
      MEDIA[Jellyfin · Overseerr · *arr]
      PRIV[[internal-only<br/>helper services]]
      NAS[(🔒 LUKS + btrfs<br/>5 SSDs)]
      CORE --> NAS
      MEDIA --> NAS
      CORE --- PRIV
    end

    CADDY ==>|WireGuard tunnel<br/>ACL: service ports only| CORE
    CADDY ==> MEDIA
    DEV[💻📱 Our devices] -.->|login + keys| HS
    DEV ==>|peer-to-peer| PI
    LAN[🏠 LAN] --> PI
    NAS -.->|restic, encrypted| VPS
```

## Design decisions

**Why a VPS in front instead of port-forwarding?**
Our home IP never appears in DNS, and CGNAT doesn't matter. If the VPS is compromised, the headscale ACL limits it to the five published service ports on the Pi. It can't SSH into our LAN.

**Why headscale instead of Tailscale's hosted control plane?**
We own the coordination server, the node keys and the ACLs. The embedded DERP relay on the VPS means devices on restrictive networks still connect without depending on third-party relays.

**Why encrypt the NAS but not the boot disk?**
The data that matters (files, password vault, backups) is on the NAS. The Pi can reboot unattended into a working OS that we can SSH into, and the data stays locked until someone types the passphrase. The trade-off (no protection against boot-disk tampering) is written down in the [threat model](https://github.com/missingarm/luks-btrfs-nas#threat-model).

**Why make an empty directory immutable?**
Docker starts containers before the NAS is unlocked. Without the guard, Nextcloud would happily initialize a fresh, empty instance on the root disk. `chattr +i` makes that fail loudly instead.

**What's reachable from where**

| Service | Internet | Tailnet | LAN |
|---|:---:|:---:|:---:|
| Nextcloud, Vaultwarden, Jellyfin, Overseerr | ✅ via VPS | ✅ | ✅ |
| n8n editor | ✅ via VPS | ✅ | ✅ |
| n8n webhooks | ❌ 403 | ✅ | ✅ |
| *arr management UIs | ❌ | ✅ | ✅ |
| Internal helper services | ❌ | ❌ | ❌ (n8n only) |
| headscale admin | ❌ | localhost only | ❌ |

## Build it yourself

```bash
git clone https://github.com/missingarm/homelab && cd homelab
bash bootstrap.sh           # clones all components next to each other
```

Then, in order:
1. **VPS**: [tailnet-edge-gateway](https://github.com/missingarm/tailnet-edge-gateway#deploy), steps 1–5
2. **NAS**: [luks-btrfs-nas](https://github.com/missingarm/luks-btrfs-nas#usage) on the Pi
3. **Pi**: join the tailnet with `tag:home`, then [pi5-selfhosted-stack](https://github.com/missingarm/pi5-selfhosted-stack#deploy)
4. **VPS**: set `HOME_NODE_IP` and start Caddy

Full checklist: [docs/build-order.md](docs/build-order.md)

## Hardware

| Role | Spec |
|---|---|
| Edge | Cloud VPS: 2 vCPU, 4 GB RAM, 40 GB disk, Debian 12 |
| Home | Raspberry Pi 5, 8 GB, NVMe boot, Debian 13 |
| Storage | 5 × SATA SSD → 1.4 TB encrypted btrfs pool |

## Roadmap

- [ ] Nextcloud Talk high-performance backend + TURN on the edge
- [ ] Prometheus + Grafana + cAdvisor monitoring
- [ ] SMS → n8n → expense ledger → monthly PDF report pipeline
- [ ] Automated restore test in CI

## Credits

Owned and run by [@missingarm](https://github.com/missingarm). [@Alh1nai](https://github.com/Alh1nai) contributed to the design, build and documentation.

## License

MIT. Each component repo carries its own license.

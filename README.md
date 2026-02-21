# Stoat Server (Self-Hosted)

Self-hosted [Stoat](https://stoat.chat) (formerly Revolt) instance — a Discord alternative with text channels, voice chat, roles, bots, and iOS/Android/web clients.

## Overview

This repo contains everything needed to deploy a full Stoat instance:

- **Backend** (Rust) — API, WebSocket, database
- **Web client** (Solid.js PWA)
- **File server** (S3-compatible uploads)
- **Voice server** (LiveKit — WebRTC voice/video)
- **Reverse proxy** (Caddy — auto HTTPS)
- **Database** (MongoDB + KeyDB/Redis)

All services run via Docker Compose.

## Requirements

| Resource | Minimum |
|----------|---------|
| CPU | 2 vCPUs |
| RAM | 2 GB |
| Disk | 20 GB+ (depends on file uploads) |
| OS | Ubuntu 22.04+ (recommended) |
| Domain | Required for HTTPS + mobile apps |
| Ports | 80, 443, 7881/tcp, 50000-50100/udp |

## Quick Start

### 1. Prepare the server

```bash
# Update system
apt-get update && apt-get upgrade -y

# Configure firewall
ufw allow ssh
ufw allow http
ufw allow https
ufw allow 7881/tcp
ufw allow 50000:50100/udp
ufw default deny
ufw enable

# (Optional) Disable password auth if using SSH keys
sudo sed -E -i 's|^#?(PasswordAuthentication)\s.*|\1 no|' /etc/ssh/sshd_config
if ! grep '^PasswordAuthentication\s' /etc/ssh/sshd_config; then echo 'PasswordAuthentication no' | sudo tee -a /etc/ssh/sshd_config; fi

reboot
```

### 2. Install Docker

```bash
apt-get update
apt-get install ca-certificates curl git -y

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y
```

### 3. Clone & configure

```bash
git clone https://github.com/stoatchat/self-hosted stoat
cd stoat

# Generate config for your domain (auto-configures HTTPS via Caddy)
chmod +x ./generate_config.sh
./generate_config.sh your.domain.com
```

This creates:
- `Revolt.toml` — main server config
- `.env.web` — web client environment

### 4. (Optional) Edit config

```bash
nano Revolt.toml
```

Notable options:
- **Email verification** — enable SMTP for account verification
- **Captcha** — hCaptcha integration
- **Invite-only mode** — restrict signups
- **Custom S3** — use your own object storage
- **Push notifications** — requires Apple/Google developer accounts

### 5. Launch

```bash
# Foreground first to check for errors
docker compose up

# If all good, Ctrl+C then run detached
docker compose up -d
```

Your instance will be live at `https://your.domain.com` 🎉

## Connecting Clients

| Platform | How |
|----------|-----|
| **Web** | Visit your domain in a browser |
| **Desktop** | Download from [stoat.chat/download](https://stoat.chat/download), point to your instance |
| **iOS** | Stoat app from App Store → Settings → Custom instance URL |
| **Android** | Stoat app from Play Store / F-Droid → Settings → Custom instance URL |

## Updating

```bash
cd stoat

# Pull latest configs
git pull

# Pull latest Docker images
docker compose pull

# Restart
docker compose up -d
```

> ⚠️ Always check the [self-hosted repo notices](https://github.com/stoatchat/self-hosted#notices) before updating for breaking changes.

## Voice Chat

Voice runs on **LiveKit** (WebRTC). The required ports are:
- `7881/tcp` — LiveKit signaling
- `50000-50100/udp` — WebRTC media

These are included in the Docker Compose setup and firewall rules above. Voice should work out of the box on all clients including iOS.

## Architecture

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│   Caddy      │────▶│  Stoat API   │────▶│  MongoDB    │
│  (reverse    │     │  (Rust)      │     └─────────────┘
│   proxy +    │     └──────────────┘
│   auto TLS)  │     ┌──────────────┐     ┌─────────────┐
│              │────▶│  Web Client  │     │  KeyDB      │
└─────────────┘     │  (Solid.js)  │     │  (Redis)    │
                    └──────────────┘     └─────────────┘
                    ┌──────────────┐     ┌─────────────┐
                    │  LiveKit     │     │  MinIO      │
                    │  (Voice)     │     │  (Files/S3) │
                    └──────────────┘     └─────────────┘
```

## Troubleshooting

### Can't connect from mobile apps
- Ensure your domain has valid HTTPS (Caddy handles this automatically)
- Check that ports 80 and 443 are open
- Verify the custom instance URL in the app matches your domain exactly

### Voice not working
- Check ports `7881/tcp` and `50000-50100/udp` are open
- Run `docker compose logs livekit` to check for errors
- On iOS, voice requires a valid HTTPS connection

### High memory usage
- MongoDB is the main consumer — consider adding swap space
- For <2GB RAM servers, you may need to tune MongoDB's wiredTiger cache

### Logs
```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f revolt-server
docker compose logs -f livekit
```

## Backup

```bash
# Stop services
docker compose down

# Backup MongoDB data
docker run --rm -v stoat_db:/data -v $(pwd)/backups:/backup alpine tar czf /backup/mongo-$(date +%F).tar.gz /data

# Restart
docker compose up -d
```

## Security Notes

- Always use HTTPS in production (Caddy does this by default)
- Change default secrets in `Revolt.toml` (generated config does this automatically)
- Consider enabling invite-only mode for private groups
- Keep Docker and the host OS updated
- Check [security advisories](https://github.com/stoatchat/self-hosted#security-advisories) regularly

## Links

- [Stoat Website](https://stoat.chat)
- [Self-Hosted Repo](https://github.com/stoatchat/self-hosted)
- [Backend Source](https://github.com/stoatchat/stoatchat)
- [Developer Docs](https://developers.revolt.chat)
- [Web Client Source](https://github.com/stoatchat/for-web)
- [iOS Client Source](https://github.com/stoatchat/for-ios)

## License

Deployment configs in this repo follow the upstream [Stoat self-hosted license](https://github.com/stoatchat/self-hosted/blob/main/LICENSE).

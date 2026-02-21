#!/usr/bin/env bash
set -euo pipefail

# Stoat Self-Hosted Quick Deploy Script
# Usage: ./deploy.sh <your.domain.com>

DOMAIN="${1:-}"

if [ -z "$DOMAIN" ]; then
  echo "Usage: ./deploy.sh <your.domain.com>"
  echo "Example: ./deploy.sh chat.example.com"
  exit 1
fi

echo "==> Stoat Self-Hosted Deploy"
echo "==> Domain: $DOMAIN"
echo ""

# Check Docker
if ! command -v docker &> /dev/null; then
  echo "❌ Docker not found. Install it first (see README.md)."
  exit 1
fi

if ! docker compose version &> /dev/null; then
  echo "❌ Docker Compose plugin not found. Install it first (see README.md)."
  exit 1
fi

# Clone Stoat self-hosted if not already present
if [ ! -d "stoat" ]; then
  echo "==> Cloning stoat self-hosted repo..."
  git clone https://github.com/stoatchat/self-hosted stoat
else
  echo "==> stoat/ directory already exists, pulling latest..."
  cd stoat && git pull && cd ..
fi

cd stoat

# Generate config
echo "==> Generating config for $DOMAIN..."
chmod +x ./generate_config.sh
./generate_config.sh "$DOMAIN"

echo ""
echo "==> Config generated! Review before launching:"
echo "    - stoat/Revolt.toml (server config)"
echo "    - stoat/.env.web (web client config)"
echo ""
echo "==> To start:"
echo "    cd stoat"
echo "    docker compose up -d"
echo ""
echo "==> Your instance will be at: https://$DOMAIN"

#!/usr/bin/env bash
set -euo pipefail

sudo apt-get update -qq
sudo apt-get install -y -qq sqlite3 curl unzip >/dev/null

if ! command -v n8n >/dev/null 2>&1; then
  npm install -g n8n --no-fund --no-audit
fi

if ! command -v rclone >/dev/null 2>&1; then
  curl -sL https://downloads.rclone.org/rclone-current-linux-amd64.zip -o /tmp/rclone.zip
  unzip -q /tmp/rclone.zip -d /tmp/rclone_ext
  sudo mv /tmp/rclone_ext/rclone-*-linux-amd64/rclone /usr/local/bin/rclone
  sudo chmod +x /usr/local/bin/rclone
  rm -rf /tmp/rclone.zip /tmp/rclone_ext
fi

if ! command -v cloudflared >/dev/null 2>&1; then
  curl -sL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -o /tmp/cloudflared
  sudo mv /tmp/cloudflared /usr/local/bin/cloudflared
  sudo chmod +x /usr/local/bin/cloudflared
fi
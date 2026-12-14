#!/usr/bin/env bash
set -euo pipefail

pkill -f "cloudflared tunnel" >/dev/null 2>&1 || true
pkill -f "n8n start" >/dev/null 2>&1 || true
sleep 1

mkdir -p "$HOME/.n8n" "$HOME/.config/rclone"

if [ -n "${RCLONE_CONF_B64:-}" ]; then
  printf '%s' "$RCLONE_CONF_B64" | base64 -d > "$HOME/.config/rclone/rclone.conf"
  if rclone lsf gdrive:AizenVault/n8n/database.sqlite >/dev/null 2>&1; then
    rclone copyto gdrive:AizenVault/n8n/database.sqlite "$HOME/.n8n/database.sqlite"
    echo "[n8n] Restored database.sqlite from Google Drive."
  fi
fi

# Start Cloudflare quick tunnel
rm -f /tmp/cloudflared.log
nohup cloudflared tunnel --url http://127.0.0.1:5678 </dev/null >/tmp/cloudflared.log 2>&1 &

TUNNEL_URL=""
for i in $(seq 1 30); do
  TUNNEL_URL=$(grep -oE 'https://[a-zA-Z0-9-]+\.trycloudflare\.com' /tmp/cloudflared.log | head -n 1 || true)
  if [ -n "$TUNNEL_URL" ]; then
    break
  fi
  sleep 1
done

if [ -z "$TUNNEL_URL" ]; then
  echo "[n8n] Failed to obtain trycloudflare.com URL" >&2
  cat /tmp/cloudflared.log >&2 || true
  exit 1
fi

echo "[n8n] Tunnel URL: $TUNNEL_URL"
if [ -f "$HOME/.config/rclone/rclone.conf" ]; then
  printf '%s\n' "$TUNNEL_URL" | rclone rcat gdrive:AizenVault/n8n/url.txt
fi

export N8N_HOST=0.0.0.0
export N8N_PORT=5678
export N8N_PROTOCOL=https
export WEBHOOK_URL="${TUNNEL_URL}/"
export N8N_EDITOR_BASE_URL="${TUNNEL_URL}/"
export N8N_SECURE_COOKIE=false
export N8N_DIAGNOSTICS_ENABLED=false
export N8N_PERSONALIZATION_ENABLED=false
export GENERIC_TIMEZONE=UTC

nohup n8n start </dev/null >/tmp/n8n.log 2>&1 &

for i in $(seq 1 45); do
  if curl -sf http://127.0.0.1:5678/healthz >/dev/null 2>&1; then
    echo "[n8n] Healthy at $TUNNEL_URL"
    break
  fi
  sleep 2
done

# Periodic SQLite backup loop to Google Drive
nohup bash -c '
while true; do
  sleep 120
  if [ -f "$HOME/.n8n/database.sqlite" ] && [ -f "$HOME/.config/rclone/rclone.conf" ]; then
    sqlite3 "$HOME/.n8n/database.sqlite" ".backup /tmp/n8n_backup.sqlite" 2>/dev/null || cp "$HOME/.n8n/database.sqlite" /tmp/n8n_backup.sqlite
    rclone copyto /tmp/n8n_backup.sqlite gdrive:AizenVault/n8n/database.sqlite >/dev/null 2>&1 || true
    rm -f /tmp/n8n_backup.sqlite
  fi
done
' </dev/null >/dev/null 2>&1 &
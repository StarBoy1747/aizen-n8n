#!/bin/sh
set -e

export N8N_PORT="${PORT:-5678}"
mkdir -p /home/node/.n8n /home/node/.config/rclone

if [ -n "${RCLONE_CONF_B64:-}" ]; then
  printf '%s' "$RCLONE_CONF_B64" | base64 -d > /home/node/.config/rclone/rclone.conf
  echo "[n8n-boot] Checking Google Drive for existing n8n database..."
  if rclone lsf gdrive:AizenVault/n8n/database.sqlite >/dev/null 2>&1; then
    rclone copyto gdrive:AizenVault/n8n/database.sqlite /home/node/.n8n/database.sqlite
    echo "[n8n-boot] Restored database.sqlite from Google Drive."
  else
    echo "[n8n-boot] No remote database.sqlite found; starting fresh."
  fi
fi

backup_db() {
  if [ -f /home/node/.n8n/database.sqlite ] && [ -f /home/node/.config/rclone/rclone.conf ]; then
    sqlite3 /home/node/.n8n/database.sqlite ".backup '/tmp/n8n_backup.sqlite'" 2>/dev/null || cp /home/node/.n8n/database.sqlite /tmp/n8n_backup.sqlite
    rclone copyto /tmp/n8n_backup.sqlite gdrive:AizenVault/n8n/database.sqlite >/dev/null 2>&1 || true
    rm -f /tmp/n8n_backup.sqlite
  fi
}

(
  while true; do
    sleep 180
    backup_db
  done
) &

n8n start &
N8N_PID=$!

trap 'backup_db; kill -TERM "$N8N_PID" 2>/dev/null; wait "$N8N_PID" 2>/dev/null; exit 0' TERM INT
wait "$N8N_PID"
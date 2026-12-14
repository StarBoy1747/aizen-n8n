#!/usr/bin/env bash
set -euo pipefail

export PATH="/usr/local/share/nvm/versions/node/v22.24.0/bin:/usr/local/share/npm-global/bin:/usr/local/bin:${PATH}"

pkill -f "n8n start" >/dev/null 2>&1 || true
sleep 1

mkdir -p "$HOME/.n8n"

CS_NAME="${CODESPACE_NAME:-$(hostname)}"
BASE_URL="https://${CS_NAME}-5678.app.github.dev"
export N8N_HOST=0.0.0.0
export N8N_PORT=5678
export N8N_PROTOCOL=https
export WEBHOOK_URL="${BASE_URL}/"
export N8N_EDITOR_BASE_URL="${BASE_URL}/"
export N8N_SECURE_COOKIE=false
export N8N_DIAGNOSTICS_ENABLED=false
export N8N_PERSONALIZATION_ENABLED=false
export GENERIC_TIMEZONE=UTC

nohup "$(command -v n8n)" start </dev/null >/tmp/n8n.log 2>&1 &

for i in $(seq 1 45); do
  if curl -sf http://127.0.0.1:5678/healthz >/dev/null 2>&1; then
    echo "[n8n] Healthy at $BASE_URL"
    exit 0
  fi
  sleep 2
done

echo "[n8n] Timed out waiting for /healthz" >&2
cat /tmp/n8n.log >&2 || true
exit 1
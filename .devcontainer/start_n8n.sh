#!/usr/bin/env bash
set -euo pipefail

mkdir -p "$HOME/.n8n"
sudo chown -R 1000:1000 "$HOME/.n8n"

BASE_URL="https://${CODESPACE_NAME}-5678.app.github.dev"

docker rm -f aizen-n8n >/dev/null 2>&1 || true
docker run -d --name aizen-n8n -p 5678:5678 \
  -v "$HOME/.n8n:/home/node/.n8n" \
  -e N8N_HOST=0.0.0.0 \
  -e N8N_PORT=5678 \
  -e N8N_PROTOCOL=https \
  -e WEBHOOK_URL="${BASE_URL}/" \
  -e N8N_EDITOR_BASE_URL="${BASE_URL}/" \
  -e N8N_SECURE_COOKIE=false \
  -e N8N_DIAGNOSTICS_ENABLED=false \
  -e N8N_PERSONALIZATION_ENABLED=false \
  -e GENERIC_TIMEZONE=UTC \
  docker.n8nio/n8n:latest >/tmp/n8n_docker.log 2>&1

for i in $(seq 1 45); do
  if curl -sf http://127.0.0.1:5678/healthz >/dev/null 2>&1; then
    echo "[n8n] Healthy at $BASE_URL"
    exit 0
  fi
  sleep 2
done

echo "[n8n] Timed out waiting for /healthz" >&2
docker logs aizen-n8n 2>&1 | tail -n 30 >&2 || true
exit 1
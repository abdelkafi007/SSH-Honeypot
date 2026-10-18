#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ensure directories exist
mkdir -p "$SCRIPT_DIR/logs" "$SCRIPT_DIR/downloads" "$SCRIPT_DIR/tty"

# Stop and remove existing container if running
if docker ps -a --format '{{.Names}}' | grep -Eq "^cowrie-honeypot$"; then
    echo "[!] Stopping and removing existing cowrie-honeypot container..."
    docker stop cowrie-honeypot >/dev/null 2>&1 || true
    docker rm cowrie-honeypot >/dev/null 2>&1 || true
fi

echo "[+] Starting Cowrie Honeypot on port 2222..."
docker run -d \
  --name cowrie-honeypot \
  --restart unless-stopped \
  -p 2222:2222 \
  -v "$SCRIPT_DIR/logs:/home/cowrie/cowrie-git/var/log/cowrie:Z" \
  -v "$SCRIPT_DIR/downloads:/home/cowrie/cowrie-git/var/lib/cowrie/downloads:Z" \
  -v "$SCRIPT_DIR/tty:/home/cowrie/cowrie-git/var/lib/cowrie/tty:Z" \
  cowrie-honeypot:custom

echo "[✓] Cowrie is now listening on 0.0.0.0:2222!"
echo "[*] Live logs: docker logs -f cowrie-honeypot"
echo "[*] JSON telemetry output: $SCRIPT_DIR/logs/cowrie.json"

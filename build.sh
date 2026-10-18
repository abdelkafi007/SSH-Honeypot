#!/usr/bin/env bash
set -e

echo "[+] Building custom Cowrie Honeypot Docker image..."
docker build -t cowrie-honeypot:custom .
echo "[+] Build complete: cowrie-honeypot:custom"

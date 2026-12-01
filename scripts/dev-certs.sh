#!/usr/bin/env bash
# Creates a locally trusted HTTPS certificate for Nginx using mkcert.
# Certificate and key stay local (git-ignored) in nginx/certs/.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v mkcert >/dev/null 2>&1; then
  echo "mkcert is required. Install it from https://github.com/FiloSottile/mkcert#installation" >&2
  exit 1
fi

CERT_DIR="nginx/certs"
mkdir -p "$CERT_DIR"

mkcert -install
mkcert -cert-file "$CERT_DIR/localhost.pem" \
  -key-file "$CERT_DIR/localhost-key.pem" \
  localhost 127.0.0.1 ::1

echo "Certificate written to $CERT_DIR/. Start the stack with: docker compose up --build"

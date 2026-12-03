#!/bin/sh
# Lets `docker compose up --build` start on a fresh clone (subject: one command).
# If nginx/certs/ has no certificate yet, create a self-signed one for localhost.
# The browser warns about it; ./scripts/dev-certs.sh replaces it with a trusted mkcert
# certificate. Existing files are never touched, even if invalid, so Nginx still reports them.
set -eu

DIR=/etc/nginx/certs
CERT="$DIR/localhost.pem"
KEY="$DIR/localhost-key.pem"

if [ -e "$CERT" ] || [ -e "$KEY" ]; then
  exit 0
fi

if ! touch "$DIR/.write-test" 2>/dev/null; then
  echo "40-default-cert: no certificate in $DIR and it is read-only; run ./scripts/dev-certs.sh" >&2
  exit 0
fi
rm -f "$DIR/.write-test"

openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=localhost" \
  -addext "subjectAltName=DNS:localhost,IP:127.0.0.1,IP:::1" \
  -keyout "$KEY" -out "$CERT" 2>/dev/null
# Give the files to the owner of the host folder, so dev-certs.sh can overwrite them.
chown "$(stat -c %u:%g "$DIR")" "$CERT" "$KEY"
chmod 600 "$KEY"
echo "40-default-cert: created a self-signed certificate in $DIR (browser will warn; run ./scripts/dev-certs.sh for a trusted one)"

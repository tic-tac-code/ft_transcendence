#!/usr/bin/env bash
# Compose startup smoke test (T007, extended by T013). Every scenario runs in its own
# isolated Compose project with temporary configuration and certificates, bounded waits,
# and non-secret diagnostics. It never touches the contributor's .env, certificates,
# containers, or volumes.
set -euo pipefail

cd "$(dirname "$0")/../.."
ROOT="$PWD"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/ft-compose-XXXXXX")"
WAIT_SECONDS="${WAIT_SECONDS:-120}"
HTTPS_PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
PROJECT=""
PROJECTS=()

cleanup() {
  for project in "${PROJECTS[@]:-}"; do
    [ -n "$project" ] || continue
    docker compose -p "$project" -f "$ROOT/compose.yaml" -f "$TMP/override.yaml" \
      --env-file "$TMP/test.env" down --volumes --remove-orphans >/dev/null 2>&1 || true
  done
  rm -rf "$TMP"
}
trap cleanup EXIT

compose() {
  docker compose -p "$PROJECT" -f "$ROOT/compose.yaml" -f "$TMP/override.yaml" \
    --env-file "$TMP/test.env" "$@"
}

fail() {
  echo "FAIL: $*" >&2
  compose ps -a >&2 || true
  compose logs --no-color --tail 20 migrate backend postgres nginx >&2 || true
  exit 1
}

new_project() { # new_project <name> <extra override yaml> [cert dir] [ro|rw]
  PROJECT="ft-startup-$1-$$"
  PROJECTS+=("$PROJECT")
  cat >"$TMP/override.yaml" <<YAML
services:
  nginx:
    ports: !override
      - 127.0.0.1:$HTTPS_PORT:443
    volumes:
      - $ROOT/nginx/conf.d:/etc/nginx/conf.d:ro
      - ${3:-$TMP/certs/valid}:/etc/nginx/certs:${4:-ro}
$2
YAML
}

# state <service> -> running | exited | created | restarting | missing
state() {
  local id
  id="$(compose ps -a -q "$1" 2>/dev/null | head -n1)"
  if [ -z "$id" ]; then echo missing; return; fi
  docker inspect -f '{{.State.Status}}' "$id"
}

exit_code() {
  docker inspect -f '{{.State.ExitCode}}' "$(compose ps -a -q "$1" | head -n1)"
}

wait_for() { # wait_for <description> <command...>
  local description="$1"
  shift
  local deadline=$((SECONDS + WAIT_SECONDS))
  until "$@"; do
    [ "$SECONDS" -lt "$deadline" ] || fail "timed out waiting for: $description"
    sleep 1
  done
}

migrate_exited() { [ "$(state migrate)" = exited ]; }
backend_running() { [ "$(state backend)" = running ]; }
postgres_running() { [ "$(state postgres)" = running ]; }

# GET https://localhost:$HTTPS_PORT<path> with TLS verification against the supplied trust anchor.
https_get() {
  curl --fail --silent --show-error --max-time 5 --cacert "${2:-$TMP/certs/ca.pem}" \
    --resolve "localhost:$HTTPS_PORT:127.0.0.1" "https://localhost:$HTTPS_PORT$1"
}

expect_health() {
  local body
  body="$(https_get "$@")" || return 1
  [ "$body" = '{"status":"ok"}' ]
}

# --- Fixtures -----------------------------------------------------------------------

mkdir -p "$TMP/ca" "$TMP/certs"
cat >"$TMP/test.env" <<ENV
POSTGRES_USER=startup_test
POSTGRES_PASSWORD=startup-test-password
POSTGRES_DB=startup_test
ENV

openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=ft-test-ca" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -keyout "$TMP/ca/ca-key.pem" -out "$TMP/certs/ca.pem" >/dev/null 2>&1
cp "$TMP/certs/ca.pem" "$TMP/ca/ca.pem"
: >"$TMP/ca/index.txt"
echo 1000 >"$TMP/ca/serial"
cat >"$TMP/ca/ca.cnf" <<CNF
[ca]
default_ca = ca_default
[ca_default]
database = $TMP/ca/index.txt
new_certs_dir = $TMP/ca
serial = $TMP/ca/serial
default_md = sha256
policy = policy_any
unique_subject = no
certificate = $TMP/ca/ca.pem
private_key = $TMP/ca/ca-key.pem
[policy_any]
commonName = supplied
CNF

utc() { python3 -c "import datetime as d,sys; print((d.datetime.now(d.timezone.utc)+d.timedelta(days=int(sys.argv[1]))).strftime('%Y%m%d%H%M%SZ'))" "$1"; }

make_leaf() { # make_leaf <dir> <dns name> <start offset days> <end offset days>
  local dir="$1"
  mkdir -p "$dir"
  openssl req -newkey rsa:2048 -nodes -subj "/CN=$2" \
    -keyout "$dir/localhost-key.pem" -out "$dir/leaf.csr" >/dev/null 2>&1
  printf 'subjectAltName=DNS:%s\n' "$2" >"$dir/ext.cnf"
  openssl ca -batch -config "$TMP/ca/ca.cnf" -startdate "$(utc "$3")" -enddate "$(utc "$4")" \
    -in "$dir/leaf.csr" -extfile "$dir/ext.cnf" -out "$dir/localhost.pem" -notext >/dev/null 2>&1
  rm -f "$dir/leaf.csr" "$dir/ext.cnf"
}

make_leaf "$TMP/certs/valid" localhost -1 1
make_leaf "$TMP/certs/expired" localhost -10 -5
make_leaf "$TMP/certs/mismatched" other.example.test -1 1
mkdir -p "$TMP/certs/missing" "$TMP/certs/malformed"
echo "not a certificate" >"$TMP/certs/malformed/localhost.pem"
echo "not a key" >"$TMP/certs/malformed/localhost-key.pem"

# --- Scenario 1: delayed database, ordering, health, repeat startup ------------------

echo "==> Check 1: delayed database readiness holds the migration job"
new_project order "  postgres:
    command: ['sh', '-c', 'sleep 20; exec docker-entrypoint.sh postgres']"
# `up -d` blocks on the health-gated dependencies, so run it in the background.
compose up -d --build >"$TMP/up.log" 2>&1 &
UP_PID=$!
wait_for "postgres container to start" postgres_running
sleep 8
[ "$(state migrate)" != exited ] || fail "migration ran before the database was ready"
[ "$(state backend)" != running ] || fail "backend started before migration finished"

echo "==> Check 2: successful deployment precedes backend startup"
wait_for "migration job to exit" migrate_exited
[ "$(exit_code migrate)" = 0 ] || fail "initial no-op migration deployment failed"
wait_for "backend to start" backend_running
wait "$UP_PID" || fail "compose up failed"

echo "==> Check 3: HTTPS health endpoints respond with the contract bodies"
wait_for "liveness over HTTPS" expect_health /api/health/live
wait_for "readiness over HTTPS" expect_health /api/health/ready

echo "==> Check 4: repeat startup without schema changes succeeds"
compose down --remove-orphans >/dev/null 2>&1
compose up -d --wait >/dev/null 2>&1 || fail "repeat startup failed"
[ "$(exit_code migrate)" = 0 ] || fail "repeat migration deployment failed"
wait_for "readiness after restart" expect_health /api/health/ready
compose down --volumes --remove-orphans >/dev/null 2>&1

# --- Scenario 2: failed migration ----------------------------------------------------

echo "==> Check 5: a failed migration prevents backend startup"
new_project failmig "  migrate:
    command: ['sh', '-c', 'echo migration failed; exit 1']"
if compose up -d --build >/dev/null 2>&1; then fail "compose up succeeded despite a failed migration"; fi
wait_for "migration job to exit" migrate_exited
[ "$(exit_code migrate)" != 0 ] || fail "failing migration reported success"
sleep 5
[ "$(state backend)" != running ] || fail "backend started after a failed migration"
compose down --volumes --remove-orphans >/dev/null 2>&1

# --- Scenario 3: certificates --------------------------------------------------------

for bad in missing malformed; do
  echo "==> Check 6: $bad certificates in a read-only mount prevent HTTPS serving with a diagnostic"
  new_project "cert-$bad" "" "$TMP/certs/$bad"
  compose up -d --build >/dev/null 2>&1 || true
  nginx_diagnosed() {
    local logs
    logs="$(compose logs --no-color nginx 2>&1)" || true
    grep -Eq 'emerg|cannot load certificate|PEM_read' <<<"$logs"
  }
  wait_for "an nginx certificate diagnostic" nginx_diagnosed
  if https_get /api/health/live >/dev/null 2>&1; then fail "HTTPS served with $bad certificate"; fi
  nginx_diagnosed \
    || fail "no actionable nginx diagnostic for $bad certificate"
  compose down --volumes --remove-orphans >/dev/null 2>&1
done

for bad in expired mismatched; do
  echo "==> Check 7: $bad certificate fails normal TLS verification"
  new_project "cert-$bad" "" "$TMP/certs/$bad"
  compose up -d --build >/dev/null 2>&1 || fail "stack did not start with $bad certificate"
  sleep 5
  if https_get /api/health/live >/dev/null 2>&1; then fail "$bad certificate passed TLS verification"; fi
  # Confirm Nginx is serving TLS, so the failure above is verification, not availability.
  curl --silent --insecure --max-time 5 --resolve "localhost:$HTTPS_PORT:127.0.0.1" \
    "https://localhost:$HTTPS_PORT/api/health/live" >/dev/null \
    || fail "Nginx is not serving TLS with the $bad certificate"
  compose down --volumes --remove-orphans >/dev/null 2>&1
done

# --- Scenario 4: default Compose configuration and first start ----------------------

echo "==> Check 8: only Nginx publishes HTTPS and its certificate directory is writable"
docker compose -f "$ROOT/compose.yaml" --env-file "$TMP/test.env" config --format json \
  >"$TMP/rendered.json" || fail "could not render compose.yaml"
python3 - "$TMP/rendered.json" <<'PY' || fail "unexpected port or certificate mount in compose.yaml"
import json, sys
services = json.load(open(sys.argv[1]))["services"]
published = {name: svc["ports"] for name, svc in services.items() if svc.get("ports")}
assert list(published) == ["nginx"], f"services with host ports: {list(published)}"
ports = published["nginx"]
assert len(ports) == 1 and int(ports[0]["target"]) == 443, f"nginx ports: {ports}"
# The isolated fixture below must not hide a read-only mount in the default configuration.
certs = next((v for v in services["nginx"]["volumes"] if v["target"] == "/etc/nginx/certs"), {})
assert certs.get("type") == "bind" and not certs.get("read_only"), "expected a writable Nginx certificate bind mount"
PY
if grep -Eq 'listen +(\[::\]:)?80\b' "$ROOT"/nginx/conf.d/*.conf; then
  fail "Nginx listens for plaintext HTTP"
fi

echo "==> Check 9: first start generates a certificate and serves the application over HTTPS"
mkdir "$TMP/certs/fallback"
fallback_cert="$TMP/certs/fallback/localhost.pem"
new_project cert-fallback "" "$TMP/certs/fallback" rw
compose up -d --build || fail "compose up failed with an empty certificate directory"
wait_for "Nginx to generate its fallback certificate" test -s "$fallback_cert"
wait_for "frontend over HTTPS with the fallback certificate" https_get / "$fallback_cert" >/dev/null
wait_for "database readiness over HTTPS with the fallback certificate" \
  expect_health /api/health/ready "$fallback_cert"
compose down --volumes --remove-orphans >/dev/null 2>&1

echo "PASS: compose startup checks"

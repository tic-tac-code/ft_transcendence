#!/usr/bin/env bash
# Persistence test (T014): data written to PostgreSQL survives a service restart because
# the named volume is kept. Uses an isolated Compose project (and therefore an isolated
# named volume) with a disposable test-only table; the contributor's stack and volume are
# never touched, and the product schema is unchanged.
set -euo pipefail

cd "$(dirname "$0")/../.."
ROOT="$PWD"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/ft-compose-XXXXXX")"
PROJECT="ft-persistence-$$"
WAIT_SECONDS="${WAIT_SECONDS:-120}"

cat >"$TMP/test.env" <<ENV
POSTGRES_USER=persist_test
POSTGRES_PASSWORD=persist-test-password
POSTGRES_DB=persist_test
ENV

# No published ports and no certificate needed: only postgres is started.
compose() {
  docker compose -p "$PROJECT" -f "$ROOT/compose.yaml" --env-file "$TMP/test.env" "$@"
}

cleanup() {
  compose down --volumes --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$TMP"
}
trap cleanup EXIT

fail() {
  echo "FAIL: $*" >&2
  compose ps -a >&2 || true
  compose logs --no-color --tail 20 postgres >&2 || true
  exit 1
}

psql_exec() {
  compose exec -T postgres psql -U persist_test -d persist_test -v ON_ERROR_STOP=1 -tA -c "$1"
}

wait_ready() {
  local deadline=$((SECONDS + WAIT_SECONDS))
  until compose exec -T postgres pg_isready -U persist_test -d persist_test >/dev/null 2>&1; do
    [ "$SECONDS" -lt "$deadline" ] || fail "timed out waiting for PostgreSQL"
    sleep 1
  done
}

echo "==> Start PostgreSQL and write test data"
compose up -d postgres >/dev/null 2>&1 || fail "could not start postgres"
wait_ready
psql_exec "CREATE TABLE persistence_check (value text NOT NULL)" >/dev/null
psql_exec "INSERT INTO persistence_check VALUES ('survives-restart')" >/dev/null

echo "==> Stop and recreate the container, keeping the named volume"
compose stop postgres >/dev/null 2>&1
compose rm -f postgres >/dev/null 2>&1
compose up -d postgres >/dev/null 2>&1 || fail "could not restart postgres"
wait_ready

value="$(psql_exec "SELECT value FROM persistence_check")"
[ "$value" = "survives-restart" ] || fail "test data did not survive the restart"

echo "PASS: data persisted across a restart"

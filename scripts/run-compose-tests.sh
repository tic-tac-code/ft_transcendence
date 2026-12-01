#!/usr/bin/env bash
# Runs the Compose-backed integration scripts sequentially: they share Docker resources.
set -euo pipefail

cd "$(dirname "$0")/.."

# Colima and Docker Desktop on macOS only share the home directory with the VM, so bind-mounted
# test fixtures must not live under /var/folders.
if [ "$(uname)" = Darwin ] && [ -z "${FT_TEST_TMPDIR:-}" ]; then
  FT_TEST_TMPDIR="$HOME/.cache/ft-transcendence-tests"
fi
if [ -n "${FT_TEST_TMPDIR:-}" ]; then
  mkdir -p "$FT_TEST_TMPDIR"
  export TMPDIR="$FT_TEST_TMPDIR"
fi

shopt -s nullglob
scripts=(tests/integration/*.sh)
if [ ${#scripts[@]} -eq 0 ]; then
  echo "No Compose integration scripts found."
  exit 0
fi

for script in "${scripts[@]}"; do
  echo "==> $script"
  bash "$script"
done

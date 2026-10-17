#!/usr/bin/env bash
# Run the lens harness under the machine-wide browser lock.
#
#   ./tool/lens_check.sh [buildDir] [port] [outDir] [ablatedBuildDir]
#
# `capture_nav_lens.mjs` drives Chrome on a fixed debug port and serves two
# builds on fixed HTTP ports, so it is not concurrency-safe with the other
# browser harnesses — which is what `tool/verify_web.sh`'s lock is for. This runs
# it under the same lock rather than under a second one of its own, so a lens run
# and a `verify_web.sh` run cannot attach to each other's browser. The lock is
# waited for, never removed: a lock held by someone else is a reason to wait.

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR"

LOCK="${TMPDIR:-/tmp}/synapse-verify-web.lock"
held=0
for _ in $(seq 1 150); do
  if mkdir "$LOCK" 2>/dev/null; then
    held=1
    trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT
    break
  fi
  sleep 2
done

if [[ "$held" -ne 1 ]]; then
  echo "error: another browser verification has held the lock for 5 minutes" >&2
  echo "       if nothing is running, remove $LOCK" >&2
  exit 1
fi

node tool/capture_nav_lens.mjs "$@"

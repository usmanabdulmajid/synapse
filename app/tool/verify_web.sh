#!/usr/bin/env bash
# Run both browser harnesses, one at a time across the whole machine.
#
#   ./tool/verify_web.sh
#
# Why a lock and not a cleverer port: each harness picks a fixed HTTP port for the
# static server *and* drives Chrome on a fixed debug port. Running two at once does
# not merely risk an `EADDRINUSE` — the second can attach to the first's browser and
# then report on a page it did not load, which is worse than failing. Ports could be
# made dynamic; the shared debug port could not be fixed as easily, so the honest
# answer is that this check is not concurrency-safe and should not pretend to be.
#
# This matters because the integration gate runs it, and tickets are implemented in
# parallel worktrees. A false "not green" is its own kind of damage: it teaches you
# to distrust the gate.
#
# The lock is machine-wide rather than per-worktree on purpose — the collision is
# between worktrees, so a per-worktree lock would not help.

set -euo pipefail

# Which checkout to verify. Defaults to this script's own, but the integration gate
# passes a branch's app directory explicitly: the gate runs from a worktree that may
# predate this script, so it always invokes the copy in main and points it at the
# branch's build. Both harnesses are then main's, which is what you want — the
# question under test is the branch's code, not its copy of the harness.
APP_DIR="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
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

export DART_SUPPRESS_ANALYTICS=true CI=true

flutter build web --release >/dev/null
node tool/verify_web_url.mjs
node tool/verify_static_host_fallback.mjs

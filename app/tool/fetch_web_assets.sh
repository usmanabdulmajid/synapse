#!/usr/bin/env bash
# Fetches the two files the web build cannot run without, and verifies them.
#
#   ./tool/fetch_web_assets.sh          # verify what is present, download if missing
#   ./tool/fetch_web_assets.sh --check  # verify only, never write
#   ./tool/fetch_web_assets.sh --force  # re-download regardless
#
# Why this exists: a browser has no sqlite3 of its own, so drift on the web needs
# a WebAssembly build of sqlite3 and a worker script. `drift_flutter` refuses to
# guess where they are — without them the web build *compiles* and then throws
# the moment it opens the database. That failure mode looks like a broken app
# rather than two missing files, which is exactly why this script is here.
#
# The versions must match the `drift` version in `app/pubspec.lock`. Drift
# publishes a `drift_worker.js` and a `sqlite3.wasm` per release for this.
#
# The files are committed, so a fresh clone does not need this script. It exists
# to refresh them when drift is upgraded, and to verify a clone's copies are
# intact.

set -euo pipefail

cd "$(dirname "$0")/.."

# Pinned to the drift version in pubspec.lock. Bump both together.
DRIFT_VERSION="2.35.1"
RELEASE="https://github.com/simolus3/drift/releases/download/drift-${DRIFT_VERSION}"

# Expected SHA-256. A mismatch means the download is corrupt or the release
# asset changed, either of which should stop the build rather than surface later
# as a runtime database error.
declare -a NAMES=(sqlite3.wasm drift_worker.js)
declare -a HASHES=(
  "fbcd2e8214f9231ea961e1b7706a22dd1194cfbfe6f26f13841b5aa7a0be1a1f"
  "fe5f13be0526f78293796aefb9a29d3823a2dbdbf1bccd3f0faeb90eaaafd72a"
)

FORCE=0
CHECK=0
case "${1:-}" in
  --force) FORCE=1 ;;
  --check) CHECK=1 ;;
  "") ;;
  *)
    echo "Usage: $0 [--check | --force]" >&2
    exit 2
    ;;
esac

verify() {
  local file="$1" expected="$2" actual
  actual="$(shasum -a 256 "$file" | awk '{print $1}')"
  [[ "$actual" == "$expected" ]]
}

status=0
for i in "${!NAMES[@]}"; do
  name="${NAMES[$i]}"
  expected="${HASHES[$i]}"
  target="web/${name}"

  if [[ ! -f "$target" ]]; then
    if [[ $CHECK -eq 1 ]]; then
      echo "MISSING   web/${name}" >&2
      status=1
      continue
    fi
  fi

  if [[ -f "$target" && $FORCE -eq 0 ]]; then
    if verify "$target" "$expected"; then
      echo "ok        web/${name}"
      continue
    fi
    if [[ $CHECK -eq 1 ]]; then
      echo "MISMATCH  web/${name}" >&2
      status=1
      continue
    fi
    echo "MISMATCH  web/${name} — re-downloading"
  fi

  echo "fetch     web/${name} (drift ${DRIFT_VERSION})"
  curl -fsSL -o "$target.tmp" "${RELEASE}/${name}" || {
    echo "FAILED to download ${name}" >&2
    rm -f "$target.tmp"
    status=1
    continue
  }

  if verify "$target.tmp" "$expected"; then
    mv "$target.tmp" "$target"
    echo "ok        web/${name}"
  else
    echo "CHECKSUM MISMATCH for ${name}:" >&2
    echo "  expected ${expected}" >&2
    echo "  got      $(shasum -a 256 "$target.tmp" | awk '{print $1}')" >&2
    echo "If drift was upgraded, update DRIFT_VERSION and the hash above." >&2
    rm -f "$target.tmp"
    status=1
  fi
done

exit "$status"

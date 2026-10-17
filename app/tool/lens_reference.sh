#!/usr/bin/env bash
# Build the two bundles `capture_nav_lens.mjs` measures between.
#
#   ./tool/lens_reference.sh [appDir]
#
# The lens check is a difference, so it needs the same app twice: once as it
# ships, and once with the bar's four glass layers lifted, which leaves the page
# behind the bar its own pixels. `lensAblated` is a `const bool.fromEnvironment`,
# so the two are **one source** and the second is a rebuild with one extra
# define — there is no second widget, no second branch to keep in step, and no
# way for the ablated build to drift from the shipped one.
#
#   flutter build web --release --no-web-resources-cdn
#   flutter build web --release --no-web-resources-cdn \
#     --dart-define=synapse.lens.ablate=true
#
# ## Why `--no-web-resources-cdn` is not optional
#
# Without it the release build fetches CanvasKit from `gstatic.com` at run time.
# A network interruption then leaves a **blank page** — and a blank page behind
# the bar is indistinguishable from a backdrop the glass has washed out. Both of
# ticket 0047's failing runs were that, and the first one was written down as
# "cards are mostly empty paper" before the owner found the network. A build
# that carries its own engine cannot fail that way, so both builds here are
# offline and the harness says so in its own documentation.
#
# The ablated build goes to a sibling of `build/web` rather than over it, so the
# build the other harnesses load is never the ablated one by accident. That
# mistake is silent: an ablated bundle passes the URL and fallback checks and
# looks like a working app with no glass.

set -euo pipefail

APP_DIR="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$APP_DIR"

export DART_SUPPRESS_ANALYTICS=true CI=true

BUILD_DIR="$APP_DIR/build/web"
ABLATED_DIR="$APP_DIR/build/web-ablated"

echo "building $BUILD_DIR (the shipped glass, offline)"
flutter build web --release --no-web-resources-cdn

echo "building $ABLATED_DIR (the glass lifted, offline)"
flutter build web --release --no-web-resources-cdn \
  --dart-define=synapse.lens.ablate=true \
  --output="$ABLATED_DIR"

echo
echo "wrote $BUILD_DIR and $ABLATED_DIR"
echo "now run:  node tool/capture_nav_lens.mjs"

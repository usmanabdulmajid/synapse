#!/usr/bin/env bash
# Build the ablated twin that `capture_nav_lens.mjs` measures against.
#
#   ./tool/lens_reference.sh [appDir]
#
# The lens check needs the same app twice: once as it ships, and once with
# `SynapseGlass.enabled` true, which removes the blur and the fill and leaves the
# page behind the bar its own pixels. `enabled` is a `const bool.fromEnvironment`,
# so the two are the same source and the second one is a rebuild with one define
# — there is no second widget and no second branch to keep in step.
#
# The output goes to a sibling of `build/web` rather than over it, so the build
# the other harnesses load is never the ablated one by accident. That mistake is
# silent: an ablated bundle passes the URL and fallback checks and looks like a
# working app with no glass.

set -euo pipefail

APP_DIR="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$APP_DIR"

export DART_SUPPRESS_ANALYTICS=true CI=true

TARGET="$(dirname "$APP_DIR/build/web")/$(basename "$APP_DIR/build/web")-ablated"

# `--no-web-resources-cdn` matters: without it the app fetches CanvasKit from
# gstatic at run time, and a network interruption then reads as a glass that
# shows nothing. The build it is compared against must use the same flag.
flutter build web --release \
  --no-web-resources-cdn \
  --dart-define=synapse.glass=true \
  --output="$TARGET"

echo "wrote $TARGET"

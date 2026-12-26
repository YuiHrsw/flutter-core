#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build/macos"

"$ROOT/tool/build_macos.sh" "$@" >/dev/null

if [[ -n "${DART:-}" ]]; then
  DART_BIN="$DART"
else
  DART_BIN="$(command -v dart)"
fi
if [[ -x "$(dirname "$DART_BIN")/cache/dart-sdk/bin/dart" ]]; then
  DART_BIN="$(dirname "$DART_BIN")/cache/dart-sdk/bin/dart"
fi
DART_DIR="$(cd "$(dirname "$DART_BIN")" && pwd)"
RUNTIME="${DART_AOT_RUNTIME:-$DART_DIR/dartaotruntime}"

exec "$BUILD/flutter_core_host" "$RUNTIME" "$BUILD/app.aot"

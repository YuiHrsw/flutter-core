#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build/macos"
APP_DIR="${1:-${APP_DIR:-$ROOT/example}}"
APP_DIR="$(cd "$APP_DIR" && pwd)"
export PUB_CACHE="${PUB_CACHE:-$ROOT/.pub-cache}"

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

if [[ ! -x "$DART_BIN" ]]; then
  echo "dart executable not found: $DART_BIN" >&2
  exit 1
fi
if [[ ! -x "$RUNTIME" ]]; then
  echo "dartaotruntime not found: $RUNTIME" >&2
  exit 1
fi

mkdir -p "$BUILD"
cp "$ROOT/assets/fonts/MaterialSymbolsRounded.ttf" \
  "$BUILD/MaterialSymbolsRounded.ttf"

clang -dynamiclib -fobjc-arc -O2 -g -mmacosx-version-min=13.0 \
  -framework Cocoa -framework Metal -framework QuartzCore \
  -framework CoreText -framework CoreGraphics -framework Foundation \
  -framework WebKit \
  -o "$BUILD/libflutter_core_macos.dylib" \
  "$ROOT/native/macos/fc_macos.m" \
  "$ROOT/native/macos/fc_metal.m" \
  "$ROOT/native/macos/fc_menu_system.m" \
  "$ROOT/native/macos/fc_platform_view.m" \
  "$ROOT/native/macos/fc_webview.m" \
  "$ROOT/native/macos/fc_text.m"

clang -fobjc-arc -O2 -g -mmacosx-version-min=13.0 \
  -I "$ROOT/native" \
  -L "$BUILD" -lflutter_core_macos \
  -Wl,-rpath,@executable_path \
  -o "$BUILD/flutter_core_host" \
  "$ROOT/native/macos/host.m"

(
  cd "$APP_DIR"
  "$DART_BIN" pub get >/dev/null
  "$DART_BIN" compile aot-snapshot lib/main.dart -o "$BUILD/app.aot"
)

printf 'host=%s\nruntime=%s\nsnapshot=%s\n' \
  "$BUILD/flutter_core_host" "$RUNTIME" "$BUILD/app.aot"

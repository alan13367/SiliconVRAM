#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="SiliconVRAM"
BUNDLE_ID="com.siliconvram.app"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
DERIVED_DATA="$ROOT_DIR/DerivedData"
APP_BINARY="$APP_BUNDLE/Contents/MacOS/$APP_NAME"

cd "$ROOT_DIR"
pkill -x "$APP_NAME" >/dev/null 2>&1 || true

xcodegen generate

build_settings=()
if [[ -n "${DEVELOPMENT_TEAM:-}" ]]; then
  build_settings+=("DEVELOPMENT_TEAM=${DEVELOPMENT_TEAM}")
fi

xcodebuild \
  -project SiliconVRAM.xcodeproj \
  -scheme SiliconVRAM \
  -configuration Debug \
  -derivedDataPath "$DERIVED_DATA" \
  "${build_settings[@]}" \
  clean \
  build

rm -rf "$APP_BUNDLE"
/usr/bin/ditto \
  "$DERIVED_DATA/Build/Products/Debug/$APP_NAME.app" \
  "$APP_BUNDLE"

open_app() {
  /usr/bin/open -n "$APP_BUNDLE"
}

case "$MODE" in
  run)
    open_app
    ;;
  --debug|debug)
    lldb -- "$APP_BINARY"
    ;;
  --logs|logs)
    open_app
    /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
    ;;
  --telemetry|telemetry)
    open_app
    /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
    ;;
  --verify|verify)
    open_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  *)
    echo "usage: $0 [run|--debug|--logs|--telemetry|--verify]" >&2
    exit 2
    ;;
esac

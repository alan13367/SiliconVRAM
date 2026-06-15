#!/usr/bin/env bash
set -euo pipefail

APP_NAME="SiliconVRAM"
VERSION="${VERSION:-1.0.0}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build/release"
OUTPUT_DIR="$ROOT_DIR/release"
DERIVED_DATA="$BUILD_DIR/DerivedData"
APP_PATH="$BUILD_DIR/$APP_NAME.app"
ZIP_PATH="$OUTPUT_DIR/$APP_NAME-v$VERSION-macos.zip"
CHECKSUM_PATH="$ZIP_PATH.sha256"

: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to your Apple Developer team ID.}"
: "${CODE_SIGN_IDENTITY:?Set CODE_SIGN_IDENTITY to a Developer ID Application identity.}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a notarytool keychain profile.}"

if [[ "$CODE_SIGN_IDENTITY" != Developer\ ID\ Application:* ]]; then
  echo "CODE_SIGN_IDENTITY must be a Developer ID Application identity." >&2
  exit 1
fi

cd "$ROOT_DIR"
rm -rf "$BUILD_DIR" "$OUTPUT_DIR"
mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"

xcodegen generate
xcodebuild \
  -project SiliconVRAM.xcodeproj \
  -scheme SiliconVRAM \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$CODE_SIGN_IDENTITY" \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  "OTHER_CODE_SIGN_FLAGS=--timestamp" \
  clean \
  build

/usr/bin/ditto \
  "$DERIVED_DATA/Build/Products/Release/$APP_NAME.app" \
  "$APP_PATH"

/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP_PATH"

if ! /usr/bin/codesign -dv --verbose=4 "$APP_PATH" 2>&1 \
  | /usr/bin/grep -q "Authority=Developer ID Application:"; then
  echo "The release app is not signed with Developer ID Application." >&2
  exit 1
fi

/usr/bin/ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"
xcrun notarytool submit \
  "$ZIP_PATH" \
  --keychain-profile "$NOTARY_PROFILE" \
  --wait

xcrun stapler staple "$APP_PATH"
xcrun stapler validate "$APP_PATH"
/usr/sbin/spctl --assess --type execute --verbose=2 "$APP_PATH"

rm -f "$ZIP_PATH"
/usr/bin/ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

(
  cd "$OUTPUT_DIR"
  /usr/bin/shasum -a 256 "$(basename "$ZIP_PATH")" \
    > "$(basename "$CHECKSUM_PATH")"
)

echo "Created:"
echo "  $ZIP_PATH"
echo "  $CHECKSUM_PATH"

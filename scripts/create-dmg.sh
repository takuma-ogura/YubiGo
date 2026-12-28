#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
source "$SCRIPT_DIR/product.sh"
APP_NAME="$PRODUCT_NAME"
cd "$PROJECT_DIR"
BUILD_DIR="${BUILD_DIR:-.build/release}"
APP_DIR="${APP_DIR:-$BUILD_DIR/$APP_NAME.app}"
PLIST_PATH="$APP_DIR/Contents/Info.plist"

validate_release_app "$APP_DIR"

PACKAGED_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST_PATH")"
if [ -n "${VERSION:-}" ] && [ "$VERSION" != "$PACKAGED_VERSION" ]; then
    echo "Error: VERSION=${VERSION} とアプリのバージョン ${PACKAGED_VERSION} が一致しません。" >&2
    exit 1
fi
VERSION="$PACKAGED_VERSION"
DMG_PATH="$BUILD_DIR/$APP_NAME-$VERSION.dmg"

STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/metal-dmg.XXXXXX")"
OUTPUT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/metal-dmg-output.XXXXXX")"
trap 'rm -rf -- "$STAGING_DIR" "$OUTPUT_DIR"' EXIT
cp -R "$APP_DIR" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

OUTPUT_PATH="$OUTPUT_DIR/$APP_NAME-$VERSION.dmg"
if diskutil image create from --help >/dev/null 2>&1; then
    diskutil image create from \
        --volumeName "$APP_NAME" \
        --format UDZO \
        "$STAGING_DIR" \
        "$OUTPUT_PATH"
else
    hdiutil create \
        -volname "$APP_NAME" \
        -srcfolder "$STAGING_DIR" \
        -ov \
        -format UDZO \
        "$OUTPUT_PATH"
fi
mv -f "$OUTPUT_PATH" "$DMG_PATH"

echo "Created: ${DMG_PATH} (v${VERSION})"

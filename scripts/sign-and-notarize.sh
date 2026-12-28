#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

source "$SCRIPT_DIR/product.sh"
APP_NAME="$PRODUCT_NAME"
cd "$PROJECT_DIR"
BUILD_DIR="${BUILD_DIR:-.build/release}"
APP_DIR="${APP_DIR:-$BUILD_DIR/$APP_NAME.app}"
ENTITLEMENTS="$PROJECT_DIR/Sources/YubiGoApp/YubiGo.entitlements"
PLIST_PATH="$APP_DIR/Contents/Info.plist"

# 必須環境変数
SIGN_IDENTITY="${SIGN_IDENTITY:?SIGN_IDENTITY を設定してください (例: \"Developer ID Application: Your Name (TEAMID)\")}"
NOTARY_PROFILE="${NOTARY_PROFILE:?NOTARY_PROFILE を設定してください (xcrun notarytool store-credentials で作成したプロファイル名)}"

if [ "$SIGN_IDENTITY" = "-" ]; then
    echo "Error: 公開版ではアドホック署名を使用できません。" >&2
    exit 1
fi

validate_release_app "$APP_DIR"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST_PATH")"
if ! [[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]]; then
    echo "Error: アプリのバージョンが不正です: ${VERSION}" >&2
    exit 1
fi
FINAL_DMG_PATH="$BUILD_DIR/$APP_NAME-$VERSION.dmg"
FINAL_DIR="$(dirname "$FINAL_DMG_PATH")"
mkdir -p "$FINAL_DIR"
NOTARY_DIR="$(mktemp -d "$FINAL_DIR/.metal-notary.XXXXXX")"
trap 'rm -rf -- "$NOTARY_DIR"' EXIT
STAGED_APP="$NOTARY_DIR/$APP_NAME.app"
STAGED_DMG="$NOTARY_DIR/$APP_NAME-$VERSION.dmg"
NOTARY_RESULT_PATH="$NOTARY_DIR/notary-result.json"

cp -R "$APP_DIR" "$STAGED_APP"

echo "=== コード署名 ==="
codesign --force --sign "$SIGN_IDENTITY" \
    --options=runtime \
    --timestamp \
    --entitlements "$ENTITLEMENTS" \
    "$STAGED_APP"

echo "=== 署名検証 ==="
codesign --verify --deep --strict --verbose=2 "$STAGED_APP"

echo "=== DMG 作成 ==="
BUILD_DIR="$NOTARY_DIR" APP_DIR="$STAGED_APP" VERSION="$VERSION" \
    bash "$SCRIPT_DIR/create-dmg.sh"

echo "=== DMG 署名 ==="
codesign --force --sign "$SIGN_IDENTITY" --timestamp "$STAGED_DMG"

echo "=== 公証提出 ==="
xcrun notarytool submit "$STAGED_DMG" \
    --keychain-profile "$NOTARY_PROFILE" \
    --wait \
    --output-format json > "$NOTARY_RESULT_PATH"
NOTARY_STATUS="$(plutil -extract status raw -o - "$NOTARY_RESULT_PATH" 2>/dev/null || true)"
if [ "$NOTARY_STATUS" != "Accepted" ]; then
    echo "Error: 公証がAcceptedになりませんでした。" >&2
    cat "$NOTARY_RESULT_PATH" >&2
    exit 1
fi

echo "=== Staple ==="
xcrun stapler staple "$STAGED_DMG"
xcrun stapler validate "$STAGED_DMG"
codesign --verify --strict --verbose=2 "$STAGED_DMG"

echo "=== 最終検証 ==="
spctl --assess --type open --context context:primary-signature --verbose=4 "$STAGED_DMG"

mv -f "$STAGED_DMG" "$FINAL_DMG_PATH"

echo "署名・公証完了: ${FINAL_DMG_PATH} (v${VERSION})"

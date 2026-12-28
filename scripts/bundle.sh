#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

source "$SCRIPT_DIR/product.sh"
APP_NAME="${APP_NAME:-$PRODUCT_NAME}"
BINARY_NAME="YubiGoApp"
BUNDLE_ID="${BUNDLE_ID:-$PRODUCT_BUNDLE_ID}"
CONFIGURATION="${CONFIGURATION:-release}"
BUILD_DIR=".build/$CONFIGURATION"
APP_DIR="${APP_DIR:-$BUILD_DIR/$APP_NAME.app}"

# Developer ID 署名（未設定ならアドホック署名）
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
SIGN_REQUIREMENT="${SIGN_REQUIREMENT:-}"
ENTITLEMENTS="$PROJECT_DIR/Sources/YubiGoApp/YubiGo.entitlements"

fail() {
    echo "Error: $*" >&2
    exit 1
}

case "$APP_NAME" in
    ""|.|..|*/*) fail "APP_NAME はファイル名として安全な値で指定してください。" ;;
esac
[[ "$APP_DIR" == *.app && "$APP_DIR" != / ]] || fail "APP_DIR は .app バンドルのパスで指定してください。"
DEFAULT_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$SOURCE_INFO")"
DEFAULT_BUILD_NUMBER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$SOURCE_INFO")"
VERSION="${VERSION:-$DEFAULT_VERSION}"
BUILD_NUMBER="${BUILD_NUMBER:-$DEFAULT_BUILD_NUMBER}"
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || fail "VERSION は x、x.y、x.y.z の形式で指定してください: ${VERSION}"
[[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]] || fail "BUILD_NUMBER が不正です: ${BUILD_NUMBER}"
[[ -f "$PROJECT_DIR/Resources/YubiGo.icns" ]] || fail "Resources/YubiGo.icns が見つかりません。scripts/create-icns.sh を先に実行してください。"

cd "$PROJECT_DIR"
swift build -c "$CONFIGURATION"

BINARY_PATH="$BUILD_DIR/$BINARY_NAME"
RESOURCE_BUNDLE="$BUILD_DIR/YubiGo_YubiGoCore.bundle"
[[ -f "$BINARY_PATH" ]] || fail "ビルド成果物が見つかりません: $BINARY_PATH"
[[ -d "$RESOURCE_BUNDLE" ]] || fail "SPMリソースバンドルが見つかりません: $RESOURCE_BUNDLE"
for icon in AppIcon MenuBarIcon; do
    [[ -f "$RESOURCE_BUNDLE/Contents/Resources/$icon.svg" ]] || fail "SPMリソースバンドルに $icon.svg がありません。"
done

STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/metal-bundle.XXXXXX")"
preserve_staging=0
cleanup() {
    if [ "$preserve_staging" -eq 0 ]; then
        rm -rf -- "$STAGING_DIR"
    else
        echo "Error: 旧アプリを ${STAGING_DIR}/previous.app に残しました。手動で復旧してください。" >&2
    fi
}
trap cleanup EXIT
STAGED_APP="$STAGING_DIR/$APP_NAME.app"
CONTENTS_DIR="$STAGED_APP/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

# バイナリをコピー
cp "$BINARY_PATH" "$MACOS_DIR/$APP_NAME"
chmod 755 "$MACOS_DIR/$APP_NAME"
if [[ "$CONFIGURATION" == release ]]; then
    # SwiftPM の中間成果物は残し、配布用コピーからローカルパスを含むデバッグ情報を外す。
    if codesign -d "$MACOS_DIR/$APP_NAME" 2>/dev/null; then
        codesign --remove-signature "$MACOS_DIR/$APP_NAME"
    fi
    xcrun strip -S "$MACOS_DIR/$APP_NAME"
fi

# Info.plist をコピー
cp "$SOURCE_INFO" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $APP_NAME" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $APP_NAME" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$CONTENTS_DIR/Info.plist"
plutil -lint "$CONTENTS_DIR/Info.plist" >/dev/null

# アイコンをコピー
cp "$PROJECT_DIR/Resources/YubiGo.icns" "$RESOURCES_DIR/YubiGo.icns"

# 署名前に CLI スクリプトをアプリのリソースとして同梱する。
mkdir -p "$RESOURCES_DIR/bin"
install -m 755 "$SCRIPT_DIR/ybgo" "$RESOURCES_DIR/bin/ybgo"

# SPM リソースバンドルをコピー
cp -R "$RESOURCE_BUNDLE" "$RESOURCES_DIR/"
# SwiftPM はチェックアウト先のディレクトリ名からリソースの識別子を生成する。
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID.resources" \
    "$RESOURCES_DIR/${RESOURCE_BUNDLE##*/}/Contents/Info.plist"

# コード署名
if [ "$SIGN_IDENTITY" = "-" ]; then
    if [ -n "$SIGN_REQUIREMENT" ]; then
        codesign --force --sign - --requirements "=$SIGN_REQUIREMENT" "$STAGED_APP"
    else
        codesign --force --sign - "$STAGED_APP"
    fi
else
    codesign --force --sign "$SIGN_IDENTITY" \
        --options=runtime \
        --timestamp \
        --entitlements "$ENTITLEMENTS" \
        "$STAGED_APP"
fi

codesign --verify --deep --strict "$STAGED_APP"

OLD_APP_DIR="$STAGING_DIR/previous.app"
old_app_moved=0
mkdir -p "$(dirname "$APP_DIR")"
if [ -e "$APP_DIR" ]; then
    [ -d "$APP_DIR" ] && [ ! -L "$APP_DIR" ] || fail "APP_DIR は通常の .app ディレクトリで指定してください。"
    EXISTING_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_DIR/Contents/Info.plist" 2>/dev/null || true)"
    [ "$EXISTING_ID" = "$BUNDLE_ID" ] || fail "既存のAPP_DIRは別のアプリです（bundle ID: ${EXISTING_ID}）。"
    [ ! -e "$OLD_APP_DIR" ] || fail "一時退避先が既に存在します: ${OLD_APP_DIR}"
    if ! mv "$APP_DIR" "$OLD_APP_DIR"; then
        fail "既存のアプリを退避できません: ${APP_DIR}"
    fi
    old_app_moved=1
fi
if ! mv "$STAGED_APP" "$APP_DIR"; then
    if [ "$old_app_moved" -eq 1 ]; then
        if ! mv "$OLD_APP_DIR" "$APP_DIR"; then
            preserve_staging=1
            fail "新しいアプリを配置できず、旧アプリの復旧にも失敗しました。"
        fi
    fi
    fail "アプリバンドルを配置できません: ${APP_DIR}"
fi

echo "Built: ${APP_DIR} (v${VERSION}, build ${BUILD_NUMBER}, signed with '${SIGN_IDENTITY}')"

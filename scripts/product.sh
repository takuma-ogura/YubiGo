# Sourced by the packaging scripts after PROJECT_DIR is set.
SOURCE_INFO="$PROJECT_DIR/Sources/YubiGoApp/Info.plist"
if [[ ! -f "$SOURCE_INFO" ]]; then
    echo "Error: Info.plist が見つかりません: $SOURCE_INFO" >&2
    exit 1
fi
PRODUCT_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$SOURCE_INFO")"
PRODUCT_BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$SOURCE_INFO")"

# A custom APP_DIR must still contain the release build before signing or creating a DMG.
validate_release_app() {
    local app="$1" plist="$1/Contents/Info.plist"
    if [[ ! -f "$plist" ]]; then
        echo "Error: ${app} が見つかりません。先に scripts/bundle.sh を実行してください。" >&2
        return 1
    fi
    if [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" != "$PRODUCT_BUNDLE_ID" ||
          "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")" != "$PRODUCT_NAME" ||
          ! -x "$app/Contents/MacOS/$PRODUCT_NAME" ]]; then
        echo "Error: 通常版 $PRODUCT_NAME の Bundle ID または実行ファイルが不正です: $app" >&2
        return 1
    fi
}

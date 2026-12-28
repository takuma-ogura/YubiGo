#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

for script in scripts/{bundle,dev,create-dmg,create-icns,sign-and-notarize,product}.sh scripts/ybgo; do
    bash -n "$script"
done
PROJECT_DIR="$PWD"
source scripts/product.sh
plist="$SOURCE_INFO"
plutil -lint "$plist"
[[ "$PRODUCT_NAME" == 'YubiGo!' ]] || exit 1
for key in CFBundleName CFBundleDisplayName CFBundleExecutable; do
    [[ "$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist")" == 'YubiGo!' ]] || {
        echo "Expected $key to be YubiGo!" >&2
        exit 1
    }
done
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == com.ogura.metal ]] || exit 1
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$plist")" == YubiGo ]] || exit 1
test -s Sources/YubiGoCore/Resources/AppIcon.svg
test -s Resources/YubiGo.icns

# Exercise a symlink on PATH without starting the app or accessing any user settings.
tmp="$(mktemp -d "${TMPDIR:-/tmp}/ybgo-cli.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
export PATH="$tmp:$PATH"
for name in 'YubiGo!' 'YubiGo! Dev'; do
    contents="$tmp/$name.app/Contents"
    mkdir -p "$contents/Resources/bin" "$contents/MacOS"
    install -m 755 scripts/ybgo "$contents/Resources/bin/ybgo"
    cp "$plist" "$contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $name" "$contents/Info.plist"
    cat > "$contents/MacOS/$name" <<'STUB'
#!/bin/bash
[[ "${0##*/}" == "$EXPECTED_EXECUTABLE" ]] || exit 1
printf '<%s>' "$@"
if [[ "${3:-}" == - ]]; then cat; fi
if [[ "${2:-}" == fail ]]; then exit 7; fi
STUB
    chmod +x "$contents/MacOS/$name"
    if [[ "$name" == "$PRODUCT_NAME" ]]; then
        validate_release_app "$tmp/$name.app"
        /usr/libexec/PlistBuddy -c 'Set :CFBundleExecutable YubiGo! Dev' "$contents/Info.plist"
        if validate_release_app "$tmp/$name.app" 2>/dev/null; then exit 1; fi
        /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $name" "$contents/Info.plist"
        /usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier com.ogura.metal.dev' "$contents/Info.plist"
        if validate_release_app "$tmp/$name.app" 2>/dev/null; then exit 1; fi
        /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $PRODUCT_BUNDLE_ID" "$contents/Info.plist"
    else
        /usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier com.ogura.metal.dev' "$contents/Info.plist"
        if validate_release_app "$tmp/$name.app" 2>/dev/null; then exit 1; fi
    fi
    export EXPECTED_EXECUTABLE="$name"
    ln -sf "$contents/Resources/bin/ybgo" "$tmp/ybgo"
    [[ "$(command -v ybgo)" == "$tmp/ybgo" ]] || exit 1
    [[ "$(ybgo)" == '<--cli><help>' ]] || exit 1
    [[ "$(ybgo --help)" == '<--cli><help>' ]] || exit 1
    [[ "$(ybgo status)" == '<--cli><status>' ]] || exit 1
    [[ "$(ybgo --cli status)" == '<--cli><status>' ]] || exit 1
    [[ "$(ybgo --enable-agent)" == '<--enable-agent>' ]] || exit 1
    json='{"name":"YubiGo! *"}'
    [[ "$(ybgo settings.set "$json")" == "<--cli><settings.set><$json>" ]] || exit 1
    [[ "$(printf '%s' "$json" | ybgo rules.list -)" == "<--cli><rules.list><->$json" ]] || exit 1
    code=0
    ybgo fail >/dev/null || code=$?
    [[ "$code" == 7 ]] || exit 1
done

# Verify a release binary when one is provided.
if [[ -n "${1:-}" ]]; then
    test -x "$1"
    resources="$(dirname "$1")/../Resources/YubiGo_YubiGoCore.bundle/Contents/Info.plist"
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$resources")" == "$PRODUCT_BUNDLE_ID.resources" ]] || exit 1
    if LC_ALL=C grep -aFq '/Users/' "$1"; then
        echo "Local path found in release executable" >&2
        exit 1
    fi
fi
echo 'Packaging checks passed.'

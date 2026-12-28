#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Quick Look は透過部分を白で埋めるため、SVG のフィルタと透過を保てる librsvg を使う。
command -v rsvg-convert >/dev/null || { echo 'rsvg-convert が必要です (brew install librsvg)' >&2; exit 1; }
tmp="$(mktemp -d "${TMPDIR:-/tmp}/metal-icon.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
iconset="$tmp/YubiGo.iconset"
mkdir "$iconset"

for size in 16 32 128 256 512; do
    base="$iconset/icon_${size}x${size}"
    rsvg-convert -w "$size" -h "$size" Sources/YubiGoCore/Resources/AppIcon.svg -o "$base.png"
    rsvg-convert -w "$((size * 2))" -h "$((size * 2))" Sources/YubiGoCore/Resources/AppIcon.svg -o "$base@2x.png"
done

iconutil -c icns "$iconset" -o Resources/YubiGo.icns
echo "Created: Resources/YubiGo.icns"

#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

source "$SCRIPT_DIR/product.sh"
APP_NAME="$PRODUCT_NAME Dev"
BUNDLE_ID="com.ogura.metal.dev"
APP_DIR="${METAL_DEV_APP_DIR:-$HOME/Applications/$APP_NAME.app}"
SIGN_REQUIREMENT="designated => identifier \"$BUNDLE_ID\""

if [[ $# -gt 0 ]]; then
    echo "Usage: bash scripts/dev.sh" >&2
    exit 1
fi
if pgrep -x "$PRODUCT_NAME" >/dev/null || pgrep -x "$APP_NAME" >/dev/null; then
    echo "起動中の YubiGo! を終了してから実行してください。" >&2
    exit 1
fi

mkdir -p "$(dirname "$APP_DIR")"
APP_NAME="$APP_NAME" \
BUNDLE_ID="$BUNDLE_ID" \
CONFIGURATION=debug \
APP_DIR="$APP_DIR" \
SIGN_REQUIREMENT="$SIGN_REQUIREMENT" \
bash "$SCRIPT_DIR/bundle.sh"

open "$APP_DIR"

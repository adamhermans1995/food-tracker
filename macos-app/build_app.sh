#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
HTML_SRC="$ROOT_DIR/daily_energy_buckets.html"
APP_NAME="Daily Energy Buckets.app"
APP_OUT="$ROOT_DIR/$APP_NAME"
ICONSET_DIR="$SCRIPT_DIR/AppIcon.iconset"
ICNS_OUT="$SCRIPT_DIR/AppIcon.icns"

if [[ ! -f "$HTML_SRC" ]]; then
  echo "Error: $HTML_SRC not found" >&2
  exit 1
fi

echo "1. Generating AppIcon.icns and PWA icons..."
swift "$SCRIPT_DIR/make_icon.swift" "$ICONSET_DIR"
mkdir -p "$ROOT_DIR/icons"
cp "$ICONSET_DIR/icon_512x512.png" "$ROOT_DIR/icons/icon-512.png"
sips -z 192 192 "$ICONSET_DIR/icon_512x512.png" --out "$ROOT_DIR/icons/icon-192.png" >/dev/null
iconutil -c icns "$ICONSET_DIR" -o "$ICNS_OUT"
rm -rf "$ICONSET_DIR"

echo "2. Syncing index.html and creating bundle structure at $APP_OUT..."
cp -p "$HTML_SRC" "$ROOT_DIR/index.html"
rm -rf "$APP_OUT"
mkdir -p "$APP_OUT/Contents/MacOS" "$APP_OUT/Contents/Resources"

cp "$SCRIPT_DIR/Info.plist" "$APP_OUT/Contents/Info.plist"
cp "$ICNS_OUT" "$APP_OUT/Contents/Resources/AppIcon.icns"
cp "$HTML_SRC" "$APP_OUT/Contents/Resources/daily_energy_buckets.html"

echo "3. Compiling DailyEnergyBuckets binary..."
swiftc -O \
  -target arm64-apple-macosx13.0 \
  -framework Cocoa \
  -framework WebKit \
  -framework UniformTypeIdentifiers \
  "$SCRIPT_DIR/main.swift" \
  -o "$APP_OUT/Contents/MacOS/DailyEnergyBuckets"

echo "4. Ad-hoc signing $APP_NAME..."
codesign --force --deep --sign - "$APP_OUT"

echo "5. Syncing HTML and .app to /Applications..."
cp -p "$HTML_SRC" "/Applications/daily_energy_buckets.html"
rm -rf "/Applications/$APP_NAME"
ditto "$APP_OUT" "/Applications/$APP_NAME"

echo "Done! Built $APP_OUT and synced to /Applications/$APP_NAME"

#!/bin/bash
set -e

# Create a DMG installer for SwiftCalc

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/SwiftCalc.app"
DMG_NAME="SwiftCalc-1.1-arm64.dmg"
DMG_PATH="$BUILD_DIR/$DMG_NAME"
DMG_TEMP="$BUILD_DIR/dmg_temp"

if [ ! -d "$APP_BUNDLE" ]; then
    echo "Error: App bundle not found. Run ./build.sh first."
    exit 1
fi

echo "=== Creating DMG ==="

# Clean previous DMG
rm -rf "$DMG_TEMP"
[ -f "$DMG_PATH" ] && rm -f "$DMG_PATH"

# Create temp directory with app and Applications symlink
mkdir -p "$DMG_TEMP"
cp -R "$APP_BUNDLE" "$DMG_TEMP/"
ln -s /Applications "$DMG_TEMP/Applications"

# Create DMG
hdiutil create \
    -volname "SwiftCalc" \
    -srcfolder "$DMG_TEMP" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

# Clean temp
rm -rf "$DMG_TEMP"

echo ""
echo "=== DMG Created ==="
echo "File: $DMG_PATH"
echo "Size: $(du -h "$DMG_PATH" | cut -f1)"

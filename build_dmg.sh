#!/bin/bash
set -euo pipefail

PROJECT_DIR="/Users/michaelsewell/.gemini/antigravity/scratch/AirTune"
VERSION="1.0.0"
APP_BUNDLE="$PROJECT_DIR/AirTune.app"
DMG_NAME="AirTune-${VERSION}.dmg"
DMG_PATH="$PROJECT_DIR/$DMG_NAME"
STAGING_DIR="$PROJECT_DIR/.dmg-staging"

"$PROJECT_DIR/build_app.sh"

rm -rf "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$STAGING_DIR"

cp -R "$APP_BUNDLE" "$STAGING_DIR/AirTune.app"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create \
    -volname "AirTune" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGING_DIR"
echo "Created $DMG_PATH"
ls -lh "$DMG_PATH"

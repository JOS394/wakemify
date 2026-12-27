#!/bin/bash
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)"

echo "🚀 Packaging Wakemify Release v${VERSION}..."
./build_app.sh

RELEASE_DIR="release"
mkdir -p "$RELEASE_DIR"

APP_PATH="build/Wakemify.app"
ZIP_PATH="$RELEASE_DIR/Wakemify-v${VERSION}-macOS.zip"
DMG_PATH="$RELEASE_DIR/Wakemify-v${VERSION}-macOS.dmg"

echo "🔐 Performing code signing..."
codesign --force --deep --sign - "$APP_PATH"

echo "🗜️ Creating release zip archive..."
rm -f "$ZIP_PATH"
cd build
zip -r "../$ZIP_PATH" Wakemify.app
cd ..

echo "💿 Creating DMG installer..."
rm -f "$DMG_PATH"
if command -v create-dmg &> /dev/null; then
    create-dmg \
      --volname "Wakemify Installer" \
      --window-pos 200 120 \
      --window-size 600 400 \
      --icon-size 100 \
      --icon "Wakemify.app" 150 190 \
      --hide-extension "Wakemify.app" \
      --app-drop-link 450 190 \
      "$DMG_PATH" \
      "$APP_PATH" || true
else
    hdiutil create -volname "Wakemify" -srcfolder "$APP_PATH" -ov -format UDZO "$DMG_PATH"
fi

echo "----------------------------------------"
echo "🎉 Release Package Ready!"
echo "📍 ZIP Archive: $SCRIPT_DIR/$ZIP_PATH ($(du -sh "$ZIP_PATH" | cut -f1))"
if [ -f "$DMG_PATH" ]; then
    echo "📍 DMG Installer: $SCRIPT_DIR/$DMG_PATH ($(du -sh "$DMG_PATH" | cut -f1))"
fi
echo "----------------------------------------"

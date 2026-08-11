#!/bin/bash
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "🔨 Building Wakemify (Native Swift)..."
swift build -c release

APP_DIR="build/Wakemify.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "📦 Packaging Wakemify.app..."
cp ".build/release/Wakemify" "$MACOS_DIR/Wakemify"
cp "Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

echo "✅ Wakemify.app bundle built successfully at: $SCRIPT_DIR/$APP_DIR"

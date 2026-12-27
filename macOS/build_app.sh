#!/bin/bash
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "🔨 Building Wakemify (Universal Native Swift: arm64 + x86_64)..."
swift build -c release --triple arm64-apple-macosx
swift build -c release --triple x86_64-apple-macosx

ARM64_BIN="$(swift build -c release --triple arm64-apple-macosx --show-bin-path)/Wakemify"
X86_BIN="$(swift build -c release --triple x86_64-apple-macosx --show-bin-path)/Wakemify"

APP_DIR="build/Wakemify.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "📦 Packaging Universal Wakemify.app..."
lipo -create "$ARM64_BIN" "$X86_BIN" -output "$MACOS_DIR/Wakemify"
cp "Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

echo "✅ Wakemify.app bundle built successfully at: $SCRIPT_DIR/$APP_DIR"

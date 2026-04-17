#!/bin/bash
set -euo pipefail

APP_NAME="Nocturne"
BUNDLE_NAME="Nocturne.app"
BUILD_DIR=".build/release"
EXECUTABLE="Nocturne"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
OUTPUT_DIR="$PROJECT_DIR/build"

echo "Building Nocturne in release mode..."
cd "$PROJECT_DIR"
swift build -c release

echo "Creating app bundle..."
rm -rf "$OUTPUT_DIR/$BUNDLE_NAME"
mkdir -p "$OUTPUT_DIR/$BUNDLE_NAME/Contents/MacOS"
mkdir -p "$OUTPUT_DIR/$BUNDLE_NAME/Contents/Resources"

# Copy executable
cp "$BUILD_DIR/$EXECUTABLE" "$OUTPUT_DIR/$BUNDLE_NAME/Contents/MacOS/$EXECUTABLE"

# Copy Info.plist
cp "$PROJECT_DIR/Resources/Info.plist" "$OUTPUT_DIR/$BUNDLE_NAME/Contents/"

# Copy app icon
if [ -f "$PROJECT_DIR/Resources/Nocturne.icns" ]; then
    cp "$PROJECT_DIR/Resources/Nocturne.icns" "$OUTPUT_DIR/$BUNDLE_NAME/Contents/Resources/"
fi

# Create PkgInfo
echo -n "APPL????" > "$OUTPUT_DIR/$BUNDLE_NAME/Contents/PkgInfo"

echo "App bundle created at: $OUTPUT_DIR/$BUNDLE_NAME"
echo ""
echo "To run:  open \"$OUTPUT_DIR/$BUNDLE_NAME\""
echo ""
echo "NOTE: On first launch, macOS will prompt for Accessibility permission."
echo "      Go to System Settings > Privacy & Security > Accessibility"
echo "      and enable 'Nocturne'."

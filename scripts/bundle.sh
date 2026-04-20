#!/bin/bash
set -euo pipefail

# Display Nocturne banner
show_banner() {
    echo ""
    printf '\033[38;2;242;237;209m   ███╗   ██╗ ██████╗  ██████╗████████╗██╗   ██╗██████╗ ███╗   ██╗███████╗\033[0m\033[38;2;217;209;173m    ▄██████▄\033[0m\n'
    printf '\033[38;2;224;216;186m   ████╗  ██║██╔═══██╗██╔════╝╚══██╔══╝██║   ██║██╔══██╗████╗  ██║██╔════╝\033[0m\033[38;2;217;209;173m   ██\033[38;2;154;150;160m▓\033[38;2;217;209;173m████\033[38;2;154;150;160m▒\033[38;2;217;209;173m██\033[0m\n'
    printf '\033[38;2;196;188;171m   ██╔██╗ ██║██║   ██║██║        ██║   ██║   ██║██████╔╝██╔██╗ ██║█████╗\033[0m\033[38;2;217;209;173m   █████\033[38;2;154;150;160m▓\033[38;2;217;209;173m████\033[0m\n'
    printf '\033[38;2;154;150;160m   ██║╚██╗██║██║   ██║██║        ██║   ██║   ██║██╔══██╗██║╚██╗██║██╔══╝\033[0m\033[38;2;217;209;173m   ██\033[38;2;154;150;160m▒\033[38;2;217;209;173m██\033[38;2;154;150;160m░\033[38;2;217;209;173m████\033[0m\n'
    printf '\033[38;2;112;120;160m   ██║ ╚████║╚██████╔╝╚██████╗   ██║   ╚██████╔╝██║  ██║██║ ╚████║███████╗\033[0m\033[38;2;217;209;173m   ████\033[38;2;154;150;160m▒\033[38;2;217;209;173m█████\033[0m\n'
    printf '\033[38;2;74;90;138m   ╚═╝  ╚═══╝ ╚═════╝  ╚═════╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝\033[0m\033[38;2;217;209;173m    ▀██████▀\033[0m\n'
    printf '\033[38;2;74;90;138m                ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;217;209;173m                      🌙 macOS Menu Bar App\033[0m\n'
    printf '\033[38;2;74;90;138m                ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;107;125;176m                        Build System v%s\033[0m\n' "$VERSION"
    echo ""
}

APP_NAME="Nocturne"
BUNDLE_NAME="Nocturne.app"
BUILD_DIR=".build/release"
EXECUTABLE="Nocturne"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
# Read version from Info.plist
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Resources/Info.plist")
show_banner
OUTPUT_DIR="$PROJECT_DIR/build"

echo "Building Nocturne in release mode (universal binary)..."
cd "$PROJECT_DIR"

# Build for both architectures separately
swift build -c release --triple x86_64-apple-macosx
swift build -c release --triple arm64-apple-macosx

echo "Creating universal binary with lipo..."
X86_BIN=".build/x86_64-apple-macosx/release/$EXECUTABLE"
ARM_BIN=".build/arm64-apple-macosx/release/$EXECUTABLE"

echo "Creating app bundle..."
rm -rf "$OUTPUT_DIR/$BUNDLE_NAME"
mkdir -p "$OUTPUT_DIR/$BUNDLE_NAME/Contents/MacOS"
mkdir -p "$OUTPUT_DIR/$BUNDLE_NAME/Contents/Resources"

# Merge into universal binary
lipo -create "$X86_BIN" "$ARM_BIN" -output "$OUTPUT_DIR/$BUNDLE_NAME/Contents/MacOS/$EXECUTABLE"

# Copy Info.plist
cp "$PROJECT_DIR/Resources/Info.plist" "$OUTPUT_DIR/$BUNDLE_NAME/Contents/"

# Copy app icon
if [ -f "$PROJECT_DIR/Resources/Nocturne.icns" ]; then
    cp "$PROJECT_DIR/Resources/Nocturne.icns" "$OUTPUT_DIR/$BUNDLE_NAME/Contents/Resources/"
fi

# Create PkgInfo
echo -n "APPL????" > "$OUTPUT_DIR/$BUNDLE_NAME/Contents/PkgInfo"

# Ad-hoc sign (required for Apple Silicon)
echo "Ad-hoc signing..."
codesign --force --deep --sign - "$OUTPUT_DIR/$BUNDLE_NAME"

echo "App bundle created at: $OUTPUT_DIR/$BUNDLE_NAME"
echo ""
echo "To run:  open \"$OUTPUT_DIR/$BUNDLE_NAME\""
echo ""
echo "NOTE: On first launch, macOS will prompt for Accessibility permission."
echo "      Go to System Settings > Privacy & Security > Accessibility"
echo "      and enable 'Nocturne'."

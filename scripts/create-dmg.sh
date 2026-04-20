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

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
PLIST_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Resources/Info.plist")
VERSION="${1:-$PLIST_VERSION}"
show_banner
OUTPUT_DIR="$PROJECT_DIR/build"
APP_NAME="Nocturne"
DMG_NAME="$APP_NAME-v$VERSION.dmg"

# Build the app bundle first
echo "Building app bundle..."
"$SCRIPT_DIR/bundle.sh"

echo "Creating DMG..."

# Create temporary directory for DMG contents
DMG_STAGING="$OUTPUT_DIR/dmg-staging"
rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"

# Copy app and create Applications symlink
cp -R "$OUTPUT_DIR/$APP_NAME.app" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

# Remove old DMG if exists
rm -f "$OUTPUT_DIR/$DMG_NAME"

# Create DMG
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$DMG_STAGING" \
    -ov \
    -format UDZO \
    "$OUTPUT_DIR/$DMG_NAME"

# Clean up staging
rm -rf "$DMG_STAGING"

echo ""
echo "DMG created at: $OUTPUT_DIR/$DMG_NAME"
echo "SHA256: $(shasum -a 256 "$OUTPUT_DIR/$DMG_NAME" | awk '{print $1}')"

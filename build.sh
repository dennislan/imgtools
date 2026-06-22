#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
SCHEME="ImgTool"
CONFIGURATION="Release"
DESTINATION='platform=macOS'
XCODEPROJ="$SCRIPT_DIR/$SCHEME.xcodeproj"

# ── Colors ───────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log()    { echo -e "${BLUE}[ℹ]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn()   { echo -e "${YELLOW}[!]${NC} $1"; }
error()  { echo -e "${RED}[✗]${NC} $1" >&2; }

# ── Pre-flight checks ───────────────────────────────────────────────
if ! command -v xcodebuild &> /dev/null; then
  error "xcodebuild not found. Install Xcode Command Line Tools:"
  error "  xcode-select --install"
  exit 1
fi

XCODE_VERSION=$(xcodebuild -version 2>/dev/null | head -1 || echo "unknown")
log "Xcode: $XCODE_VERSION"

if [ ! -d "$XCODEPROJ" ]; then
  error "Project not found: $XCODEPROJ"
  exit 1
fi

# Verify the project file is readable and structurally valid
if [ ! -f "$XCODEPROJ/project.pbxproj" ]; then
  error "project.pbxproj not found inside $XCODEPROJ"
  exit 1
fi

# Quick structural sanity check on pbxproj
PBXPROJ="$XCODEPROJ/project.pbxproj"
if ! grep -q '^// !\$\*UTF8\*\$!' "$PBXPROJ" 2>/dev/null; then
  warn "project.pbxproj may be corrupted (missing UTF-8 signature)."
  warn "Open the project in Xcode to trigger auto-repair, then retry."
fi

# ── Test project readability (catches parse errors early) ───────────
log "Verifying project file is readable…"
if ! xcodebuild -project "$XCODEPROJ" -list &> /dev/null; then
  error "Project file is unreadable by xcodebuild."
  error ""
  error "The project may be corrupted or incompatible with this Xcode version."
  error ""
  error "To fix:"
  error "  1. Open $XCODEPROJ in Xcode (double-click or: xed $XCODEPROJ)"
  error "  2. Let Xcode attempt auto-repair"
  error "  3. Rebuild and close Xcode"
  error ""
  exit 1
fi
success "Project file is valid."

# ── Clean previous build ────────────────────────────────────────────
log "Cleaning previous build artifacts…"
xcodebuild clean -scheme "$SCHEME" -configuration "$CONFIGURATION" \
  -destination "$DESTINATION" 2>/dev/null || warn "Clean had issues (non-fatal)"

# ── Build ───────────────────────────────────────────────────────────
log "Building $SCHEME ($CONFIGURATION)…"
if xcodebuild build -scheme "$SCHEME" -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    -derivedDataPath "$BUILD_DIR/Build" \
    INDEX_ENABLE_DATA_STORE=NO \
    2>&1 | tee "$BUILD_DIR/build.log"; then
  success "Build succeeded."
else
  error "Build failed. See $BUILD_DIR/build.log for details."
  exit 1
fi

# ── Locate the .app ─────────────────────────────────────────────────
APP_PATH="$BUILD_DIR/$CONFIGURATION/$SCHEME.app"

if [ ! -d "$APP_PATH" ]; then
  # Fallback: search derived data
  APP_PATH=$(find "$BUILD_DIR/Build/Products" -name "$SCHEME.app" -type d -print -quit 2>/dev/null || true)
fi

if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
  error "Cannot locate built .app bundle. Check $BUILD_DIR/Build/Products for clues."
  exit 1
fi

# Validate the app bundle is a real Mach-O binary
if ! file "$APP_PATH/Contents/MacOS/$SCHEME" | grep -q "Mach-O"; then
  error "Built bundle does not contain a valid Mach-O binary."
  error "The app may be incomplete or corrupted."
  exit 1
fi

success "App bundle: $APP_PATH"

# ┐ ── (Optional) Codesign ────────────────────────────────────────── │
# Uncomment if you need a signed binary for distribution:
# log "Codesigning…"
# codesign --force --deep --sign - "$APP_PATH"
# ┘

# ── Zip for easy distribution ───────────────────────────────────────
ZIP_NAME="${SCHEME}_${CONFIGURATION}.zip"
ZIP_PATH="$BUILD_DIR/$ZIP_NAME"

log "Creating distributable archive: $ZIP_NAME"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"
success "Archive created: $ZIP_PATH"

# ── Summary ─────────────────────────────────────────────────────────
echo ""
log "═══════════════════════════════════════"
success "  $SCHEME $CONFIGURATION ready"
log "═══════════════════════════════════════"
echo ""
echo "  App bundle : $APP_PATH"
echo "  Archive    : $ZIP_PATH"
echo ""
echo "  Run: open '$APP_PATH'"
echo "  Zip: open '$ZIP_PATH'"
echo ""

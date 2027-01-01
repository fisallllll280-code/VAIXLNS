#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
PACKAGE_DIR="$REPO_ROOT/apps/apple-macos-pilot"
DIST_DIR="${VAIXLNS_DIST_DIR:-$PACKAGE_DIR/.build/package}"
APP_NAME="VAIXLNSControlCenter"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"

mkdir -p "$DIST_DIR" "$CONTENTS/MacOS" "$CONTENTS/Resources"

swift build \
  --package-path "$PACKAGE_DIR" \
  --configuration release \
  --product "$APP_NAME"

EXECUTABLE="$PACKAGE_DIR/.build/release/$APP_NAME"
if [[ ! -x "$EXECUTABLE" ]]; then
  echo "ERROR: expected executable was not produced: $EXECUTABLE" >&2
  exit 1
fi

install -m 0755 "$EXECUTABLE" "$CONTENTS/MacOS/$APP_NAME"
install -m 0644 "$REPO_ROOT/registry/repository-task-routing.v1.json" "$CONTENTS/Resources/repository-task-routing.v1.json"

cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>VAIXLNSControlCenter</string>
    <key>CFBundleIdentifier</key>
    <string>com.vaixlns.controlcenter</string>
    <key>CFBundleName</key>
    <string>VAIXLNS Control Center</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsLocalNetworking</key>
        <true/>
    </dict>
    <key>NSLocalNetworkUsageDescription</key>
    <string>VAIXLNS Control Center checks the local VAIXLNS innovation server on this Mac.</string>
</dict>
</plist>
PLIST

plutil -lint "$CONTENTS/Info.plist"
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$DIST_DIR/$APP_NAME-unsigned.zip"

echo "Created unsigned development app: $APP_BUNDLE"
echo "Created unsigned archive: $DIST_DIR/$APP_NAME-unsigned.zip"
echo "Signing and notarization are intentionally not performed."

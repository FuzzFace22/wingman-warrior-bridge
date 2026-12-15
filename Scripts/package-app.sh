#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/.build"
APP="$ROOT/dist/WingManWarriorBridge.app"

swift build --package-path "$ROOT" -c release --arch arm64 --build-path "$BUILD/arm64"
swift build --package-path "$ROOT" -c release --arch x86_64 --build-path "$BUILD/x86_64"

mkdir -p "$APP/Contents/MacOS"
lipo -create \
  "$BUILD/arm64/release/WingmanWarriorBridge" \
  "$BUILD/x86_64/release/WingmanWarriorBridge" \
  -output "$APP/Contents/MacOS/WingmanWarriorBridge"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>WingmanWarriorBridge</string>
  <key>CFBundleIdentifier</key>
  <string>com.fuzzface22.WingmanWarriorBridge</string>
  <key>CFBundleName</key>
  <string>WingMan Warrior Bridge</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
</dict>
</plist>
PLIST
echo "Created $APP"

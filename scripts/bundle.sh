#!/bin/bash
# Builds ClaudeLights.app from the SwiftPM release binary.
set -euo pipefail
cd "$(dirname "$0")/.."

# Universal binary so Intel Macs work too.
swift build -c release --arch arm64 --arch x86_64

# Newer toolchains emit into .build/out, older ones into .build/apple.
# Accept either, and fail before touching the previous bundle.
BIN=.build/out/Products/Release/ClaudeLights
[ -f "$BIN" ] || BIN=.build/apple/Products/Release/ClaudeLights
[ -f "$BIN" ] || {
    echo "error: built binary not found in .build/out or .build/apple" >&2
    exit 1
}

APP=build/ClaudeLights.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/ClaudeLights"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>me.honghao.ClaudeLights</string>
    <key>CFBundleName</key><string>Claude Lights</string>
    <key>CFBundleExecutable</key><string>ClaudeLights</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.9.0</string>
    <key>CFBundleVersion</key><string>13</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>Claude Lights focuses the iTerm2 tab that hosts the Claude session you clicked.</string>
</dict>
</plist>
PLIST

codesign --force -s - "$APP"
echo "Built $APP"

# Warn when /Applications holds a different build, so a rebuild never
# silently coexists with an old installed copy again. Compares the binaries,
# not just the version string, so a same-version rebuild is caught too.
INSTALLED=/Applications/ClaudeLights.app
if [ -d "$INSTALLED" ] &&
   ! cmp -s "$APP/Contents/MacOS/ClaudeLights" "$INSTALLED/Contents/MacOS/ClaudeLights"; then
    built=$(defaults read "$PWD/$APP/Contents/Info.plist" CFBundleShortVersionString)
    installed=$(defaults read "$INSTALLED/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "unknown")
    echo "warning: $INSTALLED (v$installed) is not the build you just made (v$built)" >&2
    echo "  install it: pkill -x ClaudeLights; rm -rf $INSTALLED; ditto $APP $INSTALLED; open $INSTALLED" >&2
fi

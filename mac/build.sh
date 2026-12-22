#!/bin/bash
# Builds Mochi.app into mac/build/. Run from anywhere.
set -euo pipefail
cd "$(dirname "$0")"

echo "==> compiling (release)"
swift build -c release 2>&1 | grep -vE '^\[[0-9]+/[0-9]+\]' || true
BIN=".build/release/MochiPomodoro"
[ -x "$BIN" ] || { echo "build failed"; exit 1; }

APP="build/Mochi.app"
echo "==> bundling $APP"
rm -rf "$APP" build/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Mochi"

echo "==> drawing icon"
# A layered Icon Composer icon (tints, dark and clear modes on macOS 26+) needs
# Xcode's actool; with only the command line tools, fall back to a flat icon.
ICON_NAME=""
rm -rf build/AppIcon.icon build/icon-out
"$BIN" --render-icon-layers build/AppIcon.icon
mkdir -p build/icon-out
if xcrun actool build/AppIcon.icon --compile build/icon-out --platform macosx \
     --minimum-deployment-target 14.0 --app-icon AppIcon \
     --output-partial-info-plist build/icon-out/partial.plist >/dev/null 2>&1 \
   && [ -f build/icon-out/Assets.car ]; then
  cp build/icon-out/Assets.car build/icon-out/AppIcon.icns "$APP/Contents/Resources/"
  ICON_NAME="  <key>CFBundleIconName</key><string>AppIcon</string>"
else
  echo "    (no Xcode actool: using a flat icon)"
  "$BIN" --render-icon build/AppIcon.iconset
  iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Mochi</string>
  <key>CFBundleDisplayName</key><string>Mochi</string>
  <key>CFBundleIdentifier</key><string>app.mochi.pomodoro</string>
  <key>CFBundleExecutable</key><string>Mochi</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
$ICON_NAME
  <key>CFBundleShortVersionString</key><string>2.0</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

echo "==> signing (ad-hoc)"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1

echo "==> done: $(pwd)/$APP"

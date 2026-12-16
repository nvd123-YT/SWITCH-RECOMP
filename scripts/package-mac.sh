#!/bin/sh
# Package dist/macos/<game> into dist/ReMeat-macOS.zip with a .app bundle.
# The .app carries the exe + code module + libSDL2; the (large, user-owned) romfs
# is NOT bundled: it is extracted at install time by tools/setup (see recomplauncher.json).
set -e
cd "$(dirname "$0")/.."
. ./game.config
SRC="dist/macos/$OUT_NAME"
APP="dist/package-mac/$LAUNCHER_NAME.app"
rm -rf dist/package-mac && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$SRC/$OUT_NAME" "$SRC/${OUT_NAME}_code.so" "$APP/Contents/MacOS/"
cp "$SRC/$OUT_NAME.ini" "$APP/Contents/MacOS/" 2>/dev/null || true
# _data (exefs + control) rides along in MacOS/ next to the exe; romfs is extracted by tools/setup
mkdir -p "$APP/Contents/MacOS/${OUT_NAME}_data"
cp -R "$SRC/${OUT_NAME}_data/exefs" "$APP/Contents/MacOS/${OUT_NAME}_data/" 2>/dev/null || true
cp "$SRC/${OUT_NAME}_data/control.nacp" "$SRC/${OUT_NAME}_data/icon_AmericanEnglish.dat" "$APP/Contents/MacOS/${OUT_NAME}_data/" 2>/dev/null || true
mkdir -p "$APP/Contents/MacOS/mods" "$APP/Contents/MacOS/states"
cp recomplauncher.json dist/package-mac/
cp scripts/FIRST-RUN.txt dist/package-mac/
mkdir -p dist/package-mac/tools
cp scripts/setup.py dist/package-mac/tools/
cc -O2 -Wall -Wextra scripts/setup-launcher.c -o "dist/package-mac/tools/setup-launcher"
[ -x tools/hactool ] && cp tools/hactool dist/package-mac/tools/ || true
[ -x tools/zstd ] && cp tools/zstd dist/package-mac/tools/ || true

# A Mac app can itself be the install folder; keep the setup helper and tools
# beside its executable so its relative setup.py and hactool lookups still work.
mkdir -p "$APP/Contents/MacOS/tools"
cp -R dist/package-mac/tools/. "$APP/Contents/MacOS/tools/"

# Keep the one-time setup helper available when the .app itself is selected.
mkdir -p "$APP/tools"
cp -R dist/package-mac/tools/. "$APP/tools/"

# SDL2 dylib into Frameworks (from brew or SDL2_PREFIX). the exe references
# @rpath/libSDL2-2.0.0.dylib, so keep that file name and add the rpath; the dylib's
# own install id (an absolute build-machine path) is rewritten to match
PREFIX=${SDL2_PREFIX:-$(brew --prefix 2>/dev/null || echo /opt/homebrew)}
[ -d "$PREFIX/lib" ] || PREFIX=/usr/local
if [ -f "$PREFIX/lib/libSDL2-2.0.0.dylib" ]; then
  cp "$PREFIX/lib/libSDL2-2.0.0.dylib" "$APP/Contents/Frameworks/libSDL2-2.0.0.dylib"
  install_name_tool -id @rpath/libSDL2-2.0.0.dylib "$APP/Contents/Frameworks/libSDL2-2.0.0.dylib" || true
  install_name_tool -add_rpath @executable_path/../Frameworks "$APP/Contents/MacOS/$OUT_NAME" || true
fi

# icon from the control dump if present (game/control/icon_AmericanEnglish.dat is a JPEG)
if [ -f "$EXTRACTED_DIR/control/icon_AmericanEnglish.dat" ]; then
  ICONSET=$(mktemp -d)/$GAME_NAME.iconset; mkdir -p "$ICONSET"
  gen() { sips -s format png -z $1 $1 "$EXTRACTED_DIR/control/icon_AmericanEnglish.dat" --out "$ICONSET/icon_$2" >/dev/null 2>&1 || true; }
  gen 16 16x16.png; gen 32 16x16@2x.png; gen 32 32x32.png; gen 64 32x32@2x.png
  gen 128 128x128.png; gen 256 128x128@2x.png; gen 256 256x256.png; gen 512 256x256@2x.png
  gen 512 512x512.png; gen 1024 512x512@2x.png
  if ls "$ICONSET"/*.png >/dev/null 2>&1; then
    iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/$LAUNCHER_NAME.icns" 2>/dev/null || true
  fi
  rm -rf "$(dirname "$ICONSET")"
fi

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$LAUNCHER_NAME</string>
  <key>CFBundleDisplayName</key><string>$GAME_NAME</string>
  <key>CFBundleIdentifier</key><string>com.recomp.$OUT_NAME</string>
  <key>CFBundleExecutable</key><string>$OUT_NAME</string>
  <key>CFBundleIconFile</key><string>$LAUNCHER_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

# ad-hoc sign so Gatekeeper lets it run after the usual right-click/open dance
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP" || echo "warning: signature verify failed (Gatekeeper may refuse quarantined copies; the DMG below is unaffected)"

# zip via ditto (preserves the xattrs carrying nested signatures; plain zip/unzip drops them
# and Gatekeeper then refuses the app) + a DMG, which is byte-exact and the safe download format
rm -f "dist/$LAUNCHER_NAME-macOS.zip" "dist/$LAUNCHER_NAME-macOS.dmg"
(cd dist/package-mac && ditto -c -k . "../$LAUNCHER_NAME-macOS.zip")
hdiutil create -volname "$LAUNCHER_NAME" -srcfolder dist/package-mac -ov -format UDZO "dist/$LAUNCHER_NAME-macOS.dmg" >/dev/null
echo "packaged: dist/$LAUNCHER_NAME-macOS.dmg (+ .zip)"

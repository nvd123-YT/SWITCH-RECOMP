#!/bin/sh
# Package dist/win64/<game> into dist/ReMeat-windows.zip.
set -e
cd "$(dirname "$0")/.."
. ./game.config
SRC="dist/win64/$OUT_NAME"
PKG="dist/package-win"
rm -rf "$PKG" && mkdir -p "$PKG"
cp "$SRC/$OUT_NAME.exe" "$SRC/${OUT_NAME}_code.dll" "$SRC/$OUT_NAME.ini" "$PKG/"
mkdir -p "$PKG/${OUT_NAME}_data/mods" "$PKG/${OUT_NAME}_data/states"
cp -R "$SRC/${OUT_NAME}_data/exefs" "$PKG/${OUT_NAME}_data/" 2>/dev/null || true
cp "$SRC/${OUT_NAME}_data/control.nacp" "$SRC/${OUT_NAME}_data/icon_AmericanEnglish.dat" "$PKG/${OUT_NAME}_data/" 2>/dev/null || true
cp recomplauncher.json "$PKG/"
cp scripts/FIRST-RUN.txt "$PKG/"
mkdir -p "$PKG/tools" && cp scripts/setup.py "$PKG/tools/"
x86_64-w64-mingw32-gcc -O2 -static -municode scripts/setup-launcher.c -o "$PKG/tools/setup-launcher.exe"
[ -x tools/hactool.exe ] && cp tools/hactool.exe "$PKG/tools/" || true
[ -x tools/hactool ] && cp tools/hactool "$PKG/tools/hactool.exe" || true
[ -x tools/zstd.exe ] && cp tools/zstd.exe "$PKG/tools/" || true
rm -f "dist/$LAUNCHER_NAME-windows.zip"
(cd "$PKG" && zip -qr "../$LAUNCHER_NAME-windows.zip" .)
echo "packaged: dist/$LAUNCHER_NAME-windows.zip"

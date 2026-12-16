#!/bin/sh
# Package dist/linux/<game> into dist/ReMeat-linux.tar.gz and an AppImage.
set -e
cd "$(dirname "$0")/.."
. ./game.config
SRC="dist/linux/$OUT_NAME"
PKG="dist/package-linux"
rm -rf "$PKG" && mkdir -p "$PKG"
cp "$SRC/$OUT_NAME" "$SRC/${OUT_NAME}_code.so" "$SRC/$OUT_NAME.ini" "$PKG/"
mkdir -p "$PKG/${OUT_NAME}_data/mods" "$PKG/${OUT_NAME}_data/states"
cp -R "$SRC/${OUT_NAME}_data/exefs" "$PKG/${OUT_NAME}_data/" 2>/dev/null || true
cp "$SRC/${OUT_NAME}_data/control.nacp" "$SRC/${OUT_NAME}_data/icon_AmericanEnglish.dat" "$PKG/${OUT_NAME}_data/" 2>/dev/null || true
cp recomplauncher.json "$PKG/"
cp scripts/FIRST-RUN.txt "$PKG/"
mkdir -p "$PKG/tools" && cp scripts/setup.py "$PKG/tools/"
cc -O2 -Wall -Wextra scripts/setup-launcher.c -o "$PKG/tools/setup-launcher"
[ -x tools/hactool ] && cp tools/hactool "$PKG/tools/" || true
[ -x tools/zstd ] && cp tools/zstd "$PKG/tools/" || true
tar -czf "dist/$LAUNCHER_NAME-linux.tar.gz" -C "$PKG" .

# AppImage (self-extracting squashfs with an AppRun that finds the exe next to it)
if command -v mksquashfs >/dev/null 2>&1; then
  APPDIR=$(mktemp -d)
  cp -R "$PKG"/* "$APPDIR/"
  cat > "$APPDIR/AppRun" <<EOF
#!/bin/sh
exec "\$(dirname "\$0")/$OUT_NAME" "\$@"
EOF
  chmod +x "$APPDIR/$OUT_NAME" "$APPDIR/AppRun"
  # icon + desktop entry (AppImage spec basics)
  cp "$EXTRACTED_DIR/control/icon_AmericanEnglish.dat" "$APPDIR/$OUT_NAME.png" 2>/dev/null || true
  cat > "$APPDIR/$OUT_NAME.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$GAME_NAME
Exec=$OUT_NAME
Icon=$OUT_NAME
Categories=Game;
EOF
  mksquashfs "$APPDIR" "dist/$LAUNCHER_NAME.AppImage" -quiet -comp zstd
  rm -rf "$APPDIR"
  echo "packaged: dist/$LAUNCHER_NAME.AppImage"
fi
echo "packaged: dist/$LAUNCHER_NAME-linux.tar.gz"

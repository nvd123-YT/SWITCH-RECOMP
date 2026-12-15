#!/bin/sh
# Extract a Switch dump (.nsp, .xci or .nup, your own) into game/ (exefs/ + romfs/ + control/).
# usage: scripts/extract.sh <game.nsp|xci|nup> <prod.keys> [title.keys]
# All format handling (ticket key derivation incl. real tickets, XCI partitions,
# NUP base/update/DLC layering) lives in scripts/setup.py; this wrapper just makes
# sure the bundled tools exist: hactool (patched, see engine/patches/) for NSP/XCI.
# For .nup files with zstd-compressed files you'll also need tools/zstd (the build
# scripts and CI bundle it) or a system zstandard module.
set -e
cd "$(dirname "$0")/.."
NSP=${1:?usage: extract.sh <game.nsp|xci|nup> <prod.keys> [title.keys]}
KEYS=${2:?usage: extract.sh <game.nsp|xci|nup> <prod.keys> [title.keys]}
TITLEKEYS=${3:-}

HACTOOL=tools/hactool
case "$NSP" in
  *.nup|*.NUP) ;;   # parsed natively by setup.py, no hactool needed for this step
  *)
    if [ ! -x "$HACTOOL" ]; then
      echo "building hactool (with the BKTR-layout patch from engine/patches)..."
      mkdir -p tools
      WORK=$(mktemp -d)
      git clone -q --depth 1 https://github.com/SciresM/hactool.git "$WORK/hactool"
      cp "$WORK/hactool/config.mk.template" "$WORK/hactool/config.mk"
      if [ -f engine/patches/hactool-bktr-layout.patch ]; then
        (cd "$WORK/hactool" && git apply "$OLDPWD/engine/patches/hactool-bktr-layout.patch") || true
      fi
      (cd "$WORK/hactool" && make -j4 >/dev/null 2>&1 && cp hactool "$OLDPWD/tools/hactool")
      rm -rf "$WORK"
    fi
    ;;
esac

rm -rf game
python3 scripts/setup.py --game="$NSP" --keys="$KEYS" ${TITLEKEYS:+--titlekeys="$TITLEKEYS"} --out-dir=game
echo "done: game/exefs ($(du -sh game/exefs | cut -f1)), game/romfs ($(du -sh game/romfs | cut -f1))"

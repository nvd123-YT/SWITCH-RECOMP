#!/bin/sh
# Layer an update (or DLC) dump (.nsp/.xci/.nup) over the extracted base game in game/.
# usage: scripts/layer-update.sh <update-or-dlc> <prod.keys> [title.keys]
# order matters: base first (scripts/extract.sh), then update, then DLC.
# the update's exefs must win: newer game code (and, for MK8D, an SDK build whose
# NSOs carry the .eh_frame headers the recompiler's analyzer needs).
set -e
cd "$(dirname "$0")/.."
NSP=${1:?usage: layer-update.sh <update-or-dlc> <prod.keys> [title.keys]}
KEYS=${2:?usage: layer-update.sh <update-or-dlc> <prod.keys> [title.keys]}
TITLEKEYS=${3:-}
. ./game.config
HACTOOL=tools/hactool
case "$NSP" in
  *.nup|*.NUP) ;;
  *)
    if [ ! -x "$HACTOOL" ]; then
      echo "tools/hactool missing: run scripts/extract.sh once first (it builds hactool)"; exit 1
    fi
    ;;
esac
[ -d "$EXTRACTED_DIR/exefs" ] || { echo "$EXTRACTED_DIR/exefs missing: run scripts/extract.sh <base> <prod.keys> first"; exit 1; }
python3 scripts/setup.py --game="$NSP" --keys="$KEYS" ${TITLEKEYS:+--titlekeys="$TITLEKEYS"} --out-dir="$EXTRACTED_DIR"
echo "layered $(basename "$NSP") over $EXTRACTED_DIR"

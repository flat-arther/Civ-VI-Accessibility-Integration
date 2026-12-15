#!/bin/sh
# Link this checkout into the game's Mods folder for development. Edits under
# src/ are live.
#
# A plain link to src/ would give the Mac game the Windows cinematic audio,
# which it cannot play. So the Mods entry points at a folder in the CAI
# directory holding links to everything in src/ except that audio, and a link
# to mac/audio, the same files in the Mac game's format, in its place. Run
# this again when a file or folder is added directly under src/ or
# src/Platforms/Windows/, or after uninstall.sh, which removes the CAI
# directory.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$ROOT/src"
SUPPORT="$HOME/Library/Application Support/Sid Meier's Civilization VI"
ENTRY="$SUPPORT/Sid Meier's Civilization VI/Mods/CivVi-Accessibility-Integration"
MOD="$SUPPORT/CAI/dev-mod"

if [ -e "$ENTRY" ] && [ ! -L "$ENTRY" ]; then
  echo "$ENTRY is an installed copy of the mod; remove it first to use this checkout" >&2; exit 1
fi

mkdir -p "$MOD/Platforms/Windows"
find "$MOD" -type l -delete
for f in "$SRC"/*; do
  [ "$(basename "$f")" = Platforms ] || ln -s "$f" "$MOD/"
done
for f in "$SRC"/Platforms/Windows/*; do
  [ "$(basename "$f")" = audio ] || ln -s "$f" "$MOD/Platforms/Windows/"
done
ln -s "$ROOT/mac/audio" "$MOD/Platforms/Windows/audio"
mkdir -p "$(dirname "$ENTRY")"
ln -sfn "$MOD" "$ENTRY"
echo "linked $ENTRY to $SRC, with the Mac cinematic audio"

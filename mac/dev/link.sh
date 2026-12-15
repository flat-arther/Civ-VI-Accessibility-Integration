#!/bin/sh
# Link this checkout's src/ into the game's Mods folder for development, as
# on Windows. Edits under src/ are live.
set -e
SRC="$(cd "$(dirname "$0")/../../src" && pwd)"
SUPPORT="$HOME/Library/Application Support/Sid Meier's Civilization VI"
ENTRY="$SUPPORT/Sid Meier's Civilization VI/Mods/CivVi-Accessibility-Integration"

if [ -e "$ENTRY" ] && [ ! -L "$ENTRY" ]; then
  echo "$ENTRY is an installed copy of the mod; remove it first to use this checkout" >&2; exit 1
fi

mkdir -p "$(dirname "$ENTRY")"
ln -sfn "$SRC" "$ENTRY"
echo "linked $ENTRY to $SRC"

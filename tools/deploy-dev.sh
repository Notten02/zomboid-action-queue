#!/usr/bin/env bash
# Copies the working copy into ~/Zomboid/Workshop so the game loads it as a local mod and the in-game Workshop uploader
# can publish it. Run it again after every change (the game reads the files at startup, and Lua again on a reload).
#
# A copy, not a symlink: through a symlink the game builds doubled paths and fails to read the mod's scripts, and the
# mod list does not show it. Only Contents/ and the Workshop preview and description are copied: the repo's docs, tests
# and tools stay out.
#
# workshop.txt: the description lines come from workshop/description.txt; every other line (the id the uploader adds
# after the first upload, title, tags, visibility) is kept from the existing file.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${ZOMBOID_DIR:-$HOME/Zomboid}/Workshop/ActionQueueDisplay"

mkdir -p "$TARGET"
rsync -a --delete "$REPO/Contents/" "$TARGET/Contents/"
echo "copied $REPO/Contents -> $TARGET/Contents"

cp "$REPO/workshop/preview.png" "$TARGET/preview.png"
WS="$TARGET/workshop.txt"
{
    if [ -f "$WS" ]; then
        grep -v '^description=' "$WS"
    else
        printf 'version=1\ntitle=Action Queue Display\ntags=Build 42;Interface;QoL\nvisibility=private\n'
    fi
    sed 's/^/description=/' "$REPO/workshop/description.txt"
} > "$WS.tmp"
mv "$WS.tmp" "$WS"
echo "wrote $TARGET/preview.png and $WS"

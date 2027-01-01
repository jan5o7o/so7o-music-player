#!/bin/sh
# Build both binaries for one release (Standard base.en + Bigger Lyrics Model small.en) into dist/.
# Usage: apps/music-player-local/make-all.sh
set -eu
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
rm -rf "$SCRIPT_DIR/dist"
SO7O_VARIANT=standard "$SCRIPT_DIR/make-app.sh"
SO7O_VARIANT=bigger "$SCRIPT_DIR/make-app.sh"
echo ""
echo "==> both variants ready"
ls -lh "$SCRIPT_DIR/dist/"*.dmg "$SCRIPT_DIR/dist/"*.zip

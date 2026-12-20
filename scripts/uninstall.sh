#!/bin/sh
set -u
PLUGIN_DIR="${OC_PLUGIN_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
. "$PLUGIN_DIR/scripts/common.sh"
"$BIN/ksmbd.control" -s >/dev/null 2>&1 || true
pkill -f "ksmbd.mountd" 2>/dev/null || true
sleep 1
rmmod ksmbd 2>/dev/null || true
echo "[OC ksmbd] SMB server stopped. Config kept in $DATA_DIR (delete it to reset)."
exit 0

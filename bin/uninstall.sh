#!/bin/sh
set -u
PLUGIN_DIR="${OC_PLUGIN_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
. "$PLUGIN_DIR/bin/common.sh"
"$BIN/ksmbd.control" -s >/dev/null 2>&1 || true
pkill -f "ksmbd.mountd" 2>/dev/null || true
sleep 1
rmmod ksmbd 2>/dev/null || true
# give the Entware Samba boot script back, if 2.x disabled it
[ -f "$SMB_OFF" ] && [ ! -f "$SMB_INIT" ] && mv "$SMB_OFF" "$SMB_INIT" && echo "[Samba Share] Entware Samba boot script restored (not started)."
echo "[Samba Share] SMB server stopped. Config kept in $DATA_DIR (delete it to reset)."
exit 0

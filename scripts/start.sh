#!/bin/sh
# OpenCreator ksmbd - loads the modules and runs ksmbd.mountd in the foreground.
set -u
PLUGIN_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$PLUGIN_DIR/scripts/common.sh"

oc_links
mkdir -p "$DATA_DIR"
[ -f "$DATA_DIR/ksmbd.conf" ] || cp "$PLUGIN_DIR/etc/ksmbd.conf.default" "$DATA_DIR/ksmbd.conf"
[ -f "$DATA_DIR/ksmbdpwd.db" ] || : > "$DATA_DIR/ksmbdpwd.db"

if pidof smbd >/dev/null 2>&1; then
    echo "[OC ksmbd] Samba (smbd) holds port 445: stop or uninstall the Samba plugin." >&2
    sleep 60; exit 1
fi
oc_modules || { sleep 60; exit 1; }

# leftovers from a previous run
"$BIN/ksmbd.control" -s >/dev/null 2>&1 || true
sleep 1

"$BIN/ksmbd.mountd" -n -C "$DATA_DIR/ksmbd.conf" -P "$DATA_DIR/ksmbdpwd.db" &
PID=$!
trap '"$BIN/ksmbd.control" -s >/dev/null 2>&1; kill $PID 2>/dev/null; exit 0' TERM INT HUP
wait $PID

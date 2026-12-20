#!/bin/sh
# Shared by start/install/update/uninstall
DATA_DIR="/usr/data/opencreator/oc_ksmbd_data"
MODS="nls_utf8 md4 md5 sha512_generic ksmbd"
TOOLS="mountd adduser addshare control"
BIN="$PLUGIN_DIR/bin"
export LD_LIBRARY_PATH="$PLUGIN_DIR/lib"

oc_links() {
    for t in $TOOLS; do ln -sf ksmbd.tools "$BIN/ksmbd.$t"; done
}

oc_modules() {
    for m in $MODS; do
        [ -d "/sys/module/$m" ] && continue
        insmod "$PLUGIN_DIR/modules/$m.ko" || { echo "[OC ksmbd] ERROR: insmod $m.ko failed"; return 1; }
    done
}

oc_setup() {
    [ -d /usr/data/opencreator ] || { echo "[OC ksmbd] ERROR: this plugin is for the Creator 5"; exit 1; }
    KREL="$(uname -r)"
    [ "$KREL" = "5.10.186+" ] || { echo "[OC ksmbd] ERROR: modules are built for kernel 5.10.186+, this printer runs $KREL."; exit 1; }
    for m in $MODS; do
        [ -f "$PLUGIN_DIR/modules/$m.ko" ] || { echo "[OC ksmbd] ERROR: missing modules/$m.ko"; exit 1; }
    done
    for l in libglib-2.0.so.0 libnl-3.so.200 libnl-genl-3.so.200 libpcre.so.1; do
        [ -f "$PLUGIN_DIR/lib/$l" ] || { echo "[OC ksmbd] ERROR: missing lib/$l"; exit 1; }
    done
    [ -f "$BIN/ksmbd.tools" ] || { echo "[OC ksmbd] ERROR: missing bin/ksmbd.tools"; exit 1; }
    chmod 755 "$BIN/ksmbd.tools" "$PLUGIN_DIR"/scripts/*.sh "$PLUGIN_DIR"/lib/* 2>/dev/null || true
    chmod 644 "$PLUGIN_DIR"/modules/*.ko 2>/dev/null || true
    oc_links
    mkdir -p "$DATA_DIR"
    [ -f "$DATA_DIR/ksmbd.conf" ] || cp "$PLUGIN_DIR/etc/ksmbd.conf.default" "$DATA_DIR/ksmbd.conf"
    [ -f "$DATA_DIR/ksmbdpwd.db" ] || : > "$DATA_DIR/ksmbdpwd.db"
    chmod 600 "$DATA_DIR/ksmbdpwd.db"
    if pidof smbd >/dev/null 2>&1; then
        echo "[OC ksmbd] WARNING: Samba (smbd) is running and holds port 445."
        echo "[OC ksmbd] Stop or uninstall the Samba plugin, then restart this one."
    fi
    echo "[OC ksmbd] Share: \\\\<printer IP>\\printer_data (guest). Config: $DATA_DIR/ksmbd.conf"
}

#!/bin/sh
# Shared by start/install/update/uninstall
DATA_DIR="/usr/data/opencreator/samba_share_data"
MODS="nls_utf8 md4 md5 sha512_generic ksmbd"
TOOLS="mountd adduser addshare control"
BIN="$PLUGIN_DIR/bin"
export LD_LIBRARY_PATH="$PLUGIN_DIR/lib"

oc_links() {
    for t in $TOOLS; do ln -sf ksmbd.tools "$BIN/ksmbd.$t"; done
}

# ksmbd caricato ma diverso dal .ko del plugin (update): va scaricato e ricaricato
oc_ksmbd_stale() {
    [ -d /sys/module/ksmbd ] || return 1
    have=$(cat /sys/module/ksmbd/srcversion 2>/dev/null)
    want=$(grep -a -o 'srcversion=[0-9A-F]*' "$PLUGIN_DIR/modules/ksmbd.ko" 2>/dev/null | head -1 | cut -d= -f2)
    [ -n "$have" ] && [ -n "$want" ] && [ "$have" != "$want" ]
}

oc_modules() {
    if oc_ksmbd_stale; then
        echo "[Samba Share] ksmbd.ko aggiornato: ricarico il modulo"
        "$BIN/ksmbd.control" -s >/dev/null 2>&1 || true
        sleep 1
        rmmod ksmbd 2>/dev/null || echo "[Samba Share] WARNING: rmmod ksmbd fallito, resta il modulo vecchio fino al riavvio"
    fi
    for m in $MODS; do
        [ -d "/sys/module/$m" ] && continue
        insmod "$PLUGIN_DIR/modules/$m.ko" || { echo "[Samba Share] ERROR: insmod $m.ko failed"; return 1; }
    done
}

# Buffer di ricezione TCP: ksmbd (nel kernel) usa quelli di sistema, e i valori di
# fabbrica (rmem_max 176 KB) rallentano moltissimo le scritture dal PC. Samba di
# Entware se li alzava da solo. Alza solo, non abbassa mai valori gia' piu' grandi.
oc_raise() { # file valore
    [ -w "$1" ] || return 0
    cur=$(cat "$1" 2>/dev/null || echo 0)
    [ "${cur:-0}" -lt "$2" ] 2>/dev/null && echo "$2" > "$1"
    return 0
}
oc_tune_net() {
    oc_raise /proc/sys/net/core/rmem_max 4194304
    oc_raise /proc/sys/net/core/rmem_default 1048576
    f=/proc/sys/net/ipv4/tcp_rmem
    if [ -w "$f" ]; then
        set -- $(cat "$f")
        mid=$2; max=$3
        [ "$mid" -lt 262144 ] && mid=262144
        [ "$max" -lt 4194304 ] && max=4194304
        echo "$1 $mid $max" > "$f"
    fi
    echo "[Samba Share] TCP receive buffers: rmem_max=$(cat /proc/sys/net/core/rmem_max) tcp_rmem=$(cat "$f" 2>/dev/null)"
}

SMB_INIT="/opt/etc/init.d/S91smb"
SMB_OFF="/opt/etc/init.d/_S91smb.disabled-by-samba-share"

oc_disable_entware_samba() {
    if [ -f "$SMB_INIT" ]; then
        echo "[Samba Share] Disabling the Entware Samba boot script (replaced by ksmbd)."
        "$SMB_INIT" stop >/dev/null 2>&1 || true
        mv "$SMB_INIT" "$SMB_OFF"
    fi
    if pidof smbd nmbd >/dev/null 2>&1; then
        echo "[Samba Share] Stopping the old Entware Samba (smbd/nmbd)."
        killall smbd nmbd 2>/dev/null || true
    fi
}

oc_setup() {
    [ -d /usr/data/opencreator ] || { echo "[Samba Share] ERROR: this plugin is for the Creator 5"; exit 1; }
    KREL="$(uname -r)"
    [ "$KREL" = "5.10.186+" ] || { echo "[Samba Share] ERROR: modules are built for kernel 5.10.186+, this printer runs $KREL."; exit 1; }
    for m in $MODS; do
        [ -f "$PLUGIN_DIR/modules/$m.ko" ] || { echo "[Samba Share] ERROR: missing modules/$m.ko"; exit 1; }
    done
    for l in libglib-2.0.so.0 libnl-3.so.200 libnl-genl-3.so.200 libpcre.so.1; do
        [ -f "$PLUGIN_DIR/lib/$l" ] || { echo "[Samba Share] ERROR: missing lib/$l"; exit 1; }
    done
    [ -f "$BIN/ksmbd.tools" ] || { echo "[Samba Share] ERROR: missing bin/ksmbd.tools"; exit 1; }
    chmod 755 "$BIN/ksmbd.tools" "$PLUGIN_DIR"/bin/*.sh "$PLUGIN_DIR"/lib/* 2>/dev/null || true
    chmod 644 "$PLUGIN_DIR"/modules/*.ko 2>/dev/null || true
    oc_links
    mkdir -p "$DATA_DIR"
    [ -f "$DATA_DIR/ksmbd.conf" ] || cp "$PLUGIN_DIR/etc/ksmbd.conf.default" "$DATA_DIR/ksmbd.conf"
    [ -f "$DATA_DIR/ksmbdpwd.db" ] || : > "$DATA_DIR/ksmbdpwd.db"
    chmod 600 "$DATA_DIR/ksmbdpwd.db"
    # 1.x ran Entware Samba: stop it and keep Entware from starting it at boot (ksmbd needs port 445)
    oc_disable_entware_samba
    echo "[Samba Share] Share: \\\\<printer IP>\\printer_data (guest). Config: $DATA_DIR/ksmbd.conf"
}

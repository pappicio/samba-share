#!/bin/sh
# Run on the build VM after build.sh (or the manual build): copies the
# compiled modules, ksmbd.tools and its libraries into this plugin.
set -eu
P="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
KS="${KS:-$HOME/ksmbd-c5}"        # ksmbd.ko + md4/md5/sha512_generic/nls_utf8 .ko (stripped)
PKG="${PKG:-$HOME/ksmbd-pkg}"     # sbin/ksmbd.tools + lib/*.so*
for m in nls_utf8 md4 md5 sha512_generic ksmbd; do cp "$KS/$m.ko" "$P/modules/"; done
cp "$PKG/sbin/ksmbd.tools" "$P/bin/"
cp "$PKG"/lib/* "$P/lib/"
chmod 755 "$P/bin/ksmbd.tools" "$P"/lib/*; chmod 644 "$P"/modules/*.ko
ls -l "$P/modules" "$P/bin" "$P/lib"

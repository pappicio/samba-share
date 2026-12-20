#!/bin/sh
# Full rebuild on the Ubuntu VM with the Ingenic X2600 SDK.
# Kernel tree must already be configured in $KO (defconfig x2600e_halley_v1.0,
# CONFIG_LOCALVERSION="+", CRYPTO_MD4/MD5/SHA512 and NLS_UTF8 = m, modules built).
set -eu
SDK="${SDK:-$HOME/x2600-sdk/ingenic-linux-kernel4.4.94-kernel5.10-x2600-v2.0-20230906}"
K="$SDK/kernel/kernel-5.10"; B="$SDK/buildroot"
KO="${KO:-$HOME/kbuild-c5}"
TC="${TC:-$HOME/ingenic-toolchain/mips-xburst2-linux-toolchain-r6.0.0/bin/mips-xburst2-linux-gnu-}"
OUT="$HOME/ksmbd-c5"; PKG="$HOME/ksmbd-pkg"

# 1) ksmbd kernel module (backport), patched for 5.10 without IPv6
[ -d ~/ksmbd ] || git clone https://github.com/namjaejeon/ksmbd ~/ksmbd
cd ~/ksmbd
for f in transport_ipc.c smb2pdu.c; do
  grep -q 'lockdep_assert_not_held(l) do' $f || sed -i '1i #include <linux/lockdep.h>\n#ifndef lockdep_assert_not_held\n#define lockdep_assert_not_held(l) do { (void)(l); } while (0)\n#endif' $f
done
echo ">> transport_tcp.c: wrap the AF_INET6 kthread_run branch in #if IS_ENABLED(CONFIG_IPV6) if not done yet"
make -C "$K" O="$KO" ARCH=mips CROSS_COMPILE="$TC" M="$PWD" modules
mkdir -p "$OUT"; cp ksmbd.ko "$OUT/"
for m in crypto/md4 crypto/md5 crypto/sha512_generic fs/nls/nls_utf8; do cp "$KO/$m.ko" "$OUT/"; done
for f in "$OUT"/*.ko; do "${TC}strip" --strip-debug "$f"; done

# 2) ksmbd-tools (needs autoconf >= 2.70 in ~/.local, buildroot libglib2 libnl built)
export PATH="$HOME/.local/bin:$B/output/host/bin:$PATH" PKG_CONFIG="$B/output/host/bin/pkg-config"
[ -d ~/ksmbd-tools ] || git clone https://github.com/cifsd-team/ksmbd-tools ~/ksmbd-tools
cd ~/ksmbd-tools
mkdir -p compat/linux; cp "$K/include/uapi/linux/btrfs.h" "$K/include/uapi/linux/btrfs_tree.h" compat/linux/
[ -f configure ] || ./autogen.sh
[ -f Makefile ] || ./configure --host=mips-linux-gnu --prefix=/usr --sysconfdir=/etc --localstatedir=/var
make -j"$(nproc)" CPPFLAGS="-I$PWD/compat -D__user="
rm -rf ~/ksmbd-out; make install DESTDIR="$HOME/ksmbd-out" CPPFLAGS="-I$PWD/compat -D__user="
rm -rf "$PKG"; mkdir -p "$PKG/sbin" "$PKG/lib"
cp ~/ksmbd-out/usr/libexec/ksmbd.tools "$PKG/sbin/"
T="$B/output/target"
for l in libglib-2.0.so.0 libnl-3.so.200 libnl-genl-3.so.200 libpcre.so.1; do
  cp -L "$(ls $T/usr/lib/$l $T/lib/$l 2>/dev/null | head -1)" "$PKG/lib/"
done
echo "done: now run build/collect.sh"

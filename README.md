# samba-share (ksmbd)

Version 2.x of the Samba Share OpenCreator plugin for the **Flashforge Creator 5 Pro**: an SMB file share served by
**ksmbd**, the SMB server that runs inside the Linux kernel, in place of Samba (Entware).

| | RAM (RSS) |
|---|---|
| Samba (smbd + notifyd + cleanupd + nmbd) | about 58 MB |
| ksmbd (2 × ksmbd.mountd, the rest is kernel threads) | about 5.5 MB |

## What you get

- `\\<printer IP>\printer_data` → `/usr/data`, read/write, **guest** (no user or password), files written as root, the same share the Samba plugin gave.
- SMB 2.1 / 3.x. SMB1 and NetBIOS are off, so open it **by IP** (the name is not announced).

## Install

1. Updating from 1.x stops the old Entware Samba by itself (both want port 445).
2. Install or update `samba-share` from the OpenCreator plugin catalog or from this repo.
3. From Windows: `\\192.168.x.x\printer_data`.

## Configuration

`/usr/data/opencreator/samba_share_data/ksmbd.conf` (created on first start, never overwritten by updates).
Restart the plugin after editing. Users (optional):
`LD_LIBRARY_PATH=<plugin>/lib <plugin>/bin/ksmbd.adduser -P /usr/data/opencreator/samba_share_data/ksmbdpwd.db -a NAME`

Guest access to Windows needs `guest ok = yes` in `[global]` (for `IPC$`) and
encryption/signing disabled. Both are already set in the default file.

## What's inside

- `modules/`: `ksmbd.ko` (backport from namjaejeon/ksmbd, patched for 5.10 without IPv6) plus `md4`, `md5`, `sha512_generic`, `nls_utf8`, all built for `5.10.186+`.
- `bin/ksmbd.tools`: ksmbd-tools (multi-call, `ksmbd.mountd` etc. are symlinks made at start).
- `lib/`: glib, libnl, pcre from the SDK Buildroot.
- `build/build.sh` + `build/collect.sh`: full rebuild on the SDK VM.

Uninstall stops the server and unloads `ksmbd`; the config folder is kept.

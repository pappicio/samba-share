# OpenCreator SoC Plugin - samba-share (ksmbd)

Samba Share OpenCreator plugin for the **Flashforge Creator 5 Pro**: an SMB file share of `/usr/data`.

> **Disclaimer**
>
> This plugin is provided "as is", without warranty of any kind, express or implied. Whoever installs or uses it does so entirely at
> their own risk and under their own full responsibility. To the maximum extent permitted by law, the author accepts no
> liability of any kind for any damage, loss or injury, direct or indirect, to the printer, to prints, to property, to data or
> to people, arising from installing it, using it or not being able to use it. By installing it you accept these terms.

**Since 2.0 it is native**: the share is served by **ksmbd**, the SMB server built into the Creator's
Linux kernel, instead of Entware Samba. It uses **about one tenth of the RAM** and is **much faster**.
Updating from 1.x stops the old Samba by itself.

| | RAM (RSS) |
|---|---|
| 1.x: Entware Samba (smbd + notifyd + cleanupd + nmbd) | about 58 MB |
| 2.x: ksmbd (2 × ksmbd.mountd, the rest is kernel threads) | about 3 MB |

## Printers with 256 MB of memory

**Not recommended there.** It always keeps about 3 MB of RAM (a little more while files are copied), and it cannot be moved to
an SBC, because it shares the files of the printer. On such a printer install and update say so and ask, yes or no: you decide.

- **Install**, answer no: nothing is installed. Without a terminal (from the touchscreen, for example) it cannot ask, and it is
  not installed: use SSH.
- **Update**, answer no: the plugin is turned off (`oc-plugin enable samba-share` turns it on again). After a yes it does not ask
  again.

## Why it is faster

Samba is a userspace daemon: every read and write passes from the kernel to smbd and back.
ksmbd handles SMB inside the kernel, next to the filesystem and the network stack, so file data
skips that round trip. On the Creator's small MIPS CPU this is clearly noticeable when copying
G-code, timelapses and backups.

## What you get

- `\\<printer IP>\printer_data` → `/usr/data`, read/write, **guest** (no user or password), files written as root, the same share as 1.x.
- SMB 2.1 / 3.x. SMB1 and NetBIOS are off, so open it **by IP** (the name is not announced).

## Install

1. Install or update `samba-share` from the OpenCreator plugin catalog or from this repo.
2. Updating from 1.x stops the old Entware Samba by itself (both want port 445).
3. From Windows: `\\192.168.x.x\printer_data`.

## Configuration

`/usr/data/opencreator/samba_share_data/ksmbd.conf` (created on first start, never overwritten by updates).
Restart the plugin after editing. Users (optional):

```sh
LD_LIBRARY_PATH=<plugin>/lib <plugin>/bin/ksmbd.adduser -P /usr/data/opencreator/samba_share_data/ksmbdpwd.db -a NAME
```

Guest access from Windows needs `guest ok = yes` in `[global]` (for `IPC$`) and
encryption/signing disabled. Both are already set in the default file.

## What's inside

- `modules/`: `ksmbd.ko` (backport from namjaejeon/ksmbd, patched for 5.10 without IPv6) plus `md4`, `md5`, `sha512_generic`, `nls_utf8`, all built for `5.10.186+`.
- `bin/ksmbd.tools`: ksmbd-tools (multi-call, `ksmbd.mountd` etc. are symlinks made at start).
- `lib/`: glib, libnl, pcre from the SDK Buildroot.
- `build/build.sh` + `build/collect.sh`: full rebuild on the SDK VM.

Uninstall stops the server and unloads `ksmbd`; the config folder is kept.

## 2.0.2: scritture veloci

All'avvio il servizio alza i buffer di ricezione TCP del kernel (`rmem_max` 4 MB, `rmem_default` 1 MB, `tcp_rmem` max 4 MB).
ksmbd gira nel kernel e usa i valori di sistema: con quelli di fabbrica (176 KB) le scritture dal PC erano lentissime, le letture no.
I valori vengono solo alzati, mai abbassati.

## 2.0.3: niente blocchi in salvataggio

`oplocks = no` nella condivisione di default: Moonraker e Klipper aprono gli stessi file che Windows tiene aperti, e ksmbd restava ad aspettare che Windows rilasciasse il lock (salvataggi fermi per qualche secondo, a tratti).
Chi ha gia' `samba_share_data/ksmbd.conf` lo aggiunge a mano sotto `[printer_data]`: gli update non toccano quel file.

## What it installs or checks

The OpenCreator plugins work together, so installing or updating any of them checks that these are present on both
machines, and installs the missing ones:

| Machine | Plugin | What it is for |
|---|---|---|
| Creator 5 (SoC) | [api-server](https://github.com/pappicio/api-server) | dashboard of the Creator, SoC / tunneled switch, sync with the SBC |
| SBC | [oc-plugin manager for SBC](https://github.com/pappicio/oc-plugin-manager-for-SBC-) | `oc-plugin` on the SBC: installs and starts its plugins |
| SBC | [oc-tunneled-mode-monitor](https://github.com/pappicio/oc-tunneled-mode-monitor) | dashboard of the SBC, SoC / tunneled switch, sync with the Creator |

The two machines find each other with OpenCreator's own link ([oc-plugin link](https://opencreatorcfw.github.io/cfw/rpi-klipper/link/)): mDNS is not needed any more. The plugins opencreator-mdns and oc-tunneled-mdns are removed when all the plugins on both machines are up to date.

For itself, this plugin also installs or checks:

- turns off the Entware Samba at boot, if it is there: it uses the same port

- **At install** it asks if an SBC is connected. If yes, it asks IP address (suggested when the two are linked), user `[pi]`,
  SSH port `[22]` and password. Without an SBC, only the Creator side is installed.
- What is already there is updated only when its repository has a newer version; its settings stay. The password goes to `ssh` only and is not stored.
- **An update** asks for the other machine only if something is missing there or too old.
- If the other machine is off or the password is wrong, this plugin is installed all the same.
- During a print nothing of this is installed. To run the check later, from the plugin folder: `sh scripts/oc-peer.sh`
- **Uninstalling** removes only this plugin, never the ones in the table.

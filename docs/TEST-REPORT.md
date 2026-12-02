# Alt-F 1.1RC1 (kernel 6.12.120) — test report

Firmware: `Alt-F-1.1RC1-DNS-320-rev-Ax.bin` (+ `.sha1`), branch `modernize`, commit `8bf4be1`.
Built in WSL2 (Debian 10 build chroot), tested 2026-12-02.

## How it was tested

There is no emulator for the DNS-320's Kirkwood SoC, so the firmware was booted
under QEMU on the closest board QEMU has (`versatilepb`: ARMv5 CPU like the
Kirkwood, 128 MB RAM like the DNS-320), using **the real firmware images**:

- the base image that goes into the flash (`rootfs.arm.sqall.xz`) as initrd,
  booted through `/init`'s "squash-rd" path exactly as on the NAS;
- the extra image (`rootfs.arm.sqimage.xz`) stacked with aufs, like the UBI
  volume on the NAS (fetched over tftp instead of read from NAND);
- a NOR flash for the settings, using the same jffs2 code as the DNS-320;
- two 2 GB disks.

Only the kernel and its modules differ: same 6.12.120 source, patches,
config and compiler, plus the drivers of the emulated board.

Re-run: `scripts/qemu-boot-test.sh image|start|stop|cmd`, then
`scripts/qemu-svc-test.sh [web pages services]` (see the script headers).

## Results

| Area | Test | Result |
|---|---|---|
| Image | kernel 2.49 MB / initramfs 2.89 MB, both ≤ 3 MB; mkfw split + compare + mkimage checks | PASS |
| Image | every program finds its shared libraries (531 ELF files) | PASS (1 optional tool, see below) |
| Boot | squash-rd boot, aufs root, extra image stacked, all init scripts | PASS |
| Network | DHCP at boot and lease renewal, gateway, DNS, /etc/hosts | PASS |
| Web UI | first login sets password; salted login; session cookie | PASS |
| Web UI | first-login wizard: host, time zone, NTP, disk wizard, user, shares, packages folder, save settings | PASS |
| Web UI | all 70 pages load without shell errors | PASS |
| Web UI | HTTPS (stunnel, generated certificate) | PASS |
| Disks | disk wizard RAID1 + ext4 (swap md0 + data md1), mounted, in fstab | PASS |
| Disks | disks present at boot get their bay and are automounted | PASS |
| Disks | RAID1: fail a disk → degraded but data readable → re-add → resync `[UU]` | PASS |
| Settings | save to flash, reboot, everything restored (TZ, users, passwords, shares, network) | PASS |
| Settings | RAID assembled, data and Alt-F folder mounted after reboot | PASS |
| SSH | root login (dropbear) | PASS |
| SFTP | upload + download | PASS |
| SMB | list shares (SMB3), 1 MB write/read/delete, read-only share refuses writes, wrong password refused, **SMB1 refused** | PASS |
| FTP | login over TLS (vsftpd), upload + download | PASS |
| rsync | daemon lists modules | PASS |
| NFS | export, mount, write through NFS | PASS |
| Users | create user (passwd, groups, samba user, home folder on RAID) | PASS |

## Bugs found by these tests, and fixed

Most were caused by the big jumps (busybox 1.20 → 1.38, kernel 4.14 → 6.12,
openssl 1.1 → 3.5); several would have made the NAS unreachable or unusable.

1. **Boot ran read-only**: the `/rootmnt`, `/newroot`, `/boot` mount points were
   empty dirs, which git does not store → created at build time.
2. **DHCP**: busybox' `udhcpc` had no default interface, and the saved
   `client udhcpc` line made `ifup` call a removed option → no DHCP client after
   boot (no lease renewal). Fixed, also in settings restored from older versions.
3. **Users**: busybox `adduser` had no UID range (LAST_ID=0) → restored defaults.
4. **Init scripts**: no service's initialisation ran (busybox 1.38 prints
   "is a function", the script expected "is a shell function") → no samba/cron
   dirs, no certificates.
5. **HTTPS certificate** not generated (openssl 3 rejects an empty IP in the
   certificate) → fallback to the interface address.
6. **Poweroff/Reboot** from the web UI: the applets were not enabled.
7. **Stopping NFS hung forever** (kernel 6.x nfsd threads ignore signals) →
   the disk wizard, eject and "StopAll" hung. Stopped properly now, and no
   service stop can hang the system any more.
8. **RAID creation failed** (mdadm 4 refuses a chunk size for RAID1).
9. **Disks present at boot were ignored** (busybox 1.38 coldplug events) → no
   bay, no automount, RAID not assembled after reboot.
10. **Samba writes hung / user tools crashed** after the Alt-F packages folder
    was mounted (it hid samba's state dir) → samba uses fixed paths.
11. cron crontab, atd job dirs, status page (filesystem check date), pages that
    hung on empty parameters (66 places), host page awk error.

## Not testable off-device (check after flashing)

- Kirkwood hardware: SATA controller, ethernet (mv643xx), NAND flash, fan
  control, temperature, LEDs, buttons, power-off/auto-power-on — only on the box.
- The device tree for the DNS-320 rev A (`kirkwood-dns320-a.dtb`) is compiled
  and appended, but only the real box proves it.
- Flashing through the web UI (needs the NAND partitions) and the kernel/u-boot
  handover.
- Real-world speed (QEMU is far slower than the NAS).

## Before you flash

1. **Keep your recovery path ready** (you said you have USB/serial recovery).
2. **Save your settings** (System → Settings → Download) and note your IP.
3. **Packages installed on disk** (the `Alt-F` folder) were built for the old
   firmware (OpenSSL 1.1, kernel 4.14). They are stacked *over* the new firmware
   at boot and can replace new programs with old ones. Before flashing, note
   what is installed (Packages → Alt-F) and remove them, or rename the `Alt-F`
   folder on the disk; reinstall later only what still works. The online
   package feeds (SourceForge) also only have old-firmware packages.
4. Your RAID/disks and saved settings are kept; settings from the old version
   are converted at boot where needed (DHCP line, samba paths).

## Open items

- **Status page is public** (decided: kept, as in the original Alt-F design):
  `status.cgi` shows disks, network, errors and SMB clients without login to
  anyone on the LAN. All other pages require login (tested).
- `samba-regedit` needs the separate ncurses-form/panel packages (optional tool).
- Samba 4.15 is end of life; updating it is a larger job (new build deps).
- `portmap` (NFS) and some libraries are still old; not network-exposed beyond NFS.
- QEMU-only quirk seen once: a write to the *emulated* NOR flash failed and
  hung that boot; it did not recur and the jffs2 filesystem recovered itself.

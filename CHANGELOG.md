# Changelog

All notable changes to Alt-F are documented in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the version
follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

The newest `## [version]` section is the version of the project. Each pull
request adds one new section; see [CONTRIBUTING.md](CONTRIBUTING.md).

## [2.0.0-rc.30] - unreleased

### Changed

- Status page: autorefresh sends no requests while the page is hidden (another
  tab, minimized window or locked screen), and ticking the box again no longer
  starts a second set of timers.
- Status page: `smartctl` and `smbstatus` run at most once a minute, so disk
  health, temperature, power status and SMB clients can be up to a minute old.
  On a busy single-core box these two programs took a noticeable share of the
  CPU on each refresh.

### Fixed

- Host Setup applies DNS changes without cycling Ethernet. IPv4 interface
  settings take effect after saving and restarting, and the page shows
  when a restart is pending.

## [2.0.0-rc.29] - unreleased

### Changed

- `.github/CODEOWNERS` names Ward as owner of every file, so a pull request
  to `main` also needs his approval through code owner review.

## [2.0.0-rc.28] - unreleased

### Fixed

- NFS backups to the DNS-320 timed out at the last stage, after page
  allocation failures under concurrent FTP, SMB and NFS load (issue #110). On
  boxes with 128 MB RAM, `rcS` now sets `vm.min_free_kbytes=4096`,
  `vm.dirty_background_ratio=5` and `vm.dirty_ratio=10` at boot, before
  `/etc/sysctl.conf` is applied, so a value set there still wins. The nfsd
  thread count is unchanged.

## [2.0.0-rc.27] - unreleased

### Fixed

- `scripts/qemu-svc-test.sh`: the `setup` step failed in a new emulator folder,
  whose disks are blank. It now formats `/dev/sdb` as ext4 when it holds no
  filesystem and mounts it. The success checks can no longer be satisfied by
  the serial console's echo of the command. Test tooling only; not part of the
  firmware image.
- `scripts/qemu-boot-test.sh cmd` could cut off a command's output when the
  console wrapped the echoed command right before the end marker, which
  reported a successful command as failed.

## [2.0.0-rc.26] - unreleased

### Added

- The web UI can be added to a home screen as a web app. The index page and
  the shared page header link a web app manifest (`manifest.json`), icons
  (`icon-192.png`, `icon-512.png`, `apple-touch-icon.png`) and the Apple
  web-app and theme-color meta tags. The service worker is not included, so
  nothing is cached offline.

## [2.0.0-rc.25] - unreleased

### Fixed

- `scripts/qemu-svc-test.sh` failed every protected web page on a freshly
  booted box, which was still in the first-login wizard. A new `setup` step,
  run first, turns the wizard off, creates the Users and Public folders on the
  second emulated disk and the test user, and saves the settings to flash.
  It replaces the folders made by hand under `/mnt/md1`. It is test tooling
  only and is not part of the firmware image.
- `scripts/qemu-boot-test.sh` and `scripts/qemu-svc-test.sh` are executable,
  as their usage lines expect.

## [2.0.0-rc.24] - unreleased

### Added

- `scripts/qemu-prepare.sh`: builds the QEMU test kernel (the firmware's
  6.12.120 kernel, patches and config plus the `versatilepb` drivers) and
  takes the base and extra images out of a firmware `.bin`, such as the CI
  artifact, so `qemu-boot-test.sh` can run without a local firmware build.
  It is test tooling only and is not part of the firmware image.

## [2.0.0-rc.23] - unreleased

### Fixed

- Web pages opened outside the frameset (e.g. a bookmarked page) now go to
  the login page when the session expired, instead of a script error
  (issue #24).
- backup: the oldest backups beyond the configured number are removed again
  (the cleanup read an unset folder name), and the log says whether a backup
  completed or finished with errors; a failed backup exits with an error
  (issue #33).
- Folders page: renaming a folder whose parent path has spaces returns to the
  right folder (issue #39).
- DHCP server page: the error messages for the start and end IPs were
  swapped; the range must now be in the box's network, for any netmask, and
  the start IP must not be greater than the end IP (issue #54).
- ipkg: saving the feeds on the Packages page no longer leaves the old feed
  lines in `/etc/ipkg.conf` and a stray `/etc/ipkg.confr` file.
- ipkg: installing ipkg found no version in the feed's Packages file (a sed
  syntax error), and an `ipkg.conf` inherited from an older installation
  without a working feed falls back to the firmware's default feeds, kept in
  `/etc/ipkg.conf.default` (issue #78).
- `ipkg -repair` wrote the repaired status to a misspelled, empty file name.
- sysctrl (DNS-323 A1/B1): within the fan-off temperature hysteresis a
  running fan follows the temperature instead of keeping its speed (issue
  #89).

## [2.0.0-rc.22] - unreleased

### Fixed

- `restart()` in `init.d/common` no longer waits forever for a daemon that
  does not stop: like `stop()`, it sends SIGKILL after about 12 s and gives up
  after about 18 s more (issue #68).

### Removed

- The commented-out "Logging junk" entry of `/etc/inittab` (issue #80).

## [2.0.0-rc.21] - unreleased

### Added

- `scripts/test/filebrowser.sh`: tests of the Folders page (files, upload,
  trash, restore, retention and search) on a PC, without a NAS. Run it as root
  on Linux or WSL.

## [2.0.0-rc.20] - unreleased

### Added

- Folders page (browse_dir.cgi): the files of each folder are listed under its
  folders, with their size. Files can be uploaded (up to 100 MB; existing files
  are not overwritten) and deleted.
- Deleted folders and files move to a `.altf-trash` folder on the same disk
  instead of being removed at once. The Trash and settings link lists them,
  restores them, empties the trash, and sets the retention period (1, 7, 30,
  90, 365 days, or never; the default is 30 days). A daily cron job removes the
  items older than the retention period.

## [2.0.0-rc.19] - unreleased

### Fixed

- QEMU service test: creates the test user's home folder and the `/home` link
  before the tests, as the Users setup step does on a box. Without them the
  FTP login over TLS failed after PASS.

## [2.0.0-rc.18] - unreleased

### Fixed

- Disk wizard, RAID: a new array no longer takes a minor number that another
  array already uses. Arrays written as `/dev/mdN` were ignored, so `md0` could
  be picked twice, and `1` matched `10`. Running arrays and arrays found on the
  disks are both checked.

## [2.0.0-rc.17] - unreleased

### Fixed

- RAID, Add: when mdadm refuses to add a partition (for example a component
  that was failed and needs `--re-add`), the refusal is shown on the page as an
  error. It was lost when mdadm exited with success.

## [2.0.0-rc.16] - unreleased

### Fixed

- Status page, Filesystem Maintenance: the RAID sync progress no longer fails
  with an awk division by zero when the kernel reports no total or no speed
  yet. The expected time shows `unknown` until the speed is known.

## [2.0.0-rc.15] - unreleased

### Security

- The fallback inetd configuration no longer enables telnet, which sends the
  administrator password in clear text. Telnet stays available by uncommenting
  its line in `/etc/inetd.conf`.

## [2.0.0-rc.14] - unreleased

### Fixed

- Status page, Disks: a disk whose SMART health check passes but whose
  SMART command fails (as USB bridges often do) is no longer shown in red.
- Status page, Disks: when the disk does not report its power mode, the
  Power Status column shows `unknown` instead of `--`.

## [2.0.0-rc.13] - unreleased

### Fixed

- The build reads the package and target makefiles in the same order on
  every machine; before, packages that rely on one another without saying so
  broke on some machines only. `bin`, `lib`, `usr/bin` and `usr/lib` are in
  the target skeleton.
- `wget` no longer depends on PCRE2's install step, which it doesn't use.
- `ntfs-3g` is downloaded from the buildroot mirror; tuxera.com refused
  GitHub's build machines.

## [2.0.0-rc.12] - unreleased

### Fixed

- Status page, Remotely Mounted Filesystems: a host given as a MAC address
  is shown by its hostname (from the DHCP leases, or resolved from the ARP
  table), and the MAC address is shown only when neither matches.
- `status.cgi`: the NFS list restored the field separator from an unset
  variable; it now restores the saved value.

## [2.0.0-rc.11] - unreleased

### Changed

- `README.md`: the tested-boxes paragraph says Alt-F 2.0RC6 was reported to
  work on the maintainer's local box (GitHub issue #21). The report does not
  name the box model.

## [2.0.0-rc.10] - unreleased

### Changed

- `CHANGES`, the 2009 Buildroot changelog, is merged into this file (at the
  end, as "Buildroot changelog (2009)") and removed.
- `INSTALL.md`, `USE.md` and `BUILD.md` are merged into `README.md`, with a
  contents menu and a heading for each section. The three files are removed.
- The copyright notices in `LICENSE` (and the copy on the box) name Ward
  Pauwels and the GitHub repository, `github.com/wardpauwels/alt-f`.
- The About page links to the GitHub repository and says Alt-F 2.0 is
  maintained by Ward Pauwels there.
- The `TODO` file is removed. Its open items are GitHub issues #21 to #91,
  one per item.

## [2.0.0-rc.9] - unreleased

### Changed

- README.INSTALL: a "Supported boxes" section at the top lists the boxes
  Alt-F 2.0 supports, and the DNS-321, DNS-323 and DNS-327L as not supported
  (use Alt-F 1.0 on them), and asks for an issue on the GitHub repository if
  you would like support for one of them. The install steps are unchanged;
  the file uses Markdown headings.
- The install, build and use notes are now Markdown files: `INSTALL.md`,
  `BUILD.md` and `USE.md` (were `README.INSTALL`, `README.BUILD` and
  `README.USE`), and `docs/BUILDROOT.md` (was `docs/README`). They use Markdown
  headings and code blocks instead of underlined headings, with some wording
  fixes in USE.md. The references to them are updated.

## [2.0.0-rc.8] - unreleased

### Fixed

- `scripts/ci/release-notes.sh` printed nothing: it compared the heading
  without its brackets. It now prints the section of the version.

## [2.0.0-rc.7] - unreleased

### Changed

- The PR check accepts a `changelog-only` label for corrections to the
  changelog that keep the version.

## [2.0.0-rc.6] - unreleased

### Removed

- Removed deprecated, insecure or unmaintained services: pptpd (PPTP is
  broken; use OpenVPN), polipo, CouchPotato (both instances), uShare,
  fuppes, mt-daapd (use forked-daapd), shellinabox (use SSH) and netatalk
  (Apple is removing AFP). Their settings pages are gone. Saved settings
  that enable them have no effect after the upgrade.

## [2.0.0-rc.5] - unreleased

### Changed

- `busybox` is downloaded from the buildroot mirror; busybox.net timed out
  from GitHub's build machines.
- GitHub Actions: the build container uses the runner's certificate list, so
  downloads from sites with newer authorities work.

### Fixed

- `/etc/network/interfaces` was rewritten at every boot, so it was always
  listed as changed since the last settings save.
- The Firmware page could fail with "mounting aufs on / failed: Device or
  resource busy" even with all services stopped. The extra image was kept
  busy by the CA certificate update (an aufs pseudo-link), by mounted NTFS
  disks, and by FTP sessions, which inetd kept restarting. The page now
  releases these; NTFS disks stay unmounted until the reboot. Upgrading
  from an earlier 2.0 release still needs this done by hand.

## [2.0.0-rc.4] - unreleased

### Added

- `recovery/nand-ecc-2.0RC1/flash-kernel-initrd.sh` flashes only the
  kernel and base image over SSH, each read back and compared, on a box
  that runs 2.0RC2 or later.

### Changed

- GitHub Actions: quick checks on every push; a full firmware build by
  hand or on a `v*` tag, which creates a draft release (`scripts/ci`).
- A clean tree builds bison before configuring the kernel.
- Packages under `build/` no longer see the git repository of the tree, so
  local changes can't break the build of the host autoconf.
- A clean tree builds Samba: the build PC's bison gets its own data files.
- The target skeleton has `/sbin`, so packages installing there no longer
  depend on another one creating it first.
- GitHub Actions: the downloaded sources are cached again.

### Fixed

- **Nearly every service started at boot.** When the executable bits lost
  with the source were restored, all init scripts got one, also those
  that Alt-F ships switched off (dnsmasq, a DNS and DHCP server, among
  them). The original defaults are back. The standalone dropbear service
  is off by default again; SSH is still served through inetd. If your
  saved settings don't have ssh enabled in inetd, enable dropbear (or
  inetd's ssh) in Services->Network and save before upgrading.
- **Settings saved by Alt-F 1.0** list the enabled services in an older
  format, which was ignored; they are enabled again when it is loaded.
  Settings saved by 2.0 keep the on/off state they were saved with.

- **Firmware page: "Some processes are still running, stop them first."**
  Before flashing, the page stops all services and takes the extra image
  out of use. dbus never stopped: stopping it checks that no service that
  needs it (avahi) is still running, and that check inherited dbus's own
  `RC_PIDFILE`, so a stopped avahi looked running. dbus-daemon, a program
  from the extra image, kept it busy and the page gave up. The dependency
  checks in `/etc/init.d/common` now run without the caller's `RC_*`
  settings.
- **Services can be stopped without the Alt-F folder.** Services that need
  the Alt-F packages folder refused status and stop as well as start when
  the folder was missing; only start needs it.
- **Firmware page:** when it gives up, it starts the services it stopped
  again (SSH and Samba stayed off), and its error names the programs that
  still use the extra image.

- **DDNS setup page:** a missing `fi` made `ddns_proc.cgi` fail.
- **Extra image package lists** kept the `.lst` name when the build host
  had no `rename` command.

## [2.0.0-rc.3] - 2026-12-03

### Fixed

- **RAID arrays with 0.90 metadata were started but not mounted.** Since
  2.0 the md driver is a module, so the arrays are only assembled by
  `mdadm --incremental` in `hot.sh`. `hot.sh` took the array name of a 0.90
  member (it has no `MD_NAME`) from the partition's holder *before* adding
  it, when there is none yet, so it never mounted the array: no shares,
  no users folder (`/home`), no swap on md, NFS exports failing. The name
  is now read after `mdadm --incremental`. Arrays with 1.x metadata were
  not affected.

## [2.0.0-rc.2] - 2026-12-03

### Changed

- `mkfw.sh` checks the kernel config first (`scripts/check-kernel-config.sh`)
  and stops when an option the boxes need is missing: flash (NAND, ECC,
  UBI, jffs2), network, SATA, boot (appended device tree, initramfs,
  squashfs, aufs), swap, and a restart after a panic. QEMU can't emulate
  this hardware, so such a gap would otherwise only show on a real box.

### Fixed

- **No flash on Kirkwood boxes (2.0RC1).** The kernel was built without
  `CONFIG_MTD_NAND_ECC_SW_HAMMING`, which the Kirkwood NAND driver
  (`orion_nand`) needs for its software ECC: the driver failed with -524,
  so a flashed 2.0RC1 box had no flash partitions. It started from its base
  image only ("UBI attach failed, minimum system loaded"), without its saved
  settings (it took an address by DHCP), with the Marvell placeholder MAC
  address instead of its own, and the Firmware page could not flash.
  The option is on now.
- **Recovery for a box running 2.0RC1:** `recovery/nand-ecc-2.0RC1` is a
  kernel module for the 2.0RC1 kernel with the missing ECC code built in.
  Loading it brings the flash back, so 2.0RC2 can be flashed from the
  Firmware page without a serial console (see its README).

## [2.0.0-rc.1] - 2026-12-02

A new major version: Linux 6.12 LTS instead of 4.14, current versions of
the security relevant packages, a new web interface, and only the Kirkwood
boxes (DNS-320, DNS-320L, DNS-325, DNR-322L) are supported.

### Changed

DNS-320 rev A and B, DNS-320L, DNS-325 and DNR-322L. Support for the
DNS-321, DNS-323 and DNS-327L has been dropped, as have the duplicate
Samba 3 packages.

- Linux 6.12.120 LTS (was 4.14.268), with the kernel patches carried over.
- Toolchain gcc 7.4 with uClibc-ng 1.0.44, built by `mktc.sh`.
- Kernel config: both members of the optimization choice set and
  `olddefconfig` used, so a build never stops for questions; gcc plugins
  off (gcc 7.4 crashes on 6.12 with structleak).
- Kernel modules list updated for 6.12.120.

- New "modern" theme, now the default: side menu with collapsible groups
  that can be folded to an icon strip, light, dark or automatic colours
  (following the computer's setting), and a layout that works on phones.
  The old "dull" theme is still available (System → Utilities, Theme).
- The theme choice is kept in `misc.conf`, so it is saved with the settings.
- Login fixes: no login loop when the browser sends cookies of other
  services; a wrong cookie no longer logs out the administrator.
- The status page stays public, as in earlier releases.
- Fixes from testing every page with busybox 1.38 (awk, glob, httpd).
- System → Utilities, Theme: the menu checkboxes are on their own lines.
- About page: current boxes, versions of the main components, working
  links; it now needs a login.

Measured in QEMU on all 68 read-only web pages: 56% fewer processes
started per page (6052 → 2641) and 41% less time (51.6 → 30.5 s).

- The code every page runs (login check, theme, menu, page header, the
  "save settings" warning) uses shell builtins instead of a chain of
  programs, and no longer starts a second shell for the settings check.
- Status page: CPU use read from `/proc/stat` instead of `top`, which
  scanned every process twice and paused 0.1 s; System and Network
  sections read `/proc` and `/sys` directly; `smbstatus` and `showmount`
  only run when Samba or NFS do; autorefresh returns just the section.
- Services pages: 107 → 14 processes.
- Browsers keep the theme files and images: the web server sends ETag,
  Last-Modified and Date, and the theme links carry a tag that changes on
  every boot, so a firmware update still loads the new files.
- Kernel: mq-deadline I/O scheduler for the disks (was none), so large
  writes don't hold up reads.

- `scripts/qemu-boot-test.sh` boots the real firmware images in QEMU
  (ARM versatilepb board, with emulated settings flash).
- `scripts/qemu-svc-test.sh` tests the web interface (every page),
  ssh/sftp, Samba, ftp over TLS and rsync on the running emulator.
- `scripts/webtest-wsl.sh` runs the web interface on a PC under qemu-user.
- Results: [docs/TEST-REPORT.md](docs/TEST-REPORT.md).

- CHANGELOG.md (was NEWS) with all release notes; README.BUILD, README.INSTALL
  and README.USE brought up to date; the two TODO files merged into TODO.

### Fixed

- Boot: after a kernel panic the box restarts after 10 seconds instead of
  stopping (`CONFIG_PANIC_TIMEOUT=10`, as ShareOS does).
- Boot: the base image (initramfs) is now loaded at 0x1200000 instead of
  0x800000. The stock U-Boot copies it to that address, which lies inside the
  memory the 6.12 kernel uses; the kernel would drop it and the box restart
  in a loop (ShareOS saw this on a DNS-320 rev A).
- Folder permissions page (`perms.cgi`) opened without a folder, or with a
  relative one, never finished and kept using CPU until a reboot.

- Boot: DHCP lease renewal, TLS certificate creation, cron and atd.
- Stopping NFS no longer hangs (disk wizard, eject, StopAll).
- RAID: chunk size only for raid0/raid5 (mdadm refuses it for linear and raid1).
- `hot.sh` handles busybox 1.38 coldplug events.
- Samba keeps its state, private, lock and cache folders whether or not
  the Alt-F folder is in use.
- 69 symlinks that had been flattened into text files restored, and the
  executable bit on scripts.

### Security

busybox 1.20.2 → 1.38.0, openssl 1.1.1w → 3.5.10 LTS, dropbear 2026.94,
openssh 10.6p2, stunnel 5.82, curl 8.23.0, dnsmasq 2.93, rsync 3.5.2,
minidlna 1.3.3, expat 2.11.0, libexif 0.6.26, sqlite 3.48.0,
libevent 2.1.13, ntfs-3g 2026.7.7, cifs-utils 6.15, cryptodev 1.14,
libogg 1.3.6, libvorbis 1.3.7; wsdd2 from the OpenWrt mirror (its
upstream is gone).

- telnet is disabled by default (ssh is on).
- Samba requires SMB2 or newer (SMB1 is refused).

## Changes after 1.0, by the original author (not released)

```text
all boxes: rootfs runs from flash, slower but saving 23MB of memory (already done in 323/321)

dns-320l/327L auto-powerup, etc in System->Utilities

simple mysql-server webpage

Setup Certs, fake rootCA and Lets's Encrypt certificates,etc

Lighttpd with upnp port forwarding to serve a registed domain


DNR-322L-rev-A now supported as its main board is identical to the DNS-320-rev-A, thanks to modellbauer for testing it.

marvell-cesa working on 323/321

kernel 4.14.87, ntfs and fuse removed from base firmware on dns-321/323. need to install ntfs-3g-ntfsprogs/ntfs-3g/kernel-modules-armv5

USB UAS module re-added as a kernel module, see hot.sh for comments on how to disable if it troubles

Allow more users in group, UCLIBC_*_BUFFER_SIZE 256 -> 1024

TODO: use a stronger/longer password encryption method. Currently passwords are limited to 8 chars! thanks to Bill Rosenberg for uncovering it.
 users will probably have to have to re-create their passwords.

```

## [1.0.0] - 2017-10-13

```text

Hi,

I'm pleased to announce Alt-F-1.0.

Alt-F has now more than seven years old, is stable since several releases ago,
and is even showing some grey hairs, so it would be unfair to not make a 1.0 release.
Here it is!

In this release most, if not all, issues reported by users that tested the RC6 and 1.0
Snapshots are fixed, and most pre-installed packages have been updated to their last released version.

It was thoroughly tested on a DNS-323 rev-A1/B1, a DNS-325 rev-A1, a DNS-320L rev-A1
 and a DNS-327L rev-A1 boxes.

Please read until the end, particularly the Firmware upgrading instructions,
enjoy and report any issue,
João

News:
===

-updated to linux kernel 4.4.86
 -Hardware accelerated crypto device: mv-cesa driver replaced by newer marvell-cesa.
  Not working on the DNS-321/323.
 -iscsitarget not supported for new kernel.
 -The USB UAS support has been removed from the kernel, as it causes issues with certain
  (mostly Seagate) USB disk enclosures.
 -wireless USB network drivers are available in the kernel-modules-armvx package.

-update to samba-3.6.25, which supports SMB2
 The "Samba Setup" webUI now allows enabling or disabling SMB1 and/or SMB2.
 After changing it in the webUI, if needed, the client user might have to logout or reboot the PC.
 Most SMB2 enabled clients will use SMB2 if available, and might have lower thougput than SMB1.
 Notice that most embeded devices and linux clients need SMB1.

-A new service and webUI, 'rmount' (Remote Mount), is now available.
 It is intended to mount remote NFS and CIFS filesystems at start.
 It basicaly consists of the "Import Remote Filesystem" in the NFS and SMB webUIs.

-A new service, 'nsm' (Network Status Monitor) is available.
 It is automaticaly used by the nfs and rmount services.

-The "Setup Host" webUI handle host name and IP changes more friendly.
 There are still issues when using https, as for security the browser refuses to accept
 the new name or IP.
 User supplied name servers are now honored.

-The SSL self-signed certificates for https usage now uses subjectAltName in addition to CN.

-dnsmasq removed from the base firmware on the DNS-321/323

-Entware-ng install, package management and services start and stop webUIs

-The fan speed can use disk temperatures into account if the hddtemp service is running.
 catch: Disks will not spin down because the drive is constantly being pooled for its temperature.

-DNS-320/321/323/325: the power button now powers off the box if released during the first
 3 seconds and reboots the box if released during the next 3 seconds.

Know issues:
=======

-DNS-323/321: You have to flash 1.0 if still in RC4.1 or previous, TryIt mode does not works.
 If however you want to Tryit first, you have to use the following command to try 1.0 before
 hitting the TryIt button:
 echo "console=ttyS0,115200 root=/dev/ram0 init=/init earlyprintk kexecmode" > /boot/cmdline

- when partitioning new disks with GPT using the web interface, only the first position in the partitions
 table is editable (no problem when disk is set to MBR).
 Actually, the cursor is not shown but if number are typed they will appear.

-The webUI red warning "When done you must save settings" is diaplayed warning for a changed
 /etc/samba/smbpasswd, even if it is not changed.

-if using DDNS  under Services->Network->ddns, re-configure because of configuration changes

-The Alt-F Package Manager might display erroneous information, as the fw contains packages
 that have not yet been released.

-Packages that was preinstalled on previous releases and that now are not preinstalled,
 will appear as installed under the Package Manager webUI; they can be safely removed.

Firmware upgrading instructions:
==================

-Reboot the box before performing any upgrade.

-Look at the box bottom attached label to see its hardware revision
 level, then select the appropriate Alt-F-1.0 bin file and
 use the normal firmware upgrade method to flash it.
 For example, the Alt-F-1.0-DNS-320-rev-Ax.bin file is to be used
 on the DNS-320 on any rev-A1, A2 or A3 box.
 Don't try to flash firmware if your box is not supported.

-When alternating between D-Link and Alt-F firmware clear the browser cache.
 The box name and IP might also change, consult your router DHCP client/lease page,
 or a network scanner program (Fing on Android, e.g.) to determine the new box IP.

-If you are already using Alt-F:
 -make sure that both the HTTP and HTTPS admnistrative servers
  are in "inetd mode", not in "server mode". Use Services->Network, http, Configure.
 -Use http to access the box webUI for the upgrade.
 -Save current settings to a desktop computer (System->Settings, in the
   "Computer Disk" section, "Save current settings to file" hit the Download button)
 -if using Alt-F-0.1RC5 or latter
  -download also the firmware associated sha1 file and in the
   Firmware Upgrader webUI supply it along with the firmware bin file in order to
   verify the firmware download integrity.
  -Unapply the "network corruption fix" after flashing 1.0 using
   Services->User, user, Configure, clear the "Script to execute on powerup" entry and Submit.
 -If running the 1.0 Snapshot, execute the following commands after flashing the 1.0 Release,
  in order to update the pre-installed packages list:
  rm /usr/lib/ipkg/.fixed
  ipkg -update
 
```

## [0.1.0-rc.5] - 2016-06-25

```text

Some user relevant news and fixes:
-DNS-327L-rev-Ax support. Some CPU capabilities are not yet used.
 Thanks to Fernando Gomes for donating it.
-Linux upgraded to 3.18.28
-Basic support to btrfs
-Firmware Upgrader now optionally checks firmware file integrity using SHA1
-Most packages in the base firmware have been updated to their latest version,
 disk installable packages will follow, make your request.
-The ntp package was removed from firmware, due to lack of flash memory space,
 and is replaced by busybox ntpd.
-The All-F folder for disk-installable packages can now be de-activated or moved to another filesystem
-Most servers which were under inetd control can now be run standalone
 There are some pending issues when making the transition from inetd to server mode and vice-versa.
-minidlna removed from the DNS-321 base firmware due to lack of flash memory space
-Some webUI security vulnerabilities fixed, thanks to Ondřej Surý for reporting.
-Fixes for 8TB disks on the Disk Partitioner and Disk Wizard
-The Disk Partitioner can now handle out-of order (D-Link inherited) partitions
-Filesystems can now be forced to be checked on the next boot
-Allow to recreate swap and specify partition-based swap priorities and swap aggressiveness
-Support users cron jobs; if saved as ~/crontab.lst, they will automatically be started
-The user script to execute at powerup can be edited using the webUI
-The box-model-MAC-address is used as the default hostname on the first boot
-The orange disk leds will be turned on when (some) detected system errors are detected.
-Fix installed/pre-installed packages version conflict when firmware upgrade is detected

Known issues:
-On the Firmware Upgrade webUI of previous releases the TryIt button will not be able to try
 this release, you have to flash it.
-https, provided through stunnel, can fail the first time when in server mode; 
 stopping and restaring the stunnel service is usually enough to recover.
-The webUI does not supports disks reporting 4KB logical sector size;
 disks with 4KB physical sector size and reporting 512 bytes logical sizes, the majority, works fine.
-when upgrading some packages (rsync) its configuration files might be overwritten
-When using https the webUI can't embed some external or running services http web pages
 (and most https servers disable embedding for security reasons)
-smartd now displays errors on the Status page, but migh fail on its first start,
 use Submit in Services->System->smart->Configure to fix.
-kexec is not working on the 320/320L/325 (it fails even on linux-4.3.0)
-Debian in kexec mode only works on the DNS-321/323
-the iscsitarget package is not working on the DNS-327 and generates BUG kernel errors on other boxes.
-the cryptodev package is not working on the DNS-327
-to upgrade the kernel-modules package, the kernel-modules-armv5 package must be installed first
-the kernel-modules package don't automatically install/un-install the appropriate
 kernel-modules-armv5 or kernel-modules-armv7 package, you have to install/un-install them.
-If upgrading from previous releases, the ntp package will appear as installed, it can safely be removed.

```

## [0.1.0-rc.4.1] - 2015-02-03

```text

This is mainly a maintenance release, with all fixes for the RC4 applied
and with some other minor fixes and improvements.
All users are encouraged to upgrade.

The DNS-320L/LW-rev-Ax and the DNS-320-rev-Bx support is now complete.
The circuit boards for the DNS-320L-rev-Ax and DNS-320-rev-Bx are
identical apart from a smaller amount of memory in the DNS-320-rev-Bx,
so any of them can use the other firmware.

If you are running the vendor's firmware you don't have to follow the
bellow described procedure.

If however you have flashed 0.1RC4 or the experimental releases and
applied any fix or patch, you have to manually removed them before upgrading.
In the future this will happens automatically when upgrading, but for now
you have to save and execute a file in the box. Rolling fixes back might
not work as expected.
You also have to disable the "boot user script" if you are using it to apply
any fix or patch to the DNS-320-rev-Bx or to the 320L/LW-rev-Ax boxes.

Create a file with the text between the two '-----------' lines below,
being sure that #!/bin/sh is at the file first line and column. Then
telnet or ssh the box and login as the 'root' user using the same
password as in the webUI and execute it by typing in the command line:

dos2unix /path/to/saved/file
sh /path/to/saved/file

e.g. if you named the file 'fix' and saved it in '/mnt/sda2':

dos2unix /mnt/sda2/fix
sh /mnt/sda2/fix


-----------8<---------
#!/bin/sh
if aufs.sh -s; then
 aufs.sh -n
 for i in $(find /rootmnt/ro /rootmnt/sqimage -type f 2> /dev/null | sed "s|^/rootmnt/[^/]*/||"); do
  if test -f /Alt-F/$i && ! grep -q $i /etc/settings /usr/lib/ipkg/info/*.list; then
   rm -f /Alt-F/$i
  fi
 done
 aufs.sh -r
fi
---------->8---------

Some relevant user-related changes since RC4:

-add temperature hysteresis parameter
-make fanctl() implement several fan control modes (Auto/always off/always slow/always fast)
-exchange left/right bay for DNS320L
-parse drive family/model name with embeded quotes
-turn the blue USB led off only when there are no USB attached devices
-don't turn on usb led by default
-handle xz compressed debian packages
-activate disk leds on disk access;
-support ppp and usb attached device names
-support swap over RAID
-create directories for fixe affected files so fixes will they survive a reboot/poweroff
-download only new fixes
-rollback fixes if they were removed from the repository
-don't allow rollbacking a fix if it is required by an applied fix
-add fixes RemoveAll button
-sys utils: don't fail if the System Configuration log is not found
-Mail webUI: sanitize "from/to" entries
-inetd webUI: fix ticket 328: Inetd "Boot Enabled" disables itself.
-Disk Wizard: fix ticket 358: Disk Wizard fails creating RAID with 6TB disks
-Filesystem Maintenance: fix display of unmounted devices
-backup: allow excluding files/directories by using .rsync-filter files, using '-F --delete-excluded' rsync options

```

## [0.1.0-rc.4] - 2014-06-24

```text

-The DNS-320/325 is now supported. Supported devices are the DNS-320-rev-A1/A2, DNS-321-rev-A1/A2,
 DNS-323-rev-A1/B1/C1, DNS-325-rev-A1/A2, Conceptronic CH3SNAS, and Fujitsu-Siemens DUO 35-LR

-Preliminary support for the DNS-320L/LW-A1, thanks to Steven Samson collaboration and
 Andreas Böhler work (http://www.aboehler.at/cms/projects-a-hacks/50-dns320l).
 More work is needed, please report any issue.

-All packages in the base firmware updated, most require RC4, upgrade to RC4 to use them.
 As such, all Disk-installable packages must be updated (Packages->Alt-F, UpdatePackagList, then UpdateAll)
 As there are almost 200 packages available, only the most used ones have been tested.
 Please use https://sourceforge.net/p/alt-f/_list/tickets for bug reports or requests.

-Most packages in the base firmware are now individually upgradable on disk, avoiding the need
 for a new Alt-F release whenever any of those packages has a new release.

-For the DNS-320/321/325 some packages are pre-installed in the firmware.
 You still HAVE TO CREATE A USER (Setup->Users) and SETUP ALT-F PACKAGES (Packages->Alt-F) on disk.

-The build system has been extensively reviewed and tested on openSUSE-12.1/13.1 and on Debian 7.0.

-Package updates, fixes, releases, as well as Announcements, are checked twice a week and shown
 in the Status page through the News service (Services->System). It has nothing to do with USENET News.

-There is the possibility of applying simple fixes using the webUI, avoiding the need
 for a new Alt-F release (System->Utilities->Fixes).
 If the "News" service is running you will be warned of the fixes existence in the Status page.

-The linux kernel 3.10.32 is now used.

-The reloaded/run-on-top mode has been discontinued

-The inady DDNS client has been replaced by inadyn-mt, which supports 14 DDNS providers

-Added Disk and Users Quotas webUI

-The Status pages now has a Errors/Warning section

-The ftp server can be launched standalone (not under inetd control).

-Themable webUI

-Simple ffp services start/stop control

-Setup->Host Samba related items moved to Samba Setup

-Added Samba online help.

-Most known bugs are fixed.

-Setup->Debian now installs "wheezy"

known issues:

-kexec is not working on the DNS-320/325, no TryIt in Firmware Update nor Debian kexec (only chroot)
-starting Transmission deploy a "save settings" warning on the DNS-320/325
-leds might work differently than described on different hardware revision boards
-the transmitted/received bytes on the Status page wraps to zero at 4GB

```

## [0.1.0-rc.3] - 2013-03-23

```text

One year after 0.1RC2 and three years after 0.1B1, I'm pleased to announce 0.1RC3.
This will be the last release before the final 1.0.

This release has many bug fixes, some improvements and a few new things

Use https://sourceforge.net/projects/alt-f to download it

-Before upgrading to RC3, remove the stunnel package, now part of the
 base firmware, as well as all packages that overrides the base firmware
 in RC2, such as samba, samba-extra, vsftp, gptfdisk...

-After upgrading to RC3, and if you are using DHCP, then use Setup->Host
 to update the configuration for new DHCP features (always request the
 same IP and supply the current host name to the DHCP server)   

After one year I just don't remember all made changes. The most recent and noteworth:

-The DNS-321 is now supported, thanks to Matt Hayden.
 Instead of flashing Alt-F, you can try first to use the "reloaded" method (untested).

-There is firmware available for the Conceptronics-CH3SNAS and the
 Fujitsu-Siemens DUO35LR, ready to be flashed using the boxes Firmware
 Upgrade pages. 

-The linux kernel is now compiled for execution speed instead of space saving.

-When Alt-F is flashed, the root filesystem runs directly from flash
 memory, saving 6.5MB of memory (a 10% saving!)

-Ethtool has been removed from the base firmware and is now an independent package.

-The Folder Browser now can rename folders, has a faster Flat View mode,
 supports non western languages, and has a progress meter for the copy
 and move operations.

-The Status page shows the box hardware Backup and fsck errors, and the box  

-A few Backups fixes, creating log files that shows on the Status Page on error

-SWAT is not embedded in frames anymore (security http://www.samba.org/samba/security/CVE-2013-0213)

-Some fixes to the Alt-F and ffp Package Manager pages

-The ffp Package Manager now supports installing both ffp-0.5 and ffp-0.7

-Bookmarking now works for embedded pages

-stunnel is now part of the base firmware, meaning that secure http is
 now available of the shelf for the administrative web pages (including SWAT)

-The httpd configuration web page now allows selecting between port 80 or 8080 for the
 administrative web server for http, or between ports 443 or 8443 for https, so the default
 80 and 443 port will be keep free for usage with the lighttpd server.

```

## [0.1.0-rc.2] - 2012-02-21

```text

-All packages in the base firmware updated to the last version (but e2fsprogs and samba,
which is now at version 3.5.12; samba-3.6.3 and e2fsprogs-1.42 just don't fit
the available flash space)

This package update has subverted the Release Candidate (RC) concept,
and although care has been taken, there might exists incompatibility
with some RC1 configuration files. New users should have no problems.
No update fix script will be made available.

-Most bugs and feature requests fixed
-Most web pages are now W3c Validator compliant
-Ability to bookmark frequently accessed web pages
-New rsyncd setup web page
-New crontab setup web page
-Preliminary LVM setup web page (don't use in production!)
-Improved cryptsetup web page
-Improved mail setup web page
-Improved samba setup web page
-Restore RAID behaviour of 0.1B7
-IPv6 moved to the kernel-modules packages
-Obsolete/Updated/new disk-instalable packages (more to follow after this release):

	netatalk-2.1.6 is not supported anymore, upgrade to netatalk2.
	netatalk-2.2.2
	transmission-2.42
	fuppes-660 is back
	minidlna-1.024	
	automatic-0.7.2
	cryptsetup-1.4.1
	bridge-1.5
	pcre-8.20
	cryptodev-linux-1.0 (for hardware accelerated crypto engine)
	kernel-modules has now more drivers available

User who have an already Alt-F flashed box should use the TryIt button 
in the Firmware Upgrader web page before flashing this new version. 
Users that are using a reloaded Alt-F can proceed as above first, in order 
to try the new version without messing up with the fun_plug installation. 

```

## [0.1.0-rc.1] - 2011-10-13

```text

-Alt-F can now be directly flashed using the vendor's firmware, no need for fun_plug
 (tested with D-Link firmware 1.09 on a rev-B1 hardware box)

-Support for greater then 2.2TB disks (with UEFI GPT partitioning)
 Disk Partitioner and Disk Wizard support
 Conversion from MBR to GPT and vice-versa

-Secure (https) web pages through the optional package 'stunnel'
 Both http and https are active (swat uses port 902 for https) 

-The Backup Service can now backup remote hosts using ftp/http/smb/nfs/rsync/rsyncd.
 It can even wakeup the remote host at backup time if the remote host is configured
 to be awaked-up by a network magic packet, WOL.
 Files greater than 4.2GB are not supported.

-Debian now installs into and runs from RAID

-More online-help pages

-uClibc changes for Optware compatibility. However, most Optware packages are still not usable.
 Due to the uClibc change, the recommended procedure is to update all packages 
 after upgrading to RC1 (the Alt-F_B7_to_RC1.fix script does this)

-updated packages: samba, netatalk, forked-daapd, transmission, avahi,
 cups, mdadm, rsync, smartmontools, wget, openssh, ffmpeg, hplip,
 libcurl, libpcap, libxml2, lzo, dnsmasq, dropbear, libiconv,
 msmtp, nfs-utils, ntp, netsnmp, libgcrypt,
 libgpg-error, libpcre, popt,

-samba-3.5.9 update asks for configuration file editing,
 adding "passdb backend = smbpasswd" to the Global section
 (the Alt-F_B7_to_RC1.fix script does this)
 
-Thanks to samba, now using 1/3 of flash space! the base firmware had to be compiled for
 flash memory space saving, not execution speed :-(
 -disk-installable packages are still compiled for execution speed

-new packages: gptfdisk, openvpn, cryptsetup, lvm2, iscsitarget, nut, parted,
 nmap, sysstat, bonnie++, ntfs-3g_ntfsprogs, stunnel, 

-cryptsetup initial support adds capability to LUKS format a physical partition.
 -No checks are done to see if the partition is currently in use
 -remember dm-crypt/LUKS is 3 to 4 times slower than a non encrypted partition!
 -there are some problems identifying and handling devices, cryptsetup fault,
  as it generates lots of (unnecessary?) device add/remove kernel events.

-LVM initial support, scan volume groups and and mounts physical volumes
 no web interface to create and manage them.

-LVM and cryptsetup might interfere Disk Partitioner.
 You might have to stop them manually if problems arise. 

```

## [0.1.0-b.7] - 2011-03-26 (Alt-F first anniversary)

```text

	In the previous 12 months Alt-F has seen 6 releases, which gives an average of
	a new release every 2 months.

	During the previous year, thanks to many user reports and suggestions,
	and to many bug-fixes and improvements, Alt-F has evolved in a way that
	means that it is now mature and ready to leave the Beta status, what
	will hopefully happens in the next release.

	Online documentation, Wiki entries, packages updates and bug fixes will be the priority
	for the next release.

	Alt-F is intended to be a serious and sustainable alternative to the vendor's firmware,
	ready to be used by the average user through its administering web pages.

	Enjoy
	

-What's new:
	-kernel 2.6.35.11, as kernel 2.6.36.x had issues with A1 boards
	-IPv6 support in kernel and packages that support it
	-more robust reloading method, thanks to putterboy findings;
	 also, when reloading fails, the box will most often be rebooted instead of freezing.

	-filesystem check at boot now does not stops the boot process,
	 as fsck is parallelized/serialized and runs in the background
	-disk spindown now enforced be sysctrl
	-new cleanup service to clean (truncate) log files

	-Debian Installer page, to chroot or kexec Debian Squeeze
	-Save/Load setting to/from desktop computer
	-View/filter/download all existing log files
	-Pages that show temperatures show them in Celsius and Fahrenheit
	-Status page now uses bar graphs and an AJAX-like refresh mechanism,
	 based on original idea and code contributed by Dwight Hubbard
	-many improvements and bug fixes (about 280 changesets affecting 424 files since B6)

-New Alt-F packages:
	 automatic-0.6.4, forked-daapd-0.13, 
	 alsa-lib-1.0.18, dbus-1.2.26, libantlr-3.2, libavl-0.3.5, libconfuse-2.6, 
	 libevent-2.0.10, libgcrypt-1.2.4, libgpg-error-1.6, libunistring-0.9.3, mxml-2.6,
	 libcurl-7.19.6, ncurses-5.6, python-2.45, uemacs-4.0.15

-Updated Alt-F packages:
	 transmission-2.22, minidlna-1.0.19, mediatomb-0.12.1, ffmpeg-0.6.1,
	 avahi-0.6.28, netatalk-2.1.5, cups-1.4.6, hplip-3.11.1, 
	 openssh-0.9.8.r, vsftpd-2.3.4, rsync-3.0.7, wget-1.11.4, dropbear-0.53, dnsmasq-2.57, 
	 e2fsprogs-1.41.14, smartmontools-5.40, dosfstools-3.0.11, ntfs-3g-2010.10.2,
	 ethtool-2.6.36, Berkeley-db-4.8.30, libiconv-1.13.1, libfuse-2.8.5, libdaemon-0.14, 
	 tiff-3.9.4, jpeg-8c, taglib-1.6.3,  zlib-1.2.5

User who have an already Alt-F flashed box should use the TryIt button 
in the Firmware Upgrader web page before flashing this new version. 
Users that are using a reloaded Alt-F can proceed as above, in order 
to try the new version without messing up with the fun_plug 
installation. 
The unstable package feed was updated with new and recompiled 
packages. Most if not all new packages will only work on 0.1B7. 
The old feed is still available under the name unstable-old 
The experimental feed was deleted. 

```

## [0.1.0-b.6] - 2010-12-20

```text

What's new:
	-kernel 2.6.36.2, nfs-utils back to version 1.2.1
	-terse report from vaughnd12 confirms that rev-A1 boards are now working.
	 (tanks to Philster76 and KRH for initial testing)
	-partitioning and filesystem web pages spliced and RAID web page created
	-Filesystems, RAID, and Partitioner web pages are now simpler
	-Disk Partitioner and Wizard now unconditionally aligns partitions on 4K boundaries
	-Disk Partitioner now has an advanced mode
	-Directory Browser web page with enhanced (but slow) browsing and
	 with directory copy/cut/move/create/delete capabilities
	-Directory Ownership and Access Permissions web page
	-backup support and Backup Manager administering web pages (preliminary)
	 backups local directories and directories mounted by NFS/CIFS
	-Remote syslog support and administering web pages (contribution from Augusto Bott)
	-Firmware updater web page now enables recovering original vendor's settings from backup
	 (untested if effective, there are some differences between backup and original)
	-Status web page only shows what exists
	-Spaces allowed in paths in /etc/fstab and /etc/exports (use\040as\040space)
	 and processed by smb and nfs web pages. NFS complains but works.
	 mounts by filesystem labels still replace spaces with underscores.
	-Speed improvement in web pages that deals with disk
	-Countless improvements and bug fixes.

	-Users with an Alt-F flashed box should use the *TryIt* option in the Firmware
	 Updater web page before actually flashing it, as incompatibilities might happen.
	 Its Beta!

	-There are a few identified incompatibilities between B5 and B6. If you have only slightly
	changed settings, the recomended procedure is to clear settings before starting using.
	If you dont' want to clean settings, the file Alt-F_B5_to_B6.fix script tryies to fixes them.
	Before using or flashing Alt-F-01.B6, telnet/ssh the box, and execute the script.
	After doing it don't save settings until start using B6. Other incompatibilities might arise.

	I will now start updating disk-instalable packages and fix 0.1B6 reported bugs.
	No more features are expected in the base firmware, but (micro)emacs and ncurses
	will be removed and turned into packages.

	Hopefully the next release will be 0.1

```

## [0.1.0-b.5] - 2010-10-22

```text

What's new:

	-finally works with 100Mbps and 1Gbps switches or routers
	-support for rev-C1 boards through backported 2.6.36 patch
	-fan support for rev-C1 board, using a post by Benjamin Herrenschmidt
	 (Thanks to Alexey Boyko for collaboration with all rev-C1 testing)
	-squashfs-lzma is back, thanks to openwrt.org forward patch
	-kernel 2.6.35.7, nfs-utils 1.2.3, kexec to 2.0.2, 
	-No job is finished until the paperwork is done:
	 	-descriptive help support with some help pages already written
		-tooltip support with demos in some pages
	-disaster recovery:
		-no password asked when connecting through the serial port
		-back button opens telnet without password on port 26, or clears flash
	-DHCP/DNS web page spliced and Hosts page created
	-simplified samba configuration web page (swat is still there)
	-several improvements and bug fixes

```

## [0.1.0-b.4] - 2010-09-22

```text

What's new:

	-kernel 2.6.35.4
		-owners of A1 hardware boards should try this.
		-no lzma squashfs backported patch, as it turns the kernel
		unstable; as a result there are less 11MB of RAM available :-(
	-sftp and ftps support
	-ftp administering web page (AWP)
	-wget proxy AWP (untested)
	-disk wizard AWP
	-disk maintenance AWP redesigned, more disk/raid operations supported
	-disk partitioning AWP bugs fixed
	-remote web administration AWP (untested)
	-redesigned side menu and added drop-down menus on AWP
	-SMART AWP
	-Board revision level detection
	-several other fixes and improvements.

Known Issues:

	-Rev-A1 (try it an report) and rev-C1 hardware boards not yet supported

	-network link auto-negotiation doesn't work. As result Alt-F
	 only works when the box is connected to Gbit switches/routers
	 or network cards. 100/10Mbps switch or routers won't work.

	-ghostscrip/hplip can fail with an "Unable to get scanline 0/1" error,
	 and cups does not notices it, sending the print job to the printer,
	 which prints a black page, wasting all your cartridge ink.
	 After configure the printer in cups, DISCONNECT THE PRINTER and print
	 a test page. If in the State column of cups jobs web page, or using
	 "lpstat -p" you see a  "Unable to get scanline 0/1" message,
	 CANCEL THE PRINT JOB AND DON'T USE THAT PRINT CONFIGURATION.

```

## [0.1.0-b.3] - 2010-07-22

```text

-What's new:

	-Kernel, libraries and apps compiled for execution speed instead of
	space saving (as a result, and because of lack of flash memory space,
	uShare and Transmission are now packages)
	-kernel 2.6.33.6
	-Filesystem Maintenance web page
	-Disk Partition/RAID creation web page
	-improved DHCP support
	-improved fun_plug for ffp users
	-improved Alt-F packages installation and administration

-Available packages:
    -end-user packages with web administration page:
        -Transmission, Fuppes, MediaTomb, miniDLNA, uShare, Firefly,
	 cups, hplip, samba-doc, 
    -command-line tools:
        -dev-bundle, file, lsof, make, strace, nano, usbutils, unrar 
        -mplayer, lame, ffmpeg, sane
    -networking:
        -avahi, netatalk (both untested)
    -filesystems:
		-ntfsprogs
    -databases:
        -sqlite, bdb, gdbm, 
    -support libraries and tools:
	flac, expat, libdaemon, libdlna, libexif, libfuse, libid3tag, libmad,
	libogg, libpng, libtheora, libupnp, libusb, libvorbis, libxml2,
	readline, taglib, tiff, pcre

-Known Issues:
	-Rev-A1 and rev-C1 hardware boards not yet supported

	-network link auto-negotiation doesn't work. As result Alt-F
	 only works when the box is connected to Gbit switches/routers
	 or network cards. 100/10Mbps switch or routers won't work.

	-ghostscrip/hplip can fail with an "Unable to get scanline 0/1" error,
	 and cups does not notices it, sending the print job to the printer,
	 which prints a black page, wasting all your cartridge ink.
	 After configure the printer in cups, DISCONNECT THE PRINTER and print
	 a test page. If in the State column of cups jobs web page, or using
	 "lpstat -p" you see a  "Unable to get scanline 0/1" message,
	 CANCEL THE PRINT JOB AND DON'T USE THAT PRINT CONFIGURATION.

	-big MTU (~>3712 bytes) cause a lot of "page allocation failure" error,
	 which impairs network performance (NFS at least)

	-nfs generates a lot of "received packet spanning multiple descriptors"
	 errors when MTU is not the same on both hosts!

	-partition sizes are not uniformly reported. Sometimes are binary based,
	 others decimal based.

	-component RAID disks hotpluging/ejecting might not do the right thing,
	 specially for raid0, JBD.

	-some web pages go back in browser history when an error is detected,
	 instead of reloading the previous page. The user must refresh the page

	-The Disk Partitioning web page is not able to re-partition disks whose
	 partitions that are not in increasing partition-start order, as the 
	 vendor's partition table are when configured for "standard disks".
	 This only happens if the user whish to keep some partition in the
	 middle of the disk unaltered. The solution is to re-partition the whole
	 disk, loosing all it data.

```

## [0.1.0-b.2] - 2010-04-23

```text

What's new:

	-NFS setup web page done. 
	-Native package manager based on ipkg, and administering web page. 
	-Added a temporary and experimental package feed with some packages 
	 available (some of them were not even tested) 
	-Fixed fun_plug 

```

## [0.1.0-b.1] - 2010-03-26


## Buildroot changelog (2009)

The history below is from `CHANGES`, the changelog of Buildroot, which Alt-F
was based on. It is kept for reference and is not Alt-F's version history.

```text
Alt-F's own changelog is CHANGELOG.md.

This file is the changelog of Buildroot (2009), the build system Alt-F is
based on.

2009.08, Released August 31th, 2009:

	Additional fixes and cleanups.

	Updated/fixed packages: ctorrent, saveconfig/getconfig,
	sdl_net, util-linux.

	Issues resolved (http://bugs.uclibc.org):

	#529: util-linux doesn't find headers and include libs correctly
	#557: Build ctorrent with SSL support if available

2009.08-rc3, Released August 26th, 2009:

	Additional fixes and cleanups.

	Updated/fixed packages: alsa-utils, berkeleydb, busybox, dbus,
	directfb, enchant, kernel headers.

	Issues resolved (http://bugs.uclibc.org):

	#471: Allow directfb compilation with debug
	#541: Removal of CVS directories in target filesystem broken
	#547: berkeleydb: Update config.{sub, guess}
	#549: enchant: Fix dependencies.
	#569: Fix alsa-utils build for x86 on x86-64

2009.08-rc2, Released August 6th, 2009:

	Additional fixes and new features.

	New packages: libuuid, gcc 4.3.4.

	Updated/fixed packages: busybox, classpath, gzip, ipsec-tools,
	jamvm, libusb, microperl, neon, popt, sed, webkit.

	Fixed issue with 'make oldconfig'

	Issues resolved (http://bugs.uclibc.org):

	#525: sed broken with external toolchain
	#537: Fix gzip build with recent glibc

2009.08-rc1, Released August 2nd, 2009:

	Fixes all over the tree and new features.

	Improvement of external toolchain support:
	  - Support for glibc toolchains.
	  - The toolchain configuration announced to Buildroot is
	    verified against the real toolchain configuration.
	  - Fixes, documentation.

	Cleanup X.org support: clarified configuration options, and
	removed mandatory dependency on useless libraries such as
	libXt or libXaw.

	New QT-based configurator, usable using 'make xconfig'.

	Support for the Xtensa architecture.

	Toolchain: GCC 4.4.1, 2.6.30 kernel headers, removed < 2.6.26
	headers.

	New packages: bmon, ctorrent, dosfstools, enchant,
	gst-plugins-bad, iw, libmms, libnl, netstat-nat, ntfsprogs,
	sdl_gfx, spawn-fcgi.

	Updated packages: bind, busybox, coreutils, sqlite, directfb,
	expat, gamin, gnuconfig, haserl, ipsec-tools, classpath,
	libcurl, libglib2, liblockfile, libpng, libsoup, libxml2,
	lighttpd, ltp-testsuite, lvm2, matchbox, memstat,
	gst-plugins-good, gstreamer, libogg, libvorbis, mplayer,
	neon, openssl, pciutils, php, qt, ruby, sawman, webkit,
	wpa-supplicant, xdriver_xf86-input-synaptics,
	xdriver_xf86-video-intel, xlib_libXfont, xlib_libXft,
	xlib_libXt, xproto_xproto, xserver-xorg, xutil_makedepend,
	xutil_util-macros.

	Issues resolved (http://bugs.uclibc.org):

	#83: liblockfile fails to compile due to eaccess redefinition
	#163: Xtensa architecture port
	#171: xorg-server / kernel headers 2.6.26 - vm86.c compilation issue
	#241: device mapper + lvm2: build together
	#243: ctorrent: new package
	#247: ntfsprogs: new package
	#271: Library 'libgcc_s.so.1' not installed in search path
	#287: New package libnl
	#289: New package iw
	#331: Update MPlayer to version 1.0rc2
	#333: Bump sqlite package to 3.6.15
	#349: update libsoup to version 2.26.2
	#357: New package netstat-nat
	#359,#413: Upgrade openvpn to Makefile.autotools.in
	#367: linux kernel compile error for arm926t
	#369: Add SDL_gfx package
	#373: Support for building gstreamer without libxml
	#379: update DirectFB to version 1.4.0
	#383: gst-plugins-good: Allow soup plugin to be configured
	#385: neon: Fix pkgconfig dependency
	#387: Tremor not installed to toolchain
	#389: New package bmon
	#391: gstreamer: Bump version to 0.10.23
	#393: gst-plugins-base: Bump version to 0.10.23
	#395: gst-plugins-bad: New package
	#403: Error while building iso9660 image
	#409: Bump php package to 5.2.10
	#411: ipsec-tools: Bump version to 0.7.2
	#417: New package spawn-fcgi
	#419: Bump lighttpd package to 1.4.23
	#421: toolchain: Clean up toolchain locale support menu
	#427: webkit: Update to WebKit svn r44552
	#437: ltp-testsuite: Bump version to 20090630
	#451: Upgrade from unmaintained dosfstools-2.11 to dosfstools-3.0.3
	#467: DirectFB 1.4.1
	#473: memstat_0.5.tar.gz has install with -D and that fails "make"
	#491: libxml2: Bump version to 0.7.3
	#495: Bump bind package to 9.5.1-P3 (security)
	#497: OpenSSL RSA key generation hangs on x86_64
	#509: Bump sqlite package to 3.6.16
	#523: pciutils broken with external toolchain
	#533: Update gamin to 0.1.10 to fix compilation

2009.05, Released June 1st, 2009:

	Fixes for dropbear & diffutils, bump linux-advanced 2.6.29.x
	version and marked ubifsroot as broken.

2009.05-rc3, Released May 27th, 2009:

	Fixes for toolchain (gcc arm pr37436), stable kernel versions,
	busybox, curl, libusb, readline, python and strace.

	Issues resolved (http://bugs.uclibc.org):

	#345: libcurl package needs a urandom fix

2009.05-rc2, Released May 19th, 2009:

	Fixes for toolchain (gcc w/softfloat on ppc, 3.4.6 buildfix
	for newer hosts), stable kernel versions, busybox, cups,
	dmraid, docker, mesa3d, rsync and updated defconfigs.

	xserver marked as broken on AVR32 and atngw100-expanded
	config removed.

	Issues resolved (http://bugs.uclibc.org):

	#167: metacity does not build
	#295: gamin installs python support even if python is disabled
	#323: gen_matypes fails to execute during build of Mesa when us...

2009.05-rc1, Released May 5th, 2009:

	Fixes all over the tree, further conversion of packages to
	Makefile.autotools.in and we now build host versions of
	packages where needed for build time dependencies instead of
	relying on the correct versions being available on the build
	host. Ancient toolchain / busybox versions have furthermore
	been removed as announced in the 2009.02 release notes.

	New packages: flac, gob2, lzop, taglib, wpa_supplicant

	Updated packages: avahi, bind, binutils, busybox, dbus, dbus-glib,
	directfb, dnsmasq, freetype, gcc, gmp, gstreamer, iptables, kernel
	headers, kexec, libglib2, libpng, libsndfile, lua, mpfr, ntfs-3g,
	openssl, php, qtopia4, rsync, samba, sqlite, tar, uboot, uclibc,
	util-linux, xorg7, xerces

	Issues resolved (http://bugs.uclibc.org):

	#5,#77,#141,#143: Convert php package to Makefile.autotools.in
         and a ton of other improvements
	#19: page.h missing by util-linux
	#37: update libglib2 to version 2.18.4
	#61: tslib puts staging_dir into pkgconfig file
	#69: tar refuses to build
	#71,#175: ./wchar.h:41:12: error: empty filename in #include
	#73: Bump openssl package to the latest version
	#81: New package wpa_supplicant
	#99: new package: flac
	#101: update gstreamer packages
	#105,#313: menuconfig segfaults on tinyx if wchar is not
         selected
	#107: convert libvorbis to Makefile.autotools.in
	#109: Make pppd package avoid bsd err
	#111: binutils 2.17 fails to build when texinfo >= 4.10
	#133: Modify ncurses5-config to get correct include path
	#137: Bump php to version 5.2.9
	#139: Bump sqlite to 3.6.11 and convert to
         Makefile.autotools.in
	#145: Bump bind package to 9.5.1-P1 (security)
	#147: buildroot toolchain fails to build w/binutils-2.19.1
	#151: openssl package trivial fixes
	#161: vim fails on patching with errors in configure.patch
	#169: blackbox-0.70.1 does not build
	#177: xdriver_xf86-input-keyboard does not build
	#179: Upgrade dropbear to Makefile.autotools.in
	#181: Update to Xorg 7.4
	#187: ntfs-3g: could not build cross
	#191: alsa-lib ARM binaries always built with EABI
	#213: Bump wpa_supplicant package to version 0.6.9
	#217: Bump openssl package to 0.9.8k (security)
	#219: Toolchain build fails on m4
	#225: m4 macros are out of place
	#233: make ipv6 optional in iptables
	#237: ncftp: convert to Makefile.autotools.in
	#239: ntfs-3g: convert to Makefile.autotools.in
	#245: lzop: new package
	#271: Bump bind package to 9.5.1-P2 (security)
	#277: Bump sqlite package to 3.6.16
	#279: update libglib2 to version 2.20.1
	#281: update DirectFB to version 1.2.8
	#283: add taglib
	#285: compilation of samba fails if IPV6 support is missing
	#293: update samba to version 3.3.3
	#299: add shared-mime-info package
	#307: make openssl package respect build flags

```

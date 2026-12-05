# Alt-F 2.0

Alt-F is a firmware for D-Link network storage boxes (the DNS-320, DNS-320L,
DNS-325 and DNR-322L). This file covers installing, upgrading, using and
building it.

## Contents

- [Supported boxes](#supported-boxes)
- [Install](#install)
  - [Diagnosing installation problems](#diagnosing-installation-problems)
- [Upgrade](#upgrade)
- [Use](#use)
  - [Finding the box IP](#finding-the-box-ip)
  - [First time setup](#first-time-setup)
  - [Alt-F packages](#alt-f-packages)
  - [Disk details](#disk-details)
  - [RAID](#raid)
  - [Special folders](#special-folders)
  - [File browser](#file-browser)
  - [Printers](#printers)
  - [Disk spindown](#disk-spindown)
  - [Front button](#front-button)
  - [Back button](#back-button)
- [Build](#build)
  - [Host](#host)
  - [Source](#source)
  - [Build steps](#build-steps)
  - [Testing](#testing)

## Supported boxes

Alt-F 2.0 is built for:

* DNS-320 rev-A and rev-B
* DNS-320L
* DNS-325
* DNR-322L

**Not supported in Alt-F 2.0:**

* DNS-321
* DNS-323
* DNS-327L

Those three boxes are no longer supported. Use Alt-F 1.0 on them.
Do not flash Alt-F 2.0 on an unsupported box.

If you would like support for one of these boxes, open an issue on the
project's GitHub repository (`github.com/wardpauwels/alt-f`).

Alt-F 2.0RC1 has so far been tested in an emulator (see `docs/TEST-REPORT.md`),
not yet on every box. Alt-F 2.0RC6 was reported to work on the maintainer's
local box (see issue #21 on GitHub). Earlier releases were tested on a DNS-325-rev-A1 and a
DNS-320L-rev-A1, and reported to work on the DNS-325-rev-A2, DNS-320L-rev-A3
and DNS-320-rev-A1/A2/B1/B2.

> **OF COURSE THIS IS DANGEROUS, AND CAN TURN YOUR BOX INTO AN EXPENSIVE BLACK
> BRICK IN YOUR DESKTOP. YOU HAVE BEEN WARNED.**

## Install

To use Alt-F you have to flash it using the same method used to upgrade the
vendor's firmware. This method replaces the D-Link firmware and probably will
void the box warranty.

1. Reboot the box before starting any upgrade.

2. Uninstall ffp if you have it installed. Renaming the `ffp` folder to
   `ffp-orig` is enough. You can install ffp later using the Alt-F
   "ffp Package Manager" and recover configuration files from `ffp-orig`.

   When Alt-F starts, if an ffp directory is found in the root directory of
   any filesystem, its init script will be executed. Disable all ffp init
   scripts you don't need, and keep only the services Alt-F doesn't have.

3. Look at the label on the bottom of the box to find its hardware revision,
   then pick the matching Alt-F-2.0RC1 `.bin` file and flash it with the normal
   firmware upgrade method.

   Example: `Alt-F-2.0RC1-DNS-320-rev-Ax.bin` is for a DNS-320 rev-A1 or rev-A2,
   but **not** for a DNS-320-rev-B1.

   Don't flash firmware if your box is not on the supported list above.

   The Alt-F firmware upgrade web page can flash the vendor's firmware, so you
   can always "downgrade".

4. After the reboot, clear your browser cache, as stale cache often causes
   problems. Use a current browser (Firefox, Chrome, Edge or Safari).

### Diagnosing installation problems

#### 0. Blue power LED blinking slowly, disk LEDs blinking randomly

This means fsck is checking your disk filesystems. It happens when the box
was not cleanly shut down, which is what the vendor's firmware does.

Your data is not available until the check finishes. The blue power LED
stops blinking and stays on steadily when it's done. The check can take a
long time, depending on disk size and usage: checking an 88% full 230 GB
disk takes about 12 minutes.

On power-off or reboot, Alt-F unmounts the disks properly, so the check
won't run again at later reboots.

#### 1. Power LED not blinking, and no access to the Alt-F web home page

Before pulling the power cord, check whether Alt-F is running: press and
**keep** pressing the power button.

If Alt-F is running, after three seconds the right orange LED starts
flashing. Three seconds later the left orange LED starts flashing. After
three more seconds the LEDs stop blinking and you can release the button.

This means Alt-F is running, but you can't communicate with it. There is a
network problem; see item 2 below.

To reboot, release the power button while the right LED is flashing. To
power off, release it while the left LED is flashing.

If neither works, pull the power cord and restart the box. It will boot
back into the vendor's software.

#### 2. Network problems

Network problems are the most common cause of trouble.

If your box uses DHCP, give it a static IP instead, using the vendor's web
page. Alt-F will use that IP. With DHCP, the current IP may already be in
use by another computer, or the router may ignore traffic from a device
whose IP it didn't assign.

You can also try to ping, telnet, ssh or ftp to the box, and post the
results.

## Upgrade

1. If you still use the "on top" or "reloaded" method (now discontinued),
   flash Alt-F, then after rebooting delete the `alt-f` folder (NOT the
   `Alt-F` folder; note the case) and the `fun_plug` script.

2. Reboot the box before starting any upgrade.

3. Save your current settings to a desktop computer: **System → Settings**,
   "Computer Disk" section, "Save current settings to file", then Download.

4. Look at the label on the bottom of the box to find its hardware revision,
   then pick the matching Alt-F-2.0RC1 `.bin` file and flash it with the normal
   firmware upgrade method.

   Example: `Alt-F-2.0RC1-DNS-320-rev-Ax.bin` is for a DNS-320 rev-A1 or rev-A2,
   but **not** for a DNS-320-rev-B1.

   Don't flash firmware if your box is not on the supported list above.

5. Update all disk-installable packages: **Packages → Alt-F**, UpdatePackageList,
   then UpdateAll. Stop all services first: **System → Utilities**, Services
   section, StopAll.

## Use

To use Alt-F you can use its administering web pages, directing a web browser
to the box default IP.

The web pages work with current browsers (Firefox, Chrome, Edge, Safari),
also on phones. The default "modern" theme has a side menu with collapsible
groups and light, dark or automatic colours (the button at the bottom of the
menu); the older "dull" theme can be chosen in System -> Utilities, Theme.

With the web pages you can do most of the administrative tasks. One of the
most likely causes for failures in the web pages is spaces in file names and
browser caching. Please send a report and a patch.

### Online help

Some web pages have online help, accessed through the (?) icon near the page
title. Please use it!

### Finding the box IP

When booting, and to assign itself an IP, Alt-F first tries to use an IP
supplied through the kernel command line. If none is supplied, it tries its
own flashed settings. If that fails, it tries the vendor's firmware flash
defaults. If that fails too, it requests an IP from a DHCP server, and
finally it looks for an unassigned IP in the 192.168.1.254 to 192.168.1.240
range.

In detail, when Alt-F boots, it searches:

0. **Kernel command line.** A name and IP supplied there (the default when
   using the supplied `fun_plug` script).
1. **Flash settings.** If not found, Alt-F uses its own settings in flash.
   Do a "Save Settings" from the web page after any change you want to keep
   across reboots. Alt-F and the vendor's defaults can coexist in flash while
   there is space available.
2. **Vendor's settings.** If not found, Alt-F uses one of the vendor's files
   in flash, and if the box was *not* using DHCP, the IP specified there.
3. **DHCP.** If not found, Alt-F tries DHCP. Check your router's web page to
   see which IP was assigned.
4. **Fallback.** If no DHCP server is available, Alt-F uses the first free IP
   in the 192.168.1.254 to 192.168.1.240 range.

When booting with the `fun_plug` script, your box keeps the same IP and name
as before.

If you boot after flashing Alt-F, and your box had a fixed IP in the vendor's
firmware, it keeps the same IP and name. If it was using DHCP in the vendor's
firmware, it may get a different IP under Alt-F. In that case, find the
assigned IP on the DHCP server's web page (usually your router) before trying
Alt-F, so you know how to do it.

In the worst case the box IP will be 192.168.1.240, but this is very unlikely.

For a server, the easiest and recommended approach is to set a fixed IP in
the vendor's firmware first. Alt-F will then use that IP.

### First time setup

After getting the box IP and opening it in a browser, you will see the Alt-F
status page. To reach any other page you have to set up and confirm an
administrative password. The `root` user (the Linux administrator) gets the
same password.

SSH is available by default. It is served on demand by inetd (Services ->
Network, inetd); the standalone dropbear service is off.

Log in with ssh and change the root password with the `passwd` command.
Telnet is disabled by default; it can be enabled in Services -> Network,
inetd. If you later change the password on the web page, the root password is
changed too. So the recommended order is: set a web password first, then log
in with ssh and change the root password.

The first time you use the web pages or change the password, you are guided
through a small set of pages and asked for a few configuration details. If you
miss or skip any of them, follow this sequence manually:

- **Setup -> Host.** Set your host details (name, description, workgroup) and
  the networking details.
- **Setup -> Time.** Set your timezone (the country and city where you live)
  and adjust the clock.
- **Disk Wizard.** Format your disks, or leave them as they are. Alt-F
  recognizes most partitioning schemes. Some partitioning schemes, filesystems
  or RAID layouts are not recognized by the vendor's firmware.
- **Setup -> Users.** Create at least one user. You will be asked for a
  filesystem where a directory called `Users` is created, which holds all the
  users' home directories. To create a user, enter a user name such as
  `John Smith`, a nick name such as `jsmith` (no spaces), and a password with
  its confirmation. You can keep the default User and Group Ids. The user name
  and password authenticate under MS-Windows; the nick name and password
  authenticate under Linux.
- **Services -> Network.** Start the network service you want, or several at
  once. Most MS-Windows users want smb/samba. Shares named `Users`,
  `Public RW` and `Public RO` are then available (*after* you create at least
  one user).
- **System -> Settings.** Finally, save the settings to flash memory. The
  vendor's flashed settings are lost only if you deliberately clear them.
  However, they use almost all the available flash space, so you may see an
  error message when saving Alt-F settings.

If you don't save settings, a new RSA/DSA key pair is generated for
dropbear/ssh on each reboot, and your ssh client will complain.

After you save the settings, Alt-F uses them on the next reboot. If you set a
new IP on the Host page, write it down.

### Alt-F packages

Install extra software packages to disk with the Package -> Alt-F menu. You
choose a filesystem where a folder named `Alt-F` is created, and all installed
package files are written there.

**Don't add, remove or change any file in this folder directly**, as the
system might hang.

Some installed packages have administering web pages, reached through the
menus. Their entries appear under Services -> User, Services -> Network or
Services -> System. Some packages also add menu entries elsewhere, for example
Disk -> LVM or Disk -> Encryption.

### Disk details

When a new disk is detected, internal or USB, at boot or by hot-plugging,
Alt-F first checks and, if necessary, fixes all its filesystems, either because
they are "dirty" or because it's time to do so. A filesystem is dirty if the box
was not properly shut down or rebooted. That is what happens with the vendor's
firmware, and it is what motivated Alt-F in the first place.

On its first boot Alt-F finds all filesystems dirty and does a lengthy
check/fix. On very large disks this can take tens of minutes (12 minutes on an
88% full 230 GB disk). During the check/fix, the LED of the disk being checked
flashes, and the power LED flashes with a "heartbeat" rhythm.

On power-off or reboot Alt-F unmounts the disks properly, so the check/fix
won't happen again at the second and later reboots. However, a check/fix runs
every M mounts, or after D days since the last check. The web status page warns
you when it's time to start a filesystem check, so you can avoid the lengthy
check at the next boot.

After checking and fixing, Alt-F mounts all the filesystems under `/mnt/<name>`,
where `<name>` is either the partition name, such as `/mnt/sda3`, or a
filesystem label, such as `/mnt/Backups`.

If a partition is still dirty after the check/fix step, it is mounted read-only,
so it can't be damaged further.

You can set a filesystem label on the Disk -> Filesystem web page. This doesn't
work for NTFS, unless you install the ntfsprogs package first. Ext2/3/4, VFAT,
NTFS and ISO9660 filesystems are recognized.

### RAID

RAID-0, 1 and 5 (using an external USB disk) and linear RAID (JBD) are
recognized, assembled and mounted when a disk is inserted or detected.

The LEDs stay steady orange when a RAID device is degraded, and flash orange
during a resync or rebuild. The status web page shows the expected time to
completion.

RAID hot-plugging is not yet fully functional. Inserted devices work fine: they
are assembled incrementally and their filesystems are mounted. But if a device
is removed and reinserted, hot-plugging might not work properly.

Because arrays are added and mounted incrementally as soon as possible, they
must have an active "intent bitmap". Otherwise a rsync happens when the second
(RAID-1) or third (RAID-5) device is inserted. This is work in progress.

### Special folders

When mounting filesystems, Alt-F looks for a directory called `ffp` in the
filesystem root. If it finds one, it creates a link to it at the root, `/`.
Use the "ffp Package Manager" web page to install, update or remove ffp
packages.

A directory named `Users` is linked to `/home`.

Alt-F also looks for a directory called `Alt-F`. If it finds one, it is
aufs-mounted on top of `/`, shadowing it. Any files there, including
executables, are used instead.

**Mostly, don't change or add anything in that directory**, or the box might
crash.

### File browser

The Folders page (Disk menu) browses the mounted disks, lists the files of each
folder with their size, and lets you:

- **Search** the files and folders below the current folder, by name. At most 500
  matches are shown.
- **Upload** a file into the current folder, up to 100 MB. An existing file is not
  overwritten.
- **Delete** a file or folder. It moves to the `.altf-trash` folder on the same disk,
  after a confirmation, and is not removed at once.

**Trash and settings** lists the deleted items with their original location and
expiry date. Each one can be restored, or the whole trash emptied. The retention
period is 1, 7, 30, 90 or 365 days, or never; the default is 30 days. A daily cron
job removes the items older than the retention period.

Paths are checked by the server: a `..` component, or a symbolic link leading out of
the disk, is refused, and only mounted disks under `/mnt` can be used.

### Printers

USB-attached printers are recognized too. A rudimentary lpd spooler is used for
them, and they can also be used with samba.

### Disk spindown

Disks can be set to sleep after a set time of inactivity on the
Disk -> Utilities web page. When a disk spins down, its orange LED flashes
slowly. If both disks are on standby, the box power LED turns off. The network
LED can't easily be controlled, so it stays on.

### Front button

Keep the front button pressed for more than 3 seconds. The right LED starts
flashing. If you release the button while it flashes, an orderly reboot is done.
Keep pressing for three more seconds and the left LED starts flashing. If you
release the button then, the box does an orderly shutdown.

Read the AboutButtonsAndLeds wiki.

Reboot and power-down cleanly stop all processes, unmount the filesystems and
stop the RAID devices. Internal or external disks can be hot-removed after
being "ejected" with the `eject` command or on the "Disk utils" web page.

### Back button

The back button has three functions:

- **Short press (a couple of seconds):** runs a script that you have to write.
- **More than 10 seconds:** you can telnet to the box on port 26 as the `root`
  user, without a password.
- **More than 20 seconds:** all saved settings in flash memory are erased, and
  the box does a controlled reboot.

Read the AboutButtonsAndLeds wiki.

## Build

### Host

The build uses buildroot 2019.02.8, whose host tools don't compile with
current compilers (gcc 14). Build inside a Debian 10 "buster" system, for
example a chroot on a current Debian or a WSL2 Debian on Windows:

```sh
debootstrap buster /srv/buster http://archive.debian.org/debian
mount --bind /proc /srv/buster/proc; mount --bind /sys /srv/buster/sys
mount --rbind /dev /srv/buster/dev
chroot /srv/buster
```

Install the usual build tools in it (build-essential, bison, flex, gawk,
texinfo, gettext, python, unzip, bc, cpio, rsync, wget, git, squashfs-tools,
mtd-utils, u-boot-tools) and build as a normal user, not root.
`mkinitramfs.sh` uses sudo, so give that user sudo rights.

### Source

```sh
git clone <this repository> alt-f
cd alt-f
```

Git keeps the executable bits and the symlinks; copying the tree through a
Windows filesystem loses them.

### Build steps

```sh
rm -f .config
. exports dns325          # 'exports' must be sourced, not executed
./mktc.sh                 # once: the cross toolchain (gcc 7.4, uClibc-ng 1.0.44)
make > build.log 2>&1     # packages, kernel and root filesystem
./mkinitramfs.sh          # base and extra root filesystem images
./mkfw.sh                 # the firmware files
```

`dns325` builds the firmware for all the supported boxes: DNS-320 rev A
and B, DNS-320L, DNS-325 and DNR-322L.

> **Don't run two builds at the same time.** A kernel and a full build in
> parallel can run out of memory.

When finished, `build/binaries/dns325/` holds:

| File                        | Contents                              |
|-----------------------------|---------------------------------------|
| `Alt-F-<version>-<box>.bin` | the firmware files to flash, with `.sha1` files |
| `zImage`, `*.dtb`           | the kernel and device trees           |
| `rootfs.arm.*`              | the root filesystem images            |

The kernel is built from `build/project_build_arm/dns325/linux-6.12.120`,
configured from `local/dns325/linux-6.12.120.config`. After changing that
file in an existing build tree, also change the tree's `.config` (or delete
it), then run `make linux26`.

### Testing

There is no emulator for the boxes' Kirkwood chip, so the firmware is
tested on QEMU's ARM `versatilepb` board, with a kernel built from the
same 6.12 tree and config plus that board's drivers:

```sh
scripts/qemu-boot-test.sh image|start|stop|cmd "..."
scripts/qemu-svc-test.sh [web pages services ...]
```

`qemu-boot-test.sh` boots the real root filesystem images (and an emulated
settings flash). `qemu-svc-test.sh` tests the web interface, every page,
ssh/sftp, Samba, ftp over TLS and rsync from the host. Both are run as
root on the build host; see the top of each script.

Without a local firmware build, `scripts/qemu-prepare.sh kernel` builds the
QEMU kernel and `scripts/qemu-prepare.sh images Alt-F-*.bin` takes the images
out of a firmware file, for example the artifact of the CI Firmware build.

`scripts/webtest-wsl.sh` runs only the web interface under qemu-user, which
is quicker for web page work.

Results of the last full test: [docs/TEST-REPORT.md](docs/TEST-REPORT.md).

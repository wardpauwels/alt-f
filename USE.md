# How to Use Alt-F

To use Alt-F you can use its administering web pages, directing a web browser
to the box default IP.

The web pages work with current browsers (Firefox, Chrome, Edge, Safari),
also on phones. The default "modern" theme has a side menu with collapsible
groups and light, dark or automatic colours (the button at the bottom of the
menu); the older "dull" theme can be chosen in System -> Utilities, Theme.

With the web pages you can do most of the administrative tasks. One of the
most likely causes for failures in the web pages is spaces in file names and
browser caching. Please send a report and a patch.

## Online help

Some web pages have online help, accessed through the (?) icon near the page
title. Please use it!

## Finding the box IP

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

## First time setup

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

## Alt-F packages

Install extra software packages to disk with the Package -> Alt-F menu. You
choose a filesystem where a folder named `Alt-F` is created, and all installed
package files are written there.

**Don't add, remove or change any file in this folder directly**, as the
system might hang.

Some installed packages have administering web pages, reached through the
menus. Their entries appear under Services -> User, Services -> Network or
Services -> System. Some packages also add menu entries elsewhere, for example
Disk -> LVM or Disk -> Encryption.

## Disk details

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

## RAID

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

## Special folders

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

## Printers

USB-attached printers are recognized too. A rudimentary lpd spooler is used for
them, and they can also be used with samba.

## Disk spindown

Disks can be set to sleep after a set time of inactivity on the
Disk -> Utilities web page. When a disk spins down, its orange LED flashes
slowly. If both disks are on standby, the box power LED turns off. The network
LED can't easily be controlled, so it stays on.

## Front button

Keep the front button pressed for more than 3 seconds. The right LED starts
flashing. If you release the button while it flashes, an orderly reboot is done.
Keep pressing for three more seconds and the left LED starts flashing. If you
release the button then, the box does an orderly shutdown.

Read the AboutButtonsAndLeds wiki.

Reboot and power-down cleanly stop all processes, unmount the filesystems and
stop the RAID devices. Internal or external disks can be hot-removed after
being "ejected" with the `eject` command or on the "Disk utils" web page.

## Back button

The back button has three functions:

- **Short press (a couple of seconds):** runs a script that you have to write.
- **More than 10 seconds:** you can telnet to the box on port 26 as the `root`
  user, without a password.
- **More than 20 seconds:** all saved settings in flash memory are erased, and
  the box does a controlled reboot.

Read the AboutButtonsAndLeds wiki.

[TOC]

# Alt-F 2.0 Installation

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
not yet on every box. Earlier releases were tested on a DNS-325-rev-A1 and a
DNS-320L-rev-A1, and reported to work on the DNS-325-rev-A2, DNS-320L-rev-A3
and DNS-320-rev-A1/A2/B1/B2.

> **OF COURSE THIS IS DANGEROUS, AND CAN TURN YOUR BOX INTO AN EXPENSIVE BLACK
> BRICK IN YOUR DESKTOP. YOU HAVE BEEN WARNED.**

## How to install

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

## Diagnosing installation problems

### 0. Blue power LED blinking slowly, disk LEDs blinking randomly

This means fsck is checking your disk filesystems. It happens when the box
was not cleanly shut down, which is what the vendor's firmware does.

Your data is not available until the check finishes. The blue power LED
stops blinking and stays on steadily when it's done. The check can take a
long time, depending on disk size and usage: checking an 88% full 230 GB
disk takes about 12 minutes.

On power-off or reboot, Alt-F unmounts the disks properly, so the check
won't run again at later reboots.

### 1. Power LED not blinking, and no access to the Alt-F web home page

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

### 2. Network problems

Network problems are the most common cause of trouble.

If your box uses DHCP, give it a static IP instead, using the vendor's web
page. Alt-F will use that IP. With DHCP, the current IP may already be in
use by another computer, or the router may ignore traffic from a device
whose IP it didn't assign.

You can also try to ping, telnet, ssh or ftp to the box, and post the
results.

## How to upgrade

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

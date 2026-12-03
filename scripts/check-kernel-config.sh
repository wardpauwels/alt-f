#!/bin/sh
# Check that a kernel .config has what the Kirkwood boxes (DNS-320, DNS-320L,
# DNS-325, DNR-322L) need to start and to reach their flash, disks and network.
#   scripts/check-kernel-config.sh <kernel .config>
# Exits 1 and names every missing option. mkfw.sh runs it before making the
# firmware: QEMU can't emulate the Kirkwood hardware, so a missing driver
# option only shows on a real box. Example: 2.0RC1 lacked
# MTD_NAND_ECC_SW_HAMMING, so the NAND driver failed and a flashed box had
# no settings, no extra image and couldn't be flashed again.

cfg=${1:?usage: $0 <kernel .config>}
test -f "$cfg" || { echo "check-kernel-config: $cfg not found"; exit 1; }

# option        why it is needed (all built in: they are needed before
#               the extra image with the modules is mounted)
required="
MACH_KIRKWOOD		Kirkwood SoC support
PINCTRL_KIRKWOOD	Kirkwood pin setup
ARM_APPENDED_DTB	the device tree is appended to the kernel (stock U-Boot has none)
ARM_ATAG_DTB_COMPAT	U-Boot's boot arguments reach the appended device tree
CMDLINE_EXTEND		the built-in command line is added to U-Boot's
BLK_DEV_INITRD		the base image is an initramfs
BLK_DEV_RAM		/dev/ram0 for the base image
SQUASHFS		base and extra images are squashfs
SQUASHFS_XZ		the images are xz compressed
AUFS_FS			the root is an aufs stack of the images
BLK_DEV_LOOP		the extra image is loop mounted when it comes by tftp
DEVTMPFS		device nodes at boot
TMPFS			/tmp
MTD			flash
MTD_OF_PARTS		flash partitions from the device tree
MTD_BLOCK		mtdblock5: the settings partition is mounted as jffs2
MTD_RAW_NAND		NAND flash
MTD_NAND_ORION		the Kirkwood NAND controller
MTD_NAND_ECC		NAND ECC engines
MTD_NAND_ECC_SW_HAMMING	the software ECC orion_nand uses (else: probe fails, -524)
MTD_UBI			the extra image partition (mtd3) is UBI
UBIFS_FS		the extra image filesystem
JFFS2_FS		the settings partition (mtd5)
MV643XX_ETH		the network port
MVMDIO			the network PHY bus
SATA_MV			the SATA controller
ATA			SATA disks
BLK_DEV_SD		disks
SWAP			swap on the disks (flashing from the web page needs it)
GPIO_MVEBU		GPIOs: LEDs, buttons, power-back-on line
RTC_DRV_MV		the clock
"

fail=0
echo "$required" | while read -r opt why; do
	test -z "$opt" && continue
	if ! grep -q "^CONFIG_$opt=y\$" "$cfg"; then
		echo "check-kernel-config: CONFIG_$opt must be y ($why)"
		echo x
	fi
done > /tmp/kcheck.$$
if grep -q '^x$' /tmp/kcheck.$$; then fail=1; fi
grep -v '^x$' /tmp/kcheck.$$
rm -f /tmp/kcheck.$$

# a panic (e.g. no root) must restart the box, not leave it hanging
pt=$(sed -n 's/^CONFIG_PANIC_TIMEOUT=//p' "$cfg")
if test -z "$pt" || test "$pt" -le 0; then
	echo "check-kernel-config: CONFIG_PANIC_TIMEOUT must be > 0 (restart after a panic)"
	fail=1
fi

if test $fail = 0; then
	echo "check-kernel-config: $cfg OK"
fi
exit $fail

#!/bin/sh
# Flash Alt-F 2.0RC2 on a DNS-320 rev A that runs 2.0RC1, without the web page.
# Run on the box with the extra image on stdin (it never has to fit in RAM):
#   ssh root@<box> sh /tmp/flash-rc2.sh < sqimage-2.0RC2
# Needs in /tmp: orion_nand_ecc.ko kernel-2.0RC2 initramfs-2.0RC2 SHA1SUMS
# Order: extra image first; if anything fails before the kernel is written,
# the box still starts 2.0RC1 as now.

SQSIZE=68026368
cd /tmp || exit 1
die() { echo "STOPPED: $*"; exit 1; }

echo "== checks"
grep -q DNS-320-Ax /tmp/board || die "not a DNS-320 rev A"
for f in orion_nand_ecc.ko kernel-2.0RC2 initramfs-2.0RC2; do
	grep " $f\$" SHA1SUMS | sha1sum -c - || die "$f missing or damaged"
done
grep -q '^mtd1:' /proc/mtd || insmod /tmp/orion_nand_ecc.ko || die "insmod failed"
grep -q '^mtd1: 00500000 00020000 "uImage"' /proc/mtd || die "mtd1 is not uImage"
grep -q '^mtd2: 00500000 00020000 "ramdisk"' /proc/mtd || die "mtd2 is not ramdisk"
grep -q '^mtd3: 06600000 00020000 "image"' /proc/mtd || die "mtd3 is not image"
mount -t ubifs | grep -q . && die "a UBI filesystem is mounted"
ubidetach -p /dev/mtd3 > /dev/null 2>&1

echo "== extra image (mtd3): ubiformat from stdin, $SQSIZE bytes"
ubiformat -y -s 2048 -O 2048 -f - -S $SQSIZE /dev/mtd3 || die "ubiformat failed (kernel and base image not touched)"
ubiattach -d 1 -p /dev/mtd3 -O 2048 || die "ubiattach failed (kernel and base image not touched)"
mkdir -p /tmp/ubichk
mount -t ubifs -o ro /dev/ubi1_0 /tmp/ubichk || die "UBI volume does not mount (kernel and base image not touched)"
echo "extra image contents: $(ls /tmp/ubichk | tr '\n' ' ')"
umount /tmp/ubichk; ubidetach -p /dev/mtd3
echo "extra image OK"

flash() { # file mtd
	sz=$(stat -c %s $1)
	ebs=$(cat /sys/class/mtd/$2/erasesize)
	bbc=$(cat /sys/class/mtd/$2/bad_blocks)
	ecnt=$(( (sz + ebs - 1) / ebs + bbc ))
	echo "== $1 -> $2: erasing $ecnt blocks, writing $sz bytes"
	flash_erase -q /dev/$2 0 $ecnt || die "flash_erase $2 failed"
	nandwrite -qmp /dev/$2 $1 || die "nandwrite $2 failed"
	sync; echo 3 > /proc/sys/vm/drop_caches
	a=$(sha1sum < $1 | cut -d' ' -f1)
	b=$(nanddump -q -l $sz /dev/$2 | head -c $sz | sha1sum | cut -d' ' -f1)
	test "$a" = "$b" || die "$2 verify failed: $a != $b  -- DO NOT REBOOT, paste this output"
	echo "$2 verified OK"
}
flash initramfs-2.0RC2 mtd2
flash kernel-2.0RC2 mtd1

echo "== flashed: $(nanddump -q -l 128 /dev/mtd1 | strings | grep Alt-F) / $(nanddump -q -l 128 /dev/mtd2 | strings | grep Alt-F)"
echo "ALL DONE. Reboot the box with: reboot"

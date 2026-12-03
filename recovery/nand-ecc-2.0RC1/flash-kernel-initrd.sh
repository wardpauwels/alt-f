#!/bin/sh
# Flash only the kernel (mtd1) and the base image (mtd2) of an Alt-F 2.0 release
# on a DNS-320 rev A that already runs 2.0RC2 or later (NAND works), leaving the
# extra image (mtd3, UBI, in use) alone. For releases that only change the
# kernel and/or base image.
#   ssh root@<box> sh /tmp/flash-kernel-initrd.sh 2.0RC3
# Needs in /tmp: kernel-<ver> initramfs-<ver> SHA1SUMS

V=${1:?usage: $0 <version, e.g. 2.0RC3>}
cd /tmp || exit 1
die() { echo "STOPPED: $*"; exit 1; }

echo "== checks"
grep -q DNS-320-Ax /tmp/board || die "not a DNS-320 rev A"
for f in kernel-$V initramfs-$V; do
	grep " $f\$" SHA1SUMS | sha1sum -c - || die "$f missing or damaged"
done
grep -q '^mtd1: 00500000 00020000 "uImage"' /proc/mtd || die "mtd1 is not uImage"
grep -q '^mtd2: 00500000 00020000 "ramdisk"' /proc/mtd || die "mtd2 is not ramdisk"
head -c 128 kernel-$V | strings | grep -q "Alt-F-$V, kernel" || die "kernel-$V has no Alt-F-$V header"
head -c 128 initramfs-$V | strings | grep -q "Alt-F-$V, initrd" || die "initramfs-$V has no Alt-F-$V header"

flash() { # file mtd
	sz=$(stat -c %s $1)
	ebs=$(cat /sys/class/mtd/$2/erasesize)
	bbc=$(cat /sys/class/mtd/$2/bad_blocks)
	ecnt=$(( (sz + ebs - 1) / ebs + bbc ))
	echo "== $1 -> $2: erasing $ecnt blocks, writing $sz bytes"
	flash_erase -q /dev/$2 0 $ecnt || die "flash_erase $2 failed -- DO NOT REBOOT, paste this output"
	nandwrite -qmp /dev/$2 $1 || die "nandwrite $2 failed -- DO NOT REBOOT, paste this output"
	sync; echo 3 > /proc/sys/vm/drop_caches
	a=$(sha1sum < $1 | cut -d' ' -f1)
	b=$(nanddump -q -l $sz /dev/$2 | head -c $sz | sha1sum | cut -d' ' -f1)
	test "$a" = "$b" || die "$2 verify failed: $a != $b  -- DO NOT REBOOT, paste this output"
	echo "$2 verified OK"
}
flash initramfs-$V mtd2
flash kernel-$V mtd1

echo "== flashed: $(nanddump -q -l 128 /dev/mtd1 | strings | grep Alt-F) / $(nanddump -q -l 128 /dev/mtd2 | strings | grep Alt-F)"
echo "ALL DONE. Reboot the box with: reboot"

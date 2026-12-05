#!/bin/bash
# Prepare what scripts/qemu-boot-test.sh needs, without a local firmware build:
#
#   scripts/qemu-prepare.sh kernel          build the QEMU (versatilepb) kernel
#   scripts/qemu-prepare.sh images <x.bin>  take the base and extra images out of a
#                                           firmware file (e.g. the CI artifact)
#
# kernel: the kernel of the firmware (linux-6.12.120, the patches of
# toolchain/kernel-headers and local/dns325/linux-6.12.120.config) plus the
# drivers of QEMU's versatilepb board. The firmware flash options are widened
# too: the Kirkwood config allows only 1 byte wide flash chips, and the emulated
# NOR flash is 4 bytes wide. The result is in $KDIR (default /srv/altf-qemu-kernel),
# with the modules in $KDIR/mods.
#
# images: fills $W (default /srv/altf-qemu) as 'qemu-boot-test.sh image' does,
# but from a .bin: the initramfs is the base image, and the UBI image is
# unpacked and re-packed as the squashfs that is fetched over tftp, with the
# modules of the QEMU kernel instead of the Kirkwood ones.
#
# Then:
#   export ALTF_QEMU_KERNEL=$KDIR ALTF_QEMU_DIR=$W
#   scripts/qemu-boot-test.sh start
#
# Needs (apt): kmod gcc-arm-linux-gnueabi bc flex bison libssl-dev libelf-dev xz-utils
#   squashfs-tools u-boot-tools gcc python3-pip, and for images: pip ubi_reader python-lzo.
# Run it as root on Linux/WSL; the kernel download is about 150 MB.
set -eu
SRC=$(cd "$(dirname "$0")/.." && pwd)
KVER=6.12.120
KDIR=${ALTF_QEMU_KERNEL:-/srv/altf-qemu-kernel}
W=${ALTF_QEMU_DIR:-/srv/altf-qemu}

kernel() {
	command -v depmod > /dev/null || { echo "depmod not found: apt install kmod"; exit 1; }
	mkdir -p "$KDIR"
	cd "$KDIR"
	if ! test -d linux-$KVER; then
		test -f linux-$KVER.tar.xz || curl -fLO https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-$KVER.tar.xz
		tar xf linux-$KVER.tar.xz
		cd linux-$KVER
		for p in 00-aufs6-kbuild 01-aufs6-base 02-aufs6-mmap 03-aufs6 \
			dns320-dnr322l-dns320l-dns325 remove-mv643xx-debug-msg; do
			patch -p1 -s --no-backup-if-mismatch < $SRC/toolchain/kernel-headers/linux-$KVER-$p.patch
		done
		cd ..
	fi
	cd linux-$KVER
	export ARCH=arm CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-gnueabi-}
	cp $SRC/local/dns325/linux-$KVER.config .config
	cat >> .config <<-EOF
	CONFIG_ARCH_VERSATILE=y
	CONFIG_SERIAL_AMBA_PL011=y
	CONFIG_SERIAL_AMBA_PL011_CONSOLE=y
	CONFIG_NET_VENDOR_SMSC=y
	CONFIG_SMC91X=y
	CONFIG_PCI=y
	CONFIG_PCI_VERSATILE=y
	CONFIG_SCSI=y
	CONFIG_SCSI_LOWLEVEL=y
	CONFIG_SCSI_SYM53C8XX_2=y
	CONFIG_BLK_DEV_SD=y
	CONFIG_MTD=y
	CONFIG_MTD_CFI=y
	CONFIG_MTD_CFI_INTELEXT=y
	CONFIG_MTD_MAP_BANK_WIDTH_4=y
	CONFIG_MTD_PHYSMAP=y
	CONFIG_MTD_PHYSMAP_OF=y
	CONFIG_MTD_BLOCK=y
	CONFIG_RTC_CLASS=y
	CONFIG_RTC_DRV_PL031=y
	EOF
	make olddefconfig > /dev/null
	make -j$(nproc) zImage dtbs modules
	rm -rf mods
	make modules_install INSTALL_MOD_PATH=$PWD/mods > /dev/null
	# qemu-boot-test.sh expects the kernel tree itself at $KDIR
	ln -sfn linux-$KVER/arch "$KDIR/arch"
	ln -sfn linux-$KVER/mods "$KDIR/mods"
	echo "QEMU kernel ready: export ALTF_QEMU_KERNEL=$KDIR"
}

images() {
	local bin=${1:?usage: $0 images <firmware.bin>}
	local t; t=$(mktemp -d)
	gcc -O1 -w -o $t/dns323-fw $SRC/package/alt-f-utils/alt-f-utils-0.1.11/dns323-fw.c
	(cd $t && ./dns323-fw -s "$(readlink -f "$bin")" > /dev/null)
	mkdir -p $W/tftp
	dd if=$t/initramfs of=$W/base.sqfs bs=64 skip=1 status=none	# strip the uImage header
	ubireader_extract_files -k -o $t/ubi $t/sqimage > /dev/null
	rm -rf $W/extra
	cp -a $t/ubi/*/ubimage $W/extra
	rm -rf $W/extra/usr/lib/modules/$KVER
	mkdir -p $W/extra/usr/lib/modules
	cp -a $KDIR/mods/lib/modules/$KVER $W/extra/usr/lib/modules/
	rm -f $W/extra/usr/lib/modules/$KVER/build $W/extra/usr/lib/modules/$KVER/source
	mksquashfs $W/extra $W/tftp/sqimage-dns325 -comp xz -noappend -all-root > /dev/null
	rm -rf $W/extra $t
	for d in 1 2; do test -f $W/disk$d.img || truncate -s 2G $W/disk$d.img; done
	test -f $W/flash.img || tr '\0' '\377' < /dev/zero | head -c 64M > $W/flash.img
	ls -l $W/base.sqfs $W/tftp/sqimage-dns325
}

case "${1:-}" in
	kernel) kernel ;;
	images) shift; images "$@" ;;
	*) echo "usage: $0 kernel | images <firmware.bin>"; exit 1 ;;
esac

#!/bin/bash
# Boot the Alt-F firmware images under QEMU, as close to a DNS-320 as QEMU allows:
# board "versatilepb" (ARM926EJ-S, ARMv5 like the Kirkwood CPU), 128MB RAM.
#
# What boots is the real firmware: the base image (rootfs.arm.sqall.xz, the
# flash "initramfs" partition) as initrd, through /init's "squash-rd" path, and
# the extra image (rootfs.arm.sqimage.xz) fetched by rcS over tftp ("tftpargs="
# boot argument) and stacked with aufs, instead of the UBI volume in NAND.
# Only the kernel and its modules differ: they are built for the emulated board
# from the same patched 6.12 tree and config (see build-kernel below).
#
#   scripts/qemu-boot-test.sh image   prepare the boot files from the build
#   scripts/qemu-boot-test.sh start   boot in the background, serial log in $W/serial.log
#   scripts/qemu-boot-test.sh stop
#   scripts/qemu-boot-test.sh cmd 'command'   run a command on the serial console
#
# The serial console is the unix socket $W/serial.sock (socat - UNIX-CONNECT:...),
# and everything it shows is also logged in $W/serial.log.
#
# Ports on localhost: 8081 web UI, 2222 ssh, 4445 smb, 2121 ftp, 8873 rsync,
# 2049 nfs, 8200 minidlna, 9091 transmission.
# The settings flash partition is a NOR flash (mtd0, jffs2 like the DNS-320's
# NAND mtd5); the firmware flash partitions are not emulated.
# NOT emulated: Kirkwood SoC, NAND flash (kernel/rootfs/sqimage partitions), SATA
# controller (disks are SCSI here), mv643xx ethernet, LEDs, buttons, fan, MCU.
#
# Needs: qemu-system-arm, squashfs-tools, a finished build with mkinitramfs.sh
# run (or a firmware .bin, see scripts/qemu-prepare.sh), and the QEMU kernel built with
# its modules installed in $KDIR/mods (scripts/qemu-prepare.sh kernel).
set -u
SRC=${ALTF_SRC:-$(cd "$(dirname "$0")/.." && pwd)}
BIN=$SRC/build/binaries/dns325
W=${ALTF_QEMU_DIR:-/srv/altf-qemu}
KDIR=${ALTF_QEMU_KERNEL:-/home/builder/src/linux-qemu}
KVER=$(cat $SRC/build/project_build_arm/dns325/.linux-version 2> /dev/null)

image() {
	mkdir -p $W/tftp
	cp $BIN/rootfs.arm.sqall.xz $W/base.sqfs
	# the extra image, with the modules of the qemu kernel
	rm -rf $W/extra
	unsquashfs -q -d $W/extra $BIN/rootfs.arm.sqimage.xz || return 1
	rm -rf $W/extra/usr/lib/modules/$KVER
	mkdir -p $W/extra/usr/lib/modules
	cp -a $KDIR/mods/lib/modules/$KVER $W/extra/usr/lib/modules/
	rm -f $W/extra/usr/lib/modules/$KVER/build $W/extra/usr/lib/modules/$KVER/source
	rm -f $W/tftp/sqimage-dns325
	mksquashfs $W/extra $W/tftp/sqimage-dns325 -comp xz -noappend -all-root > /dev/null
	rm -rf $W/extra
	ls -l $W/base.sqfs $W/tftp/sqimage-dns325
	for d in 1 2; do
		test -f $W/disk$d.img || truncate -s 2G $W/disk$d.img
	done
	# 64MB NOR flash for the settings (erased flash reads 0xff)
	test -f $W/flash.img || tr '\0' '\377' < /dev/zero | head -c 64M > $W/flash.img
}

start() {
	test -f $W/base.sqfs || image
	: > $W/serial.log
	# no -no-reboot: a restart (web UI, or a kernel panic) starts the box
	# again, as on a real one, instead of ending QEMU
	qemu-system-arm -M versatilepb -m 128 \
		-kernel $KDIR/arch/arm/boot/zImage \
		-dtb $KDIR/arch/arm/boot/dts/arm/versatile-pb.dtb \
		-initrd $W/base.sqfs \
		-append "console=ttyAMA0,115200 root=/dev/ram0 init=/init sysrq_always_enabled hung_task_timeout_secs=60 tftpargs=10.0.2.15:10.0.2.2:255.255.255.0" \
		-drive file=$W/flash.img,if=pflash,format=raw \
		-drive file=$W/disk1.img,if=scsi,format=raw \
		-drive file=$W/disk2.img,if=scsi,format=raw \
		-nic user,model=smc91c111,tftp=$W/tftp,hostfwd=tcp::8081-:80,hostfwd=tcp::2222-:22,hostfwd=tcp::4445-:445,hostfwd=tcp::2121-:21,hostfwd=tcp::8873-:873,hostfwd=tcp::2049-:2049,hostfwd=tcp::8200-:8200,hostfwd=tcp::9091-:9091 \
		-display none \
		-chardev socket,id=ser0,path=$W/serial.sock,server=on,wait=off,logfile=$W/serial.log \
		-serial chardev:ser0 -monitor unix:$W/monitor.sock,server,nowait \
		-pidfile $W/qemu.pid -daemonize
	echo "QEMU started (pid $(cat $W/qemu.pid)), serial log: $W/serial.log"
}

stop() {
	test -f $W/qemu.pid && kill $(cat $W/qemu.pid) 2>/dev/null
	rm -f $W/qemu.pid
}

# run a shell command on the serial console (root shell); prints its output
cmd() {
	local tag=END$$ n
	n=$(wc -l < $W/serial.log)
	printf '%s; echo %s $?\r' "$1" $tag | socat -t1 - UNIX-CONNECT:$W/serial.sock > /dev/null
	for i in $(seq 1 ${CMD_TIMEOUT:-60}); do
		if tail -n +$((n+1)) $W/serial.log | grep -qa "^$tag [0-9]"; then break; fi
		sleep 1
	done
	# stop at the result line "$tag <status>", not at a wrapped echo of the
	# command that happens to start with "$tag $?"
	tail -n +$((n+2)) $W/serial.log | tr -d '\r' | sed "/^$tag [0-9]/q"
}

case "${1:-}" in
	image) image ;;
	start) start ;;
	stop) stop; echo stopped ;;
	cmd) shift; cmd "$*" ;;
	*) echo "usage: $0 image|start|stop|cmd 'command'"; exit 1 ;;
esac

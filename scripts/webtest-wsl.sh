#!/bin/bash
# Try the Alt-F web interface on a PC (WSL/Linux), without a NAS.
#
# Copies the built ARM root filesystem plus customroot to a test directory and
# runs the firmware's own busybox httpd there in a chroot, executed through
# qemu-user (binfmt). Hardware-dependent values (fan, temperature, disks, LEDs)
# are fakes or empty; the kernel and the boot process are not tested.
#
#   sudo scripts/webtest-wsl.sh start [password]   fresh test copy, start on :8080
#   sudo scripts/webtest-wsl.sh stop
#   sudo scripts/webtest-wsl.sh status
#
# The test copy's web password is "test" unless one is given. Open
# http://localhost:8080 in the Windows browser (WSL forwards localhost).
#
# Needs: a finished or partial dns325 build, and qemu-user-static with
# binfmt-support (apt install qemu-user-static binfmt-support).
# Nothing in the source or build tree is changed.
set -u
SRC=${ALTF_SRC:-$(cd "$(dirname "$0")/.." && pwd)}
BUILT=$SRC/build/project_build_arm/dns325/root
R=${ALTF_WEBTEST_ROOT:-/srv/altf-web}
PORT=${ALTF_WEBTEST_PORT:-8080}
LOG=/var/log/altf-web.log

umount_all() {
	for m in $R/tmp $R/dev $R/sys $R/proc; do
		mountpoint -q $m && umount -l $m
	done
}

stop() {
	pkill -f "httpd -f -p $PORT" 2>/dev/null
	umount_all
}

start() {
	local pw=${1:-test}
	stop
	if ! test -x $BUILT/bin/busybox; then
		echo "No built root filesystem at $BUILT yet."
		exit 1
	fi
	if ! test -e /proc/sys/fs/binfmt_misc/qemu-arm; then
		echo "qemu-arm binfmt handler missing: apt install qemu-user-static binfmt-support"
		exit 1
	fi
	echo "Copying test root to $R ..."
	rm -rf $R
	mkdir -p $R
	cp -a $BUILT/. $R/
	cp -a --remove-destination $SRC/customroot/. $R/

	# --- test-only adjustments, none of this is in the firmware ---
	# the NAS writes its own LAN in place of "dummy" at boot
	sed -i 's|^A:dummy|A:0.0.0.0/0|' $R/etc/httpd.conf
	# login.cgi needs uuidgen (util-linux); stand in until that is built
	if ! test -x $R/usr/bin/uuidgen; then
		printf '#!/bin/sh\ncat /proc/sys/kernel/random/uuid\n' > $R/usr/bin/uuidgen
		chmod 755 $R/usr/bin/uuidgen
	fi
	# rc<service> shortcuts used by the Services pages; rcS creates them at boot,
	# which the test does not run
	ln -f $R/etc/init.d/rcall $R/sbin/rcall
	for i in $R/etc/init.d/S??*; do
		f=$(basename $i)
		ln -sf /usr/sbin/rcscript $R/sbin/rc${f#S??}
	done
	# web password of the test copy
	echo -n "$pw" > $R/etc/web-secret
	chmod 600 $R/etc/web-secret

	mkdir -p $R/proc $R/sys $R/dev $R/tmp
	mount -t proc proc $R/proc
	mount -t sysfs sys $R/sys
	mount --bind /dev $R/dev
	mount -t tmpfs tmpfs $R/tmp
	echo "DNS-320-Ax" > $R/tmp/board        # what rcS detects on a DNS-320 rev A
	mkdir -p $R/tmp/sys
	echo 40 > $R/tmp/sys/temp1_input        # no hardware: fake sensor values
	echo 2000 > $R/tmp/sys/fan1_input
	echo 127 > $R/tmp/sys/pwm1

	# clean environment, as inetd gives httpd on the NAS (no WSL/Windows PATH)
	env -i PATH=/bin:/sbin:/usr/bin:/usr/sbin HOME=/ TERM=linux \
		chroot $R /bin/busybox httpd -f -p $PORT -h /usr/www -c /etc/httpd.conf \
		> $LOG 2>&1 &
	sleep 1
	status
	echo "Web password of this test copy: $pw (httpd/CGI errors: $LOG)"
}

status() {
	if pgrep -f "httpd -f -p $PORT" > /dev/null; then
		echo "Alt-F web UI running: open http://localhost:$PORT"
	else
		echo "Alt-F web UI not running"
		tail -5 $LOG 2>/dev/null
	fi
}

case "${1:-}" in
	start) shift; start "$@" ;;
	stop) stop; echo stopped ;;
	status) status ;;
	*) echo "usage: $0 start [password]|stop|status"; exit 1 ;;
esac

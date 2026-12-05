#!/bin/bash
# Functional tests of a running Alt-F QEMU guest (scripts/qemu-boot-test.sh start),
# from the PC through QEMU's port forwards. Each test prints PASS/FAIL; the
# summary is at the end. Run as root on the WSL/Linux host.
#
#   scripts/qemu-svc-test.sh [test ...]     default: all tests, in order
#
# Tests: setup web pages services. 'setup' prepares the box (first-login wizard
# off, /dev/sdb formatted if blank, folders on it, test user, settings saved);
# the others rely on it.
#
# Uses the test password $PW (set on the first web login if the box has none).
set -u
H=127.0.0.1
WEB=http://$H:8081
PW=${ALTF_TEST_PW:-Test-Pass1}
Q="$(dirname "$0")/qemu-boot-test.sh"
OUT=/tmp/altf-test; mkdir -p $OUT
JAR=$OUT/cookies
pass=0; fail=0; failed=""

ok() { echo "PASS  $1"; pass=$((pass+1)); }
ko() { echo "FAIL  $1${2:+: $2}"; fail=$((fail+1)); failed="$failed\n  $1${2:+: $2}"; }
check() { local name=$1; shift; if "$@" > $OUT/last.log 2>&1; then ok "$name"; else ko "$name" "$(tail -2 $OUT/last.log | tr '\n' ' ' | cut -c1-150)"; fi; }
guest() { bash $Q cmd "$*" | sed '$d'; }	# run on the serial console, drop the END line

# --- web UI ------------------------------------------------------------------

web_login() {
	rm -f $JAR
	local page salt hash
	page=$(curl -s -c $JAR $WEB/cgi-bin/login.cgi)
	if echo "$page" | grep -q 'name="passwd_again"'; then
		# first login: sets the web, root, samba and rsync passwords
		curl -s -b $JAR -c $JAR -o /dev/null -w '%{http_code}' \
			--data-urlencode "passwd=$PW" --data-urlencode "passwd_again=$PW" \
			$WEB/cgi-bin/login_proc.cgi | grep -q 303 || return 1
	else
		salt=$(echo "$page" | sed -n 's/.*id=salt_id name=salt value="\([^"]*\)".*/\1/p')
		test -n "$salt" || return 1
		hash=$(printf '%s%s' "$PW" "$salt" | md5sum | cut -d' ' -f1)
		curl -s -b $JAR -c $JAR -o /dev/null --data "passwd=$hash&salt=$salt" \
			$WEB/cgi-bin/login_proc.cgi
	fi
	grep -q ALTFID $JAR
}

web_get() { curl -s -b $JAR -c $JAR --max-time 120 "$WEB/cgi-bin/$1"; }
web_post() { local p=$1; shift; curl -s -b $JAR -c $JAR --max-time 300 "$@" "$WEB/cgi-bin/$p"; }

web_status() { web_get status.cgi | grep -q 'Disks'; }
# status.cgi is public by design (decided 2026-12-02); test a protected page
web_badcookie() { curl -s -H 'Cookie: ALTFID=bogus' $WEB/cgi-bin/host.cgi | grep -q login.cgi; }
web_https() { guest 'wget -q --no-check-certificate -O /dev/null https://127.0.0.1/ && echo HTTPS-OK' | grep -q '^HTTPS-OK'; }

t_web() {
	check "web: http answers" curl -sf -o /dev/null $WEB/
	check "web: login (sets password on first boot)" web_login
	check "web: status page after login" web_status
	check "web: wrong cookie is refused" web_badcookie
	check "web: https (stunnel) answers" web_https
}

# every read-only page; *_proc.cgi change settings and are tested on their own
ERRS="not found|syntax error|unexpected|can't open|can't create|unknown operand|bad number|applet not found|invalid option|unrecognized option|Segmentation|Illegal instruction|Permission denied|parameter not set|not in a loop"
t_pages() {
	local n=0 bad=0 b code want
	for b in $(guest 'ls -1 /usr/www/cgi-bin | cat' | tr -d '\r' | grep '^[a-zA-Z0-9_-]*\.cgi$'); do
		case $b in *_proc.cgi|logout.cgi|login.cgi|reboot*|poweroff*|*_lib.cgi) continue;; esac
		# bookmark.cgi is an action, not a page: it saves the shortcut and redirects back (303)
		want=200; case $b in bookmark.cgi) want=303;; esac
		code=$(curl -s -b $JAR -o $OUT/$b.html -w "%{http_code}" --max-time 60 $WEB/cgi-bin/$b)
		n=$((n+1))
		if [ "$code" != $want ]; then ko "page $b" "HTTP $code"; bad=$((bad+1))
		elif [ $want != 200 ]; then :
		elif grep -q 'login.cgi?' $OUT/$b.html && ! grep -q '<form' $OUT/$b.html; then ko "page $b" "redirected to login"; bad=$((bad+1))
		elif grep -qaE "$ERRS" $OUT/$b.html; then ko "page $b" "$(grep -oaE ".{0,60}($ERRS).{0,40}" $OUT/$b.html | head -1)"; bad=$((bad+1))
		fi
	done
	[ $bad = 0 ] && ok "web: all $n pages load without errors"
	echo "      ($n pages requested, $bad with problems)"
}

# --- network services (hard timeouts: a hang is a failure, not a wait) -------
T="timeout 60"
SSHO="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=20 -o LogLevel=ERROR"
U=${ALTF_TEST_USER:-alice}; UPW=${ALTF_TEST_USER_PW:-Alice-Pass1}

ssh_cmd() { $T sshpass -p "$PW" ssh $SSHO -p 2222 root@$H 'uname -r; echo SSH-OK' | grep -q SSH-OK; }
sftp_put() {
	echo "sftp test $$" > $OUT/sftp.txt
	$T sshpass -p "$PW" sftp $SSHO -P 2222 root@$H <<-EOF > /dev/null
		put $OUT/sftp.txt /tmp/sftp.txt
		get /tmp/sftp.txt $OUT/sftp.back
	EOF
	cmp -s $OUT/sftp.txt $OUT/sftp.back
}
smb_list() { $T smbclient -L //$H -p 4445 -U "$U%$UPW" -m SMB3 2>&1 | grep -q 'Public (Read Write)'; }
smb_rw() {
	head -c 1000000 /dev/urandom > $OUT/smb.bin
	timeout 200 smbclient -t 150 "//$H/Public (Read Write)" -p 4445 -U "$U%$UPW" -m SMB3 \
		-c "put $OUT/smb.bin smb.bin; get smb.bin $OUT/smb.back; del smb.bin" > /dev/null 2>&1
	cmp -s $OUT/smb.bin $OUT/smb.back
}
smb_ro() { ! $T smbclient "//$H/Public (Read Only)" -p 4445 -U "$U%$UPW" -m SMB3 -c "put $OUT/smb.bin x.bin" 2>&1 | grep -q 'putting file'; }
smb_badpw() { ! $T smbclient -L //$H -p 4445 -U "$U%wrong" -m SMB3 > /dev/null 2>&1; }
smb_smb1() { ! $T smbclient -L //$H -p 4445 -U "$U%$UPW" -m NT1 > /dev/null 2>&1; }
# login (and TLS) over the port forward; the data connection can't cross QEMU's
# NAT, so transfers are tested from inside the guest
ftp_login() { $T lftp -u "$U,$UPW" -p 2121 -e "set ssl:verify-certificate no; set net:max-retries 1; set net:timeout 15; quote PWD; bye" $H 2>&1 | grep -q '257 '; }
ftp_rw() {
	guest "echo ftp-test > /tmp/ftp.txt; curl -s -k --ssl -T /tmp/ftp.txt 'ftp://$U:$UPW@127.0.0.1/ftp.txt' && curl -s -k --ssl 'ftp://$U:$UPW@127.0.0.1/ftp.txt' -o /tmp/ftp.back && cmp /tmp/ftp.txt /tmp/ftp.back && echo FTP-OK" | grep -q '^FTP-OK'
}
rsync_list() { RSYNC_PASSWORD="$PW" $T rsync --port=8873 rsync://root@$H/ 2>&1 | grep -qv 'error'; }

t_setup() {
	# The first-login wizard (host, time, disks, users, packages, save) is not driven
	# here: the emulated box has two plain ext4 disks (no RAID). The setup the tests
	# need is done directly: the Users and Public folders on sdb, the test user,
	# and the settings saved to flash, so the box is no longer in first-boot state.
	check "setup: web login" web_login
	check "setup: first-login wizard off" setup_wizard_off
	check "setup: filesystem on sdb mounted" setup_disk
	check "setup: Users and Public folders on sdb" setup_dirs
	check "setup: test user $U" setup_user
	check "setup: settings saved to flash" setup_save
}
# The success marker is written SETUP-"OK" in the guest commands: the serial
# console echoes a command, wrapped, and the echo must not look like the result.
# while /tmp/firstboot exists every page redirects (303) to the wizard. Retried:
# the first command sent to a freshly booted serial console can be lost.
setup_wizard_off() {
	local i
	for i in 1 2 3; do
		guest 'rm -f /tmp/firstboot; test ! -e /tmp/firstboot && echo SETUP-"OK"' | grep -q '^SETUP-OK' && return 0
		sleep 5
	done
	return 1
}
# a new emulator folder has blank disks: format sdb only if blkid finds nothing
# on it, and mount it where the box mounts its disks ("-t ext4" loads the
# module, which a plain mount does not on a box that never mounted ext4)
setup_disk() {
	CMD_TIMEOUT=300 guest 'grep -q "^/dev/sdb " /proc/mounts || { test -n "$(blkid /dev/sdb)" || mke2fs -q -m 0 -T ext4 /dev/sdb; mkdir -p /mnt/sdb && mount -t ext4 /dev/sdb /mnt/sdb; }; grep -q "^/dev/sdb /mnt/sdb " /proc/mounts && echo SETUP-"OK"' | grep -q '^SETUP-OK'
}
setup_dirs() {
	web_post newuser_proc.cgi -H "Referer: $WEB/cgi-bin/newuser.cgi" --data "create_dir=CreateDir&part=sdb" > /dev/null
	guest 'test -d /mnt/sdb/Public/RW && test -d /mnt/sdb/Users && echo SETUP-"OK"' | grep -q '^SETUP-OK'
}
setup_user() {
	web_post newuser_proc.cgi -H "Referer: $WEB/cgi-bin/newuser.cgi" --data "submit=Submit&uname=$U&nick=$U&pass=$UPW&passa=$UPW&uid=1000&gid=100" > /dev/null
	guest "id $U && test -d /mnt/sdb/Users/$U && echo SETUP-\"OK\"" | grep -q '^SETUP-OK'
}
setup_save() {
	web_post settings_proc.cgi --data "action=SaveSettings" > /dev/null
	guest 'test -n "$(loadsave_settings -ls)" && echo SETUP-"OK"' | grep -q '^SETUP-OK'
}

t_services() {
	# these services are off by default
	guest 'for s in dropbear vsftpd rsyncd; do rc$s status > /dev/null || rc$s start; done' > /dev/null
	check "ssh: root login (dropbear)" ssh_cmd
	check "sftp: upload + download" sftp_put
	check "smb: list shares (SMB3)" smb_list
	check "smb: 1MB write/read/delete on RW share" smb_rw
	check "smb: write to RO share is refused" smb_ro
	check "smb: wrong password refused" smb_badpw
	check "smb: SMB1 refused" smb_smb1
	check "ftp: login over TLS (vsftpd)" ftp_login
	check "ftp: upload + download (in guest)" ftp_rw
	check "rsync: daemon lists modules" rsync_list
}

main() {
	local tests=${*:-setup web pages services}
	for t in $tests; do echo "=== $t"; t_$t; done
	echo; echo "passed: $pass, failed: $fail"
	[ $fail -gt 0 ] && echo -e "failed:$failed"
	return 0
}
main "$@"

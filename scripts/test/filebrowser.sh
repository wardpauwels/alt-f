#!/bin/bash
# Tests of the file browser (Disk > Folders page, issue #95) on a PC, without a NAS.
#
# Runs the firmware's own CGI scripts (files_proc.cgi, dir_proc.cgi, browse_dir.cgi
# helpers) and trash_purge.sh with the busybox applets they call replaced by
# small shims, against a bind-mounted test disk. Run as root on Linux or WSL:
#
#   sudo scripts/test/filebrowser.sh
#
# Changes only $T (default /root/altftest-fb) and /mnt/altftest, which are removed
# and recreated on each run. Prints PASS/FAIL per check; exit status 1 on failure.
set -u
SRC=${ALTF_SRC:-$(cd "$(dirname "$0")/../.." && pwd)}/customroot
T=${ALTF_TEST_DIR:-/root/altftest-fb}
DISK=/mnt/altftest
SHIM=$T/shim
FAIL=0
PASS=0

umount $DISK 2> /dev/null
rm -rf $T
mkdir -p $T/cgi $T/disk $SHIM
cp -r $SRC/usr/www/cgi-bin/. $T/cgi/
cp $SRC/usr/sbin/trash_purge.sh $T/trash_purge.sh
cp $SRC/etc/misc.conf $T/misc.conf
sed -i "s|^CONF_MISC=.*|CONF_MISC=$T/misc.conf|" $T/cgi/common.sh
sed -i "s|/usr/www/cgi-bin/common.sh|$T/cgi/common.sh|" $T/trash_purge.sh

# shims for the busybox applets the scripts call
cat > $SHIM/hexdump <<'SHIM_EOF'
#!/bin/sh
od -An -v -tx1 | awk '{for(i=1;i<=NF;i++) printf "-%s", toupper($i)}'
SHIM_EOF
cat > $SHIM/httpd <<'SHIM_EOF'
#!/bin/bash
# busybox "httpd -d": percent-decode the argument
v=$(printf '%s' "$2" | sed 's/+/ /g; s/%/\\x/g')
printf '%b' "$v"
SHIM_EOF
cat > $SHIM/dos2unix <<'SHIM_EOF'
#!/bin/sh
tr -d '\r'
SHIM_EOF
cat > $SHIM/crontab <<SHIM_EOF
#!/bin/sh
if test "\$1" = "-l"; then cat $T/crontab.txt 2>/dev/null || { echo "no crontab" >&2; exit 1; }; else cp "\$1" $T/crontab.txt; fi
SHIM_EOF
cat > $SHIM/rccron <<'SHIM_EOF'
#!/bin/sh
exit 0
SHIM_EOF
chmod +x $SHIM/*
export PATH=$SHIM:$PATH:.

mkdir -p $DISK
mountpoint -q $DISK || mount --bind $T/disk $DISK || { echo "cannot bind-mount $DISK"; exit 1; }

echo tok > /tmp/cookie
export T

check() { # $1=description, $2=exit status of the check
	if test "$2" = 0; then echo "PASS: $1"; PASS=$((PASS+1)); else echo "FAIL: $1"; FAIL=$((FAIL+1)); fi
}

# a test disk with a folder, a folder with a space, a file, and two links
mkdir -p $T/disk/a/sub "$T/disk/my dir"
echo hello > $T/disk/a/f1.txt
echo x > "$T/disk/my dir/x y.txt"
ln -s /etc $T/disk/a/out
ln -s sub $T/disk/a/inlink

# run a CGI as the browser would: $1=script, $2=query string, $3=body, $4=method
run_cgi() {
	(cd $T/cgi && HTTP_COOKIE="ALTFID=tok" REQUEST_METHOD=${4:-POST} QUERY_STRING="$2" \
		CONTENT_LENGTH=$(printf '%s' "$3" | wc -c) CONTENT_TYPE="${CT:-application/x-www-form-urlencoded}" \
		PATH=$PATH bash $1 < <(printf '%s' "$3"))
}
enc() { (. $T/cgi/common.sh; url_encode "$1"); }

echo "== path checks"
. $T/cgi/common.sh
{
 fb_disk /mnt/altftest/a > /dev/null; check "fb_disk accepts a folder on a mounted disk" $?
 fb_disk /mnt/altftest/../x > /dev/null 2>&1; test $? != 0; check "fb_disk rejects .." $?
 fb_disk /etc > /dev/null 2>&1; test $? != 0; check "fb_disk rejects /etc" $?
 fb_disk /mnt/nodisk/x > /dev/null 2>&1; test $? != 0; check "fb_disk rejects an unmounted disk" $?
 fb_canon /mnt/altftest/a/out dir > /dev/null 2>&1; test $? != 0; check "fb_canon refuses a folder link out of the disk" $?
 c=$(fb_canon /mnt/altftest/a/inlink dir); test "$c" = /mnt/altftest/a/sub; check "fb_canon accepts a folder link inside the disk" $?
 c=$(fb_canon /mnt/altftest/a/out item); test "$c" = /mnt/altftest/a/out; check "fb_canon keeps an item link as itself" $?
}

echo "== delete to trash, restore, empty"
out=$(run_cgi files_proc.cgi "" "op=delete&dir=$(enc /mnt/altftest/a)&path=$(enc /mnt/altftest/a/f1.txt)")
echo "$out" | grep -q "Location: /cgi-bin/browse_dir.cgi?browse="; check "delete redirects to the folders page" $?
test ! -e $T/disk/a/f1.txt; check "deleted file is gone from its folder" $?
id=$(ls $T/disk/.altf-trash 2>/dev/null | head -1)
test -n "$id" && grep -qx /mnt/altftest/a/f1.txt $T/disk/.altf-trash/$id/from; check "trash item records its original path" $?
run_cgi files_proc.cgi "" "op=delete&dir=$(enc /mnt/altftest/a)&path=$(enc /mnt/altftest/a/out)" > /dev/null
test -L $T/disk/.altf-trash/$(ls $T/disk/.altf-trash | sort | tail -1)/data; check "a symlink is trashed as a link" $?
test -d /etc; check "the link target /etc is untouched" $?
out=$(run_cgi files_proc.cgi "" "op=delete&dir=$(enc /mnt/altftest/a)&path=$(enc /mnt/altftest/a/../../x)")
echo "$out" | grep -q "invalid component"; check "delete refuses a .. path" $?
out=$(run_cgi files_proc.cgi "" "op=delete&dir=$(enc /mnt/altftest)&path=$(enc /mnt/altftest)")
echo "$out" | grep -q "root of a disk"; check "delete refuses a disk root" $?
trashid=$(ls $T/disk/.altf-trash | sort | head -1)
out=$(run_cgi files_proc.cgi "" "op=restore&dir=$(enc /mnt/altftest/a)&id=$trashid")
test -f $T/disk/a/f1.txt; check "restore puts the file back" $?
test ! -e $T/disk/.altf-trash/$trashid; check "restore removes the trash item" $?
out=$(run_cgi files_proc.cgi "" "op=restore&dir=$(enc /mnt/altftest/a)&id=../../etc")
echo "$out" | grep -q "Invalid trash item"; check "restore refuses a crafted id" $?
run_cgi files_proc.cgi "" "op=delete&dir=$(enc /mnt/altftest/a)&path=$(enc /mnt/altftest/a/f1.txt)" > /dev/null
run_cgi files_proc.cgi "" "op=empty&dir=$(enc /mnt/altftest/a)" > /dev/null
test ! -e $T/disk/.altf-trash; check "empty removes the trash" $?

echo "== folder delete on the Folders page"
mkdir -p $T/disk/a/gone/inner && echo x > $T/disk/a/gone/inner/f
out=$(cd $T/cgi && HTTP_COOKIE="ALTFID=tok" REQUEST_METHOD=POST QUERY_STRING="" CONTENT_LENGTH=10 \
	PATH=$PATH bash dir_proc.cgi < <(printf '%s' "DeleteDir=Delete&newdir=%2Fmnt%2Faltftest%2Fa%2Fgone"))
test ! -d $T/disk/a/gone; check "folder delete takes the folder off its place" $?
grep -qx /mnt/altftest/a/gone $T/disk/.altf-trash/*/from 2> /dev/null; check "the folder is recorded in the trash" $?
test -f $T/disk/.altf-trash/*/data/inner/f; check "its files are in the trash" $?
echo "$out" | grep -q "window.location.assign"; check "the page redirects back to the folders page" $?
run_cgi files_proc.cgi "" "op=empty&dir=$(enc /mnt/altftest/a)" > /dev/null

echo "== retention and cron"
run_cgi files_proc.cgi "" "op=retention&days=7&dir=$(enc /mnt/altftest/a)" > /dev/null
grep -qx "FB_TRASH_DAYS=7" $T/misc.conf; check "retention 7 days saved in misc.conf" $?
test "$(grep -c '^FB_TRASH_DAYS=' $T/misc.conf)" = 1; check "retention line is not duplicated" $?
run_cgi files_proc.cgi "" "op=retention&days=7&dir=$(enc /mnt/altftest/a)" > /dev/null
grep -q trash_purge.sh $T/crontab.txt; check "daily purge is in the crontab" $?
test "$(grep -c trash_purge.sh $T/crontab.txt)" = 1; check "the crontab line is not duplicated" $?

echo "== purge"
mkdir -p $T/disk/.altf-trash/1000-1/data $T/disk/.altf-trash/$(date +%s)-9/data
echo /mnt/altftest/old > $T/disk/.altf-trash/1000-1/from
echo /mnt/altftest/new > $T/disk/.altf-trash/$(date +%s)-9/from
sed -i 's/^FB_TRASH_DAYS=.*/FB_TRASH_DAYS=30/' $T/misc.conf
sh $T/trash_purge.sh
test ! -e $T/disk/.altf-trash/1000-1; check "purge removes an item older than 30 days" $?
test -d $T/disk/.altf-trash/$(ls $T/disk/.altf-trash | sort | tail -1); check "purge keeps a new item" $?
sed -i 's/^FB_TRASH_DAYS=.*/FB_TRASH_DAYS=0/' $T/misc.conf
mkdir -p $T/disk/.altf-trash/1000-2/data; echo /x > $T/disk/.altf-trash/1000-2/from
sh $T/trash_purge.sh
test -d $T/disk/.altf-trash/1000-2; check "retention 0 (never) keeps old items" $?
rm -rf $T/disk/.altf-trash

echo "== upload"
CT="multipart/form-data; boundary=XYZ"
body=$(printf -- '--XYZ\r\nContent-Disposition: form-data; name="upfile"; filename="x.txt"\r\nContent-Type: application/octet-stream\r\n\r\nHELLO\r\n--XYZ--\r\n')
run_cgi files_proc.cgi "op=upload&dir=$(enc /mnt/altftest/a)&name=new.txt" "$body" > /dev/null
grep -qx HELLO $T/disk/a/new.txt; check "upload stores the file in the folder" $?
out=$(run_cgi files_proc.cgi "op=upload&dir=$(enc /mnt/altftest/a)&name=new.txt" "$body")
echo "$out" | grep -q "already exists"; check "upload does not overwrite" $?
run_cgi files_proc.cgi "op=upload&dir=$(enc /mnt/altftest/a)&name=..%2Fevil" "$body" > /dev/null
test ! -e $T/disk/evil; check "upload refuses a name with a slash, nothing escapes" $?
out=$(cd $T/cgi && HTTP_COOKIE="ALTFID=tok" REQUEST_METHOD=POST QUERY_STRING="op=upload&dir=$(enc /mnt/altftest/a)&name=big" \
	CONTENT_LENGTH=209715200 CONTENT_TYPE="$CT" PATH=$PATH bash files_proc.cgi < <(printf '%s' "$body"))
echo "$out" | grep -q "larger than 100 MB"; check "upload refuses a file over 100 MB" $?

echo "== page helpers (browse_dir.cgi)"
sed -n '/^# \$1=bytes/,/^\. common\.sh/p' $SRC/usr/www/cgi-bin/browse_dir.cgi | sed '$d' > $T/helpers.sh
(cd $T/cgi && . ./common.sh && . $T/helpers.sh && files_table /mnt/altftest/a && search_table /mnt/altftest new && trash_table /mnt/altftest) > $T/page.html 2>&1
grep -q "Upload a file here" $T/page.html; check "files table has the upload form" $?
grep -q "new&#x2e;txt" $T/page.html; check "search finds new.txt" $?
if grep -qi "syntax error\|not found" $T/page.html; then check "page helpers run without errors" 1; else check "page helpers run without errors" 0; fi

echo
echo "passed: $PASS  failed: $FAIL"
test $FAIL = 0

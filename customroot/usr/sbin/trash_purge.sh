#!/bin/sh

# Removes the items of the file browser trash (files.cgi) older than the
# retention period, FB_TRASH_DAYS in /etc/misc.conf. 0 keeps them until they
# are emptied by hand. Run daily by cron.

. /usr/www/cgi-bin/common.sh

days=${FB_TRASH_DAYS:-30}
if ! isint "$days" || test "$days" -eq 0; then exit 0; fi

now=$(date +%s)
limit=$((days * 86400))

for t in /mnt/*/$FB_TRASH; do
	if ! test -d "$t" -a ! -L "$t"; then continue; fi
	for item in "$t"/*; do
		if ! test -d "$item"; then continue; fi
		ts=${item##*/}
		ts=${ts%%-*}
		if ! isint "$ts"; then continue; fi
		if test $((now - ts)) -ge $limit; then
			rm -rf "$item"
		fi
	done
done

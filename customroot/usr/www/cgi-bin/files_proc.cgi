#!/bin/sh

# Actions of the file browser (browse_dir.cgi): delete to the trash, restore, empty
# the trash, set the retention period and upload. Every path goes through
# fb_disk and fb_canon of common.sh.

. common.sh
check_cookie

# the upload is kept in RAM (/tmp) until it is moved to the disk
FB_MAX_UPLOAD=$((100 * 1024 * 1024))

# an upload sends the file in the body, so its parameters are in the query
# and the body is left to upload_file
case "$QUERY_STRING" in
	*op=upload*) parse_qstring ;;
	*) read_args ;;
esac

# $1=folder to show in the file browser
goto_folder() {
	gotopage "/cgi-bin/browse_dir.cgi?browse=$(url_encode "$1")"
}

# $1=folder of the disk whose trash is shown
goto_trash() {
	gotopage "/cgi-bin/browse_dir.cgi?view=trash&browse=$(url_encode "$1")"
}

cdir=$(httpd -d "$dir")

case "$op" in
delete)
	path=$(httpd -d "$path")
	c=$(fb_canon "$path" item) || msg "$c"
	top=$(fb_disk "$c")
	if test "$c" = "$top"; then
		msg "The root of a disk can't be deleted, delete its contents instead."
	fi
	if fb_in_trash "$c"; then
		msg "Items in the trash can't be deleted, use Empty trash."
	fi
	if test "$c" = "$(realpath /Alt-F 2> /dev/null)"; then
		msg "The Alt-F folder should not be manipulated."
	fi

	tdir="$top/$FB_TRASH/$(date +%s)-$$"
	if ! res=$(mkdir -p "$tdir" 2>&1); then
		msg "Can't move to the trash:\n\n $res"
	fi
	if ! res=$(mv "$c" "$tdir/data" 2>&1); then
		rm -rf "$tdir"
		msg "Deleting failed:\n\n $res"
	fi
	echo "$c" > "$tdir/from"
	goto_folder "$(dirname "$c")"
	;;

restore)
	top=$(fb_disk "$cdir") || msg "$top"
	id=$(httpd -d "$id")
	case "$id" in
		""|-*|*[!0-9-]*) msg "Invalid trash item." ;;
	esac
	tdir="$top/$FB_TRASH/$id"
	if ! test -d "$tdir" -a ! -L "$tdir" -a -f "$tdir/from"; then
		msg "The trash item does not exist any more."
	fi
	from=$(cat "$tdir/from")
	case "$from" in
		"$top"/*) ;;
		*) msg "The original location is not on this disk." ;;
	esac
	case "$from/" in
		*/./*|*/../*|*//*) msg "The original location is invalid." ;;
	esac
	if test -e "$from" -o -L "$from"; then
		msg "Can't restore, \"$from\" already exists.\nRename or delete it first."
	fi
	if ! test -d "$(dirname "$from")"; then
		msg "Can't restore, folder \"$(dirname "$from")\" no longer exists."
	fi
	if ! res=$(mv "$tdir/data" "$from" 2>&1); then
		msg "Restoring failed:\n\n $res"
	fi
	rm -rf "$tdir"
	goto_trash "$cdir"
	;;

empty)
	top=$(fb_disk "$cdir") || msg "$top"
	if ! res=$(rm -rf "$top/$FB_TRASH" 2>&1); then
		msg "Emptying the trash failed:\n\n $res"
	fi
	goto_trash "$cdir"
	;;

retention)
	days=$(httpd -d "$days")
	if ! isint "$days"; then
		msg "Invalid retention period."
	fi
	sed -i '/^FB_TRASH_DAYS=/d' $CONF_MISC
	echo "FB_TRASH_DAYS=$days" >> $CONF_MISC
	fb_cron_install
	goto_trash "$cdir"
	;;

upload)
	c=$(fb_canon "$cdir" dir) || msg "$c"
	if fb_in_trash "$c"; then
		msg "Files can't be uploaded to the trash."
	fi
	upname=$(httpd -d "$name")
	case "$upname" in
		""|.|..|*/*) msg "Invalid file name." ;;
	esac
	if test "${CONTENT_LENGTH:-0}" -gt "$FB_MAX_UPLOAD"; then
		cat > /dev/null # discard transfer
		msg "The file is larger than 100 MB, the upload limit."
	fi

	upout=$(upload_file)
	if ! echo "$upout" | grep -q "^ *upfile="; then
		msg "Upload failed:\n\n $upout"
	fi
	eval "$upout"
	if ! test -s "$upfile"; then
		rm -f "$upfile"
		msg "No file was received, or it is empty."
	fi

	target="$c/$upname"
	if test -e "$target" -o -L "$target"; then
		rm -f "$upfile"
		msg "Upload failed, \"$upname\" already exists in this folder."
	fi

	top=$(fb_disk "$c")
	need=$(( $(stat -c %s "$upfile") / 1048576 + 1 ))
	free=$(df -Pm "$top" | awk 'NR==2{print $4}')
	if test "$need" -gt "${free:-0}"; then
		rm -f "$upfile"
		msg "Not enough free space: $need MB needed, $free MB available."
	fi

	if ! res=$(mv "$upfile" "$target" 2>&1); then
		rm -f "$upfile" "$target"
		msg "Upload failed:\n\n $res"
	fi
	# upload_file runs with umask 077: the file gets the usual mode
	chmod 644 "$target"
	goto_folder "$c"
	;;

*)
	msg "Unknown file browser action."
	;;
esac

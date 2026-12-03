#!/bin/sh

. common.sh
check_cookie
write_header "About Alt-F"

read -r ver < /etc/Alt-F
read -r board < /tmp/board
bbver=$(busybox 2>&1 | sed -n '1s/^BusyBox v\([^ ]*\).*/\1/p')
sslver=$(openssl version 2>/dev/null | cut -d" " -f2)
dbver=$(dropbear -V 2>&1 | sed -n '1s/.*v\([0-9.]*\).*/\1/p')
smbver=$(smbd -V 2>/dev/null | sed -n '1s/^Version //p')

# file contents as html text: the GPL has <...> placeholders
html_text() {
	sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' "$1"
}

cat<<-EOF
	<fieldset><legend>Alt-F $ver</legend>
	<p>Alt-F is a <a href="https://en.wikipedia.org/wiki/Free_software" target=_blank>free</a>
	and open source alternative firmware for the D-Link DNS-320 (rev A and B),
	DNS-320L, DNS-325 and DNR-322L NAS.</p>
	<p>Alt-F 2.0 is maintained by Ward Pauwels on
	<a href="https://github.com/wardpauwels/alt-f" target=_blank>GitHub</a>.</p>
	<table>
	<tr><td><strong>Model</strong></td><td>$board</td></tr>
	<tr><td><strong>Firmware</strong></td><td>Alt-F $ver</td></tr>
	<tr><td><strong>Linux kernel</strong></td><td>$(uname -r)</td></tr>
	<tr><td><strong>BusyBox</strong></td><td>${bbver:-?}</td></tr>
	<tr><td><strong>OpenSSL</strong></td><td>${sslver:-?}</td></tr>
	<tr><td><strong>Dropbear SSH</strong></td><td>${dbver:-?}</td></tr>
	<tr><td><strong>Samba</strong></td><td>${smbver:-?}</td></tr>
	</table>
	</fieldset>

	<fieldset><legend>Links</legend>
	<a href="https://sourceforge.net/projects/alt-f/" target=_blank>Project site</a><br>
	<a href="https://groups.google.com/g/alt-f" target=_blank>Support forum</a><br>
	<a href="https://sourceforge.net/p/alt-f/wiki/" target=_blank>Wiki</a><br>
	<a href="https://github.com/wardpauwels/alt-f" target=_blank>Source code (GitHub)</a><br>
	<a href="https://sourceforge.net/p/alt-f/code/" target=_blank>Source code (SourceForge, older releases)</a>
	</fieldset>

	<fieldset><legend>Copyright and License</legend>
	<pre>$(html_text /LICENSE)</pre>
	<details><summary>GNU General Public License, version 2 (full text)</summary>
	<pre>$(html_text /COPYING)</pre>
	</details>
	</fieldset>
	</body></html>
EOF

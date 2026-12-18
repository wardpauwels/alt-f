#!/bin/sh

. common.sh
check_cookie
read_args

DNSMASQ_F=/etc/dnsmasq.conf
DNSMASQ_R=/etc/dnsmasq-resolv
FLG_MSG="#!# in use by dnsmasq, don't change"

CONFH=/etc/hosts
CONFR=/etc/resolv.conf
CONFINT=/etc/network/interfaces
CONF_MODPROBE=/etc/modprobe.conf
CONF_MOD=/etc/modules

for i in hostip netmask gateway ns1 ns2; do
	arg="$(eval echo \$$i)"
	if test -n "$arg"; then
		arg=$(trimspaces $(httpd -d "$arg"))
		eval $(echo "$i=\"$arg\"")

		if ! checkip "$arg"; then
			msg "$i $arg must be an IP in the form x.x.x.x where x is a number between 0 and 255."
		fi
	fi
done

case "$iptype" in
	static)
		if test -z "$hostip" || test -z "$netmask"; then
			msg "A static IP address and netmask are required."
		fi
		if ! network=$(ipcalc -bn "$hostip" "$netmask"); then
			msg "Invalid static IP address or netmask."
		fi
		eval "$network"
		if ! ip -4 addr show dev eth0 | awk -v ip="$hostip" '
			$1 == "inet" {split($2, address, "/"); if (address[1] == ip) found=1}
			END {exit !found}'; then
			if ! arping -D -I eth0 -w 2 "$hostip" >& /dev/null; then
				msg "The IP $hostip is already in use or could not be checked."
			fi
		fi
		;;
	dhcp) ;;
	*) msg "Select DHCP or a static IP address." ;;
esac

domain=$(trimspaces $(httpd -d "$domain"))
hostname=$(trimspaces $(httpd -d "$hostname"))

if test -z "$mtu"; then mtu=1500; fi
if test -z "$hostname"; then hostname=$(cat /tmp/board); fi
if test -z "$domain"; then domain="localnet"; fi
#if test -z "$ns1"; then ns1=$gateway; fi

if ! $(checkname "$hostname"); then
	msg "The host name can only have letters, digits, hyphens, no spaces, and must begin with a letter."
fi

if ! test "$mtu" -ge 68 2>/dev/null || ! test "$mtu" -le 9000 2>/dev/null; then
	msg "Frame size must be between 68 and 9000 bytes."
fi
case "$domain" in
	*[!a-zA-Z0-9.-]*) msg "Invalid domain name." ;;
esac

# Stage interface settings for boot. Cycling eth0 inside a CGI can cut off
# the request before the new address can be configured.
new_interfaces=$(mktemp /etc/network/interfaces.XXXXXX) || msg "Cannot stage network settings."
if ! {
	printf 'auto lo\niface lo inet loopback\n\nauto eth0\niface eth0 inet %s\n' "$iptype"
	printf '\tmtu %s\n' "$mtu"
	if test "$iptype" = "static"; then
		printf '\taddress %s\n\tnetmask %s\n\tbroadcast %s\n' "$hostip" "$netmask" "$BROADCAST"
		if test -n "$gateway"; then printf '\tgateway %s\n' "$gateway"; fi
	else
		printf '\thostname %s\n' "$hostname"
	fi
} > "$new_interfaces"; then
	rm -f "$new_interfaces"
	msg "Cannot write network settings."
fi

# Compare eth0 settings, ignoring comments, indentation and an old DHCP
# address hint. Preserve the running network for DNS-only edits.
interface_options() {
	awk '
		$1 == "iface" { eth = ($2 == "eth0" && $3 == "inet"); if (eth) { method=$4; print "method", method } }
		eth && $1 ~ /^(mtu|hostname|netmask|gateway|address)$/ &&
			!(method == "dhcp" && $1 == "address") && NF >= 2 { print $1, $2 }
	' "$1" | sort
}

if test "$(interface_options "$CONFINT")" != "$(interface_options "$new_interfaces")"; then
	if ! chmod 644 "$new_interfaces" || ! mv -f "$new_interfaces" "$CONFINT"; then
		rm -f "$new_interfaces"
		msg "Cannot install network settings."
	fi
	touch /tmp/host-network-pending
else
	rm -f "$new_interfaces"
fi

if test -f $CONF_MODPROBE; then
	sed -i '/^blacklist.*ipv6/d' $CONF_MODPROBE
fi

if test -f "$CONF_MOD"; then
	sed -i '/^ipv6/d' $CONF_MOD
fi

if test -z "$ipv6"; then
	echo "blacklist ipv6" >> $CONF_MODPROBE
	sed -i '/::/d' $CONFH
else
	echo "ipv6" >> $CONF_MOD
	modprobe ipv6 >& /dev/null
	if ! grep -q ipv6-localhost $CONFH; then
	cat<<-EOF >> $CONFH
		::1	localhost ipv6-localhost ipv6-loopback
		fe00::0	ipv6-localnet
		ff00::0	ipv6-mcastprefix
		ff02::1	ipv6-allnodes
		ff02::2	ipv6-allrouters
		ff02::3	ipv6-allhosts
	EOF
	fi
fi

echo $hostname > /etc/hostname
hostname -F /etc/hostname

# Remove the previous host mapping.
sed -i "/^[^#].*$oldname$/d" $CONFH
sed -i "/^$oldip[ \t]/d" $CONFH
# Keep the live IPv4 address in hosts until the next boot.
echo "$oldip $hostname.$domain $hostname" >> $CONFH

if test -n "$dnsmasq_flg"; then
	cat<<-EOF > $CONFR
		$FLG_MSG
		search $domain
		nameserver 127.0.0.1
	EOF
	if test -n "$ns1"; then echo "nameserver $ns1" >> $CONFR; fi
	if test -n "$ns2"; then echo "nameserver $ns2" >> $CONFR; fi
	test -f $DNSMASQ_R && echo "search $domain" > $DNSMASQ_R
	test -f $DNSMASQ_R && test -n "$ns1" && echo "nameserver $ns1" >> $DNSMASQ_R
	test -f $DNSMASQ_R && test -n "$ns2" && echo "nameserver $ns2" >> $DNSMASQ_R
else
	if test "$iptype" = "static"; then
		echo "search $domain" > $CONFR
		if test -n "$ns1"; then echo "nameserver $ns1" >> $CONFR; fi
		if test -n "$ns2"; then echo "nameserver $ns2" >> $CONFR; fi
	else
		echo "search $domain" > $CONFR-
		for i in $ns1 $ns2; do
			if grep -q "$i #!# DHCP" $CONFR; then
				echo "nameserver $i #!# DHCP" >> $CONFR-
			else
				echo "nameserver $i" >> $CONFR-
			fi
		done
		mv $CONFR- $CONFR
	fi
fi

if test "$iptype" = "static" && test -f "$DNSMASQ_F"; then
	sed -i '/^domain=/d' "$DNSMASQ_F"
	echo "domain=$domain" >> "$DNSMASQ_F"
fi

# Reload the resolver while Ethernet and SMB remain available.
if rcdnsmasq status >& /dev/null; then
	rcdnsmasq reload >& /dev/null
fi

if test "$hostname" != "$oldname"; then
	rm -f /etc/ssl/certs/server.*
	rcsslcert start >& /dev/null
fi

if test -f /tmp/host-network-pending; then
	firstboot
	html_header "Host settings updated"
	echo '<p>DNS changes apply immediately. IPv4 interface settings take effect after a restart.</p>'
	if test "$iptype" = "static"; then
		echo "<p>Open the web interface at $hostip after the restart.</p>"
	else
		echo '<p>Check your DHCP server for the NAS address after the restart.</p>'
	fi
	echo '<p><a href="/cgi-bin/settings.cgi">Save Settings</a> before restarting.</p>'
	echo '<p><a href="/cgi-bin/host.cgi">Return to Host Setup</a></p></body></html>'
else
	gotopage /cgi-bin/host.cgi
fi

#!/bin/bash
# Quick checks that need no build, run on every push (.github/workflows/check.yml).

cd "$(dirname "$0")/../.." || exit 1
st=0
fail() { echo "FAIL: $*"; st=1; }

# shell syntax of the firmware's scripts and of the build scripts. The
# firmware's /bin/sh is busybox ash, so use that when the host has it.
if command -v busybox > /dev/null; then sh_check="busybox ash -n"; else sh_check="bash -n"; fi
n=0
while IFS= read -r -d '' f; do
	test -f "$f" -a ! -L "$f" || continue
	case $(head -n 1 "$f" 2> /dev/null | tr -d '\0') in
		'#!'*bash*) bash -n "$f" || fail "syntax: $f" ;;
		'#!/bin/sh'*|'#! /bin/sh'*|'#!/usr/bin/sh'*)
			case $f in
				customroot/*) $sh_check "$f" || fail "syntax: $f" ;;
				*) bash -n "$f" || fail "syntax: $f" ;;
			esac ;;
		*) continue ;;
	esac
	n=$((n+1))
done < <(git ls-files -z -- customroot scripts exports '*.sh' ':!scripts/buildall.sh')
echo "shell syntax: $n scripts checked"

# the kernel config must have what the boxes need
kver=$(sed -n 's/^BR2_CUSTOM_LINUX26_VERSION="\(.*\)"/\1/p' local/dns325/dns325.config)
sh scripts/check-kernel-config.sh local/dns325/linux-$kver.config || fail "kernel config"

# the version is the newest CHANGELOG.md section, it must be semver and the
# firmware (customroot/etc/Alt-F) must have it
ver=$(bash scripts/ci/version.sh < CHANGELOG.md)
if printf '%s\n' "$ver" | grep -qE '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$'; then
	echo "version: $ver"
else
	fail "CHANGELOG.md's newest version '$ver' is not semver"
fi
alt=$(tr -d '\r\n' < customroot/etc/Alt-F)
[ "$alt" = "$ver" ] || fail "customroot/etc/Alt-F says '$alt', CHANGELOG.md says '$ver'"

exit $st

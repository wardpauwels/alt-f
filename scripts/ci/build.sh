#!/bin/bash
# Clean, unattended firmware build, as run by .github/workflows/build.yml
# inside scripts/ci/Dockerfile. Steps of README.BUILD.md.
#
#   scripts/ci/build.sh toolchain   the cross toolchain (mktc.sh)
#   scripts/ci/build.sh firmware    packages, kernel, images; results in dist/
#
# The full logs are in ci-logs/.

cd "$(dirname "$0")/../.." || exit 1
LOGS=$PWD/ci-logs
mkdir -p $LOGS

# run <log name> <command...>: log to a file, show its end if it fails
run() {
	local log=$LOGS/$1.log
	shift
	echo "== $* (log: ci-logs/$(basename $log))"
	if ! "$@" < /dev/null > $log 2>&1; then
		grep -nE '\*\*\*|Error [0-9]|FAIL' $log | tail -20
		echo "---- last lines of $log"
		tail -n 60 $log
		echo "ci-build: FAILED: $*"
		exit 1
	fi
}

# 'exports' must be sourced: it creates .config and sets BLDDIR and PATH
rm -f .config
. ./exports dns325 < /dev/null > $LOGS/exports.log 2>&1 || {
	cat $LOGS/exports.log
	exit 1
}

case "${1:-}" in
toolchain)
	run toolchain ./mktc.sh
	;;
firmware)
	run make make
	run mkinitramfs ./mkinitramfs.sh
	run mkfw ./mkfw.sh

	bin=build/binaries/dns325
	ver=$(cut -f2 -d' ' customroot/etc/Alt-F)
	rm -rf dist
	mkdir -p dist
	cp $bin/Alt-F-$ver-*.bin $bin/Alt-F-$ver-*.sha1 dist/ || exit 1
	n=$(ls dist/*.bin | wc -l)
	if test $n != 5; then
		echo "ci-build: expected 5 firmware files, found $n"
		exit 1
	fi
	(cd dist && cat *.sha1 | sha1sum -c) || exit 1
	ls -l dist
	;;
*)
	echo "usage: $0 toolchain|firmware"
	exit 1
	;;
esac

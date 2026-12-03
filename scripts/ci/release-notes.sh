#!/bin/sh
# Print the CHANGELOG.md section of a version, without its heading.
#   scripts/ci/release-notes.sh <version>
cd "$(dirname "$0")/../.." || exit 1
awk -v v="${1:?usage: $0 <version>}" '
	/^## / { if (p) exit; h = $2; gsub(/[][]/, "", h); p = (h == v); next }
	p' CHANGELOG.md

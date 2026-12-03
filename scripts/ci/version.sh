#!/bin/bash
# Prints the project version: the version of the newest "## [version]"
# section of a changelog, read from stdin.
#   scripts/ci/version.sh < CHANGELOG.md
sed -n 's/^## \[\([^]]*\)\].*/\1/p' | head -n 1

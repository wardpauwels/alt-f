#!/bin/bash
# Checks a pull request's version and changelog entry. Run by
# .github/workflows/pr-check.yml; locally: BASE=main HEAD=HEAD LABELS="semver:patch" bash scripts/ci/pr-version.sh
#
# Rules (see CONTRIBUTING.md):
#  - the project version is the newest "## [version]" section of CHANGELOG.md,
#    and customroot/etc/Alt-F holds the same version;
#  - the version is semver: MAJOR.MINOR.PATCH with an optional -prerelease;
#  - each PR adds a new section with entries (lines starting with "- ");
#  - a release-line PR bumps the version as its semver label says:
#    semver:major, semver:minor or semver:patch (exactly one label);
#  - during a prerelease (X.Y.Z-rc.N) a PR moves to X.Y.Z-rc.(N+1); cutting
#    the release is a PR whose version is X.Y.Z without the prerelease.
#  - a changelog-only PR (label changelog-only) corrects the newest section
#    without a new version, and changes only CHANGELOG.md;
#  - a base without a semver version (the changelog from before this check)
#    only has to pass the checks on the head.

cd "$(dirname "$0")/../.." || exit 1
BASE=${BASE:-origin/main}
HEAD=${HEAD:-HEAD}
LABELS=${LABELS:-}
st=0
fail() { echo "FAIL: $*"; st=1; }

semver_re='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$'
# parse VERSION: sets MA MI PA PRE; returns 1 if not semver
parse() {
	[[ $1 =~ $semver_re ]] || return 1
	MA=${BASH_REMATCH[1]} MI=${BASH_REMATCH[2]} PA=${BASH_REMATCH[3]}
	PRE=${BASH_REMATCH[4]#-}
}

head_ver=$(git show "$HEAD:CHANGELOG.md" | bash scripts/ci/version.sh)
if ! parse "$head_ver"; then
	fail "the newest version in CHANGELOG.md is '$head_ver', not semver (MAJOR.MINOR.PATCH[-prerelease])"
	exit 1
fi
echo "version: $head_ver"

# the build and the firmware read customroot/etc/Alt-F
alt=$(git show "$HEAD:customroot/etc/Alt-F" 2> /dev/null | tr -d '\r\n')
[ "$alt" = "$head_ver" ] || fail "customroot/etc/Alt-F says '$alt', CHANGELOG.md says '$head_ver'"

# the PR must add a section for that version, with entries
section=$(git show "$HEAD:CHANGELOG.md" | awk -v v="$head_ver" '
	/^## \[/ { on = (index($0, "## [" v "]") == 1); next }
	on' )
entries=$(printf '%s\n' "$section" | grep -c '^- ')
[ "$entries" -gt 0 ] || fail "the '## [$head_ver]' section of CHANGELOG.md has no entries (lines starting with '- ')"
added=$(git diff --numstat "$BASE...$HEAD" -- CHANGELOG.md | cut -f1)
[ "${added:-0}" -gt 0 ] || fail "CHANGELOG.md is not changed by this PR; add a '## [version]' section for it"

# the version bump
base_ver=$(git show "$BASE:CHANGELOG.md" 2> /dev/null | bash scripts/ci/version.sh)
changelog_only=
case " $LABELS " in *" changelog-only "*) changelog_only=1 ;; esac
if ! parse "$base_ver"; then
	echo "base version '$base_ver' is not semver: bump not checked"
elif [ -n "$changelog_only" ]; then
	# a correction of the changelog, with no change to the project
	[ "$head_ver" = "$base_ver" ] || fail "a changelog-only PR keeps the version $base_ver, not $head_ver"
	changed=$(git diff --name-only "$BASE...$HEAD")
	[ "$changed" = "CHANGELOG.md" ] || fail "a changelog-only PR may change only CHANGELOG.md; it also changes: $(printf '%s' "$changed" | tr '\n' ' ')"
elif [ "$head_ver" = "$base_ver" ]; then
	fail "the version is still $base_ver; this PR must add a new version (or use the changelog-only label)"
else
	parse "$base_ver"; bMA=$MA bMI=$MI bPA=$PA bPRE=$PRE
	parse "$head_ver"; hMA=$MA hMI=$MI hPA=$PA hPRE=$PRE
	if [ -z "$bPRE" ]; then
		# release line: the label gives the bump
		labels=$(printf '%s\n' $LABELS | grep -E '^semver:(major|minor|patch)$' | sort -u)
		n=$(printf '%s' "$labels" | grep -c .)
		if [ "$n" -ne 1 ]; then
			fail "add exactly one label: semver:major, semver:minor or semver:patch (found $n)"
		else
			case $labels in
				semver:major) want="$((bMA + 1)).0.0" ;;
				semver:minor) want="$bMA.$((bMI + 1)).0" ;;
				semver:patch) want="$bMA.$bMI.$((bPA + 1))" ;;
			esac
			got="$hMA.$hMI.$hPA"
			if [ "$got" != "$want" ]; then
				fail "$labels on $base_ver makes $want, but the version is $head_ver"
			fi
		fi
	else
		# prerelease: X.Y.Z-prefix.N -> X.Y.Z-prefix.(N+1), or the release itself
		prefix=${bPRE%.*} num=${bPRE##*.}
		core="$bMA.$bMI.$bPA"
		if [ "$prefix" = "$bPRE" ] || ! [[ $num =~ ^[0-9]+$ ]]; then
			fail "the prerelease '$bPRE' of $base_ver must look like rc.N"
		elif [ "$head_ver" = "$core-$prefix.$((num + 1))" ] || [ "$head_ver" = "$core" ]; then
			:
		else
			fail "during $base_ver the version must be $core-$prefix.$((num + 1)) or $core (the release), not $head_ver"
		fi
	fi
fi

exit $st

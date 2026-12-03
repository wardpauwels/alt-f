# Contributing to Alt-F

## Versions

Alt-F uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html):
`MAJOR.MINOR.PATCH`, with an optional prerelease such as `2.0.0-rc.6`.

- `CHANGELOG.md` is the source of the version. Its newest `## [version]`
  section is the project version.
- `customroot/etc/Alt-F` holds the same version. The firmware reads it; the
  checks fail when the two differ.

## Each pull request

Every pull request is one new version:

1. Add a section at the top of `CHANGELOG.md` for the new version, with the
   date `unreleased` (`## [2.0.0-rc.7] - unreleased`) and entries under
   `### Added`, `### Changed`, `### Deprecated`, `### Removed`, `### Fixed` or
   `### Security`. Each entry is a line starting with `- `.
2. Set `customroot/etc/Alt-F` to the same version.
3. Add one label to the pull request:

| Label           | Use it for                                  | Example from 2.0.0 |
|-----------------|---------------------------------------------|--------------------|
| `semver:major`  | incompatible change                         | 3.0.0              |
| `semver:minor`  | new feature, compatible                     | 2.1.0              |
| `semver:patch`  | bug fix, compatible                         | 2.0.1              |

The label `changelog-only` is for correcting the changelog without a change to the
project: it keeps the version and may change only `CHANGELOG.md`.

The labels apply to a release line (no prerelease in the base). During a
prerelease, a pull request moves `X.Y.Z-rc.N` to `X.Y.Z-rc.(N+1)`, and no
label is needed. To cut the release, make the version `X.Y.Z` without the
prerelease.

The `PR check` workflow (`scripts/ci/pr-version.sh`) fails the pull request
when the version is not semver, when the changelog or `Alt-F` does not match,
when the section has no entries, or when the bump does not match the label.

To check locally, after committing:

```
BASE=main HEAD=HEAD LABELS="semver:patch" bash scripts/ci/pr-version.sh
```

## Tags

A release is tagged `v` followed by its version, for example `v2.0.0-rc.6`.
The firmware workflow fails when a tag does not match `customroot/etc/Alt-F`.

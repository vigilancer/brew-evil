---
name: check-brew-version
description: >-
  Read-only check of whether a newer Homebrew/brew release exists upstream
  than the one this fork is patched onto. Reports the newest upstream X.Y.Z
  tag, the version this fork is currently based on, and whether an update is
  available. Changes nothing and does not update anything. Use when the user
  asks whether there is a new version, release, or tag upstream, or asks to
  check or compare versions. Also triggers on: "есть ли новая версия",
  "проверь апстрим", "новая версия в апстриме", "проверь версию homebrew",
  "is there a new brew version", "new upstream release", "check upstream",
  "compare versions".
---

# Check for a new upstream brew version

Read-only. Do not run `./update-and-patch`, do not fetch, do not commit.
If the user wants the update applied, that is the `concoct-evil-brew` skill.

## The one command

Run this from the repo root. It is a single network call and answers the whole
question. Do not split it into several commands:

```sh
latest=$(git -C brew ls-remote --tags upstream 'refs/tags/[0-9]*' |
  sed 's#.*refs/tags/##; s/\^{}$//' |
  grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1) || latest=
if [ -z "$latest" ]; then
  echo "error: cannot reach upstream; no version comparison is possible" >&2
  exit 1
fi
base=$(git -C brew log -1 --format=%s | grep -oE '[0-9]+\.[0-9]+\.[0-9]+$')
printf 'upstream latest: %s\nour base:        %s\n' "$latest" "$base"
[ "$latest" = "$base" ] && echo "RESULT: current" || echo "RESULT: NEW VERSION $base -> $latest"
```

The empty-`latest` guard is required. Without it a failed `ls-remote` leaves
`$latest` empty and the comparison prints `RESULT: NEW VERSION <base> -> `, a
confidently wrong answer built on a network error.

`ls-remote` is authoritative and costs about two seconds. Do not fetch tags
first and do not read `.bare`'s `refs/upstream-tags` as the answer: that ref
namespace is a cache written by `./update-and-patch` and is stale until that
script runs next.

## Why the base comes from the commit message

`./update-and-patch` **force-moves the upstream tag name onto the patched
commit**, so in the `brew` submodule `refs/tags/7.0.20` points at *our* commit,
not at upstream's. Any comparison against a local tag is therefore meaningless.

The version this fork is based on is recorded only in the commit subject
`evil: Apply <patch> on <version>`. That is what `$base` reads.

## Gotchas

- `refs/tags` inside `brew` is **not** upstream's. It is reused for the patched
  commit. Never `git describe --tags` or `git tag --points-at HEAD` and call it
  the version.
- `upstream/master` is a legacy Homebrew branch, not the release line. Compare
  tags only. `upstream/main` tracks unreleased work and is not a release.
- `.bare/refs/upstream-tags` and `.work` are gitignored caches of the last
  `./update-and-patch` run. Reading them tells you what the last run saw, not
  what exists now.
- A version that exists upstream but is not tagged yet is not a new release. If
  the user asks about unreleased upstream commits, say so separately and do not
  fold it into the version answer.
- `ls-remote` needs network. The command above exits non-zero when it fails.
  Report that the host was unreachable and state `$base` only. Do not fall back
  to a stale cached tag and do not report a version comparison.

## Report

Three lines, in the user's language:

```
Latest upstream:  <version>
This fork is on:  <version>  (<patches applied>)
<current | new version available: <base> -> <latest>>
```

Take the patch count from `git -C brew log --oneline | grep -c '^.*evil: Apply'`
only if the user asks. Otherwise keep it to the three lines. Do not add
unrequested analysis of what changed upstream.
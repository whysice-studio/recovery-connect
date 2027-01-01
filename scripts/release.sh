#!/usr/bin/env bash
# Release procedure from GIT_SOURCE_OF_TRUTH section 8, in two halves.
#
#   bash scripts/release.sh prepare 0.2.0
#     On a clean, current main: makes branch chore/release-v0.2.0, moves the
#     Unreleased entries under [0.2.0] with today's date, bumps the version
#     source, commits "Release v0.2.0". You push it and open the pull request.
#
#   bash scripts/release.sh tag
#     After that pull request merges: on a clean, current main, creates the
#     signed annotated tag for the version in the version source and pushes
#     it. The Release workflow then creates the GitHub Release.
#     Add --unsigned to skip signing (the standard requires signed release tags).

set -euo pipefail

die() { echo "release: $1" >&2; exit 1; }

# True when version $1 is lower than $2 (MAJOR.MINOR.PATCH, numeric parts).
version_lt() {
  local IFS=.
  local -a a b
  read -r -a a <<<"$1"; read -r -a b <<<"$2"
  local i
  for i in 0 1 2; do
    [ "${a[i]:-0}" -lt "${b[i]:-0}" ] && return 0
    [ "${a[i]:-0}" -gt "${b[i]:-0}" ] && return 1
  done
  return 1
}

repo_root=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a git repository"
cd "$repo_root"

read_version() {
  if [ -f VERSION ]; then
    tr -d '[:space:]' < VERSION
  elif [ -f package.json ]; then
    sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' package.json | head -1
  else
    die "no version source: add a VERSION file or a version field in package.json"
  fi
}

require_clean_main() {
  [ -z "$(git status --porcelain)" ] || die "working tree is not clean. Commit, stash with a name, or discard on purpose first."
  git switch main >/dev/null 2>&1 || die "could not switch to main"
  git pull --ff-only >/dev/null || die "main could not fast-forward to origin/main. Sort that out first."
}

unreleased_entries() {
  awk '
    /^## \[Unreleased\]/ { inside = 1; next }
    inside && /^## \[/ { exit }
    inside && /^- / { count++ }
    END { print count + 0 }
  ' CHANGELOG.md
}

cmd="${1:-}"
case "$cmd" in
  prepare)
    new="${2:-}"
    grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' <<<"$new" || die "give the new version as MAJOR.MINOR.PATCH, for example: release.sh prepare 0.2.0"
    [ -f CHANGELOG.md ] || die "no CHANGELOG.md"
    grep -q '^## \[Unreleased\]' CHANGELOG.md || die "CHANGELOG.md has no ## [Unreleased] heading"

    require_clean_main

    current=$(read_version)
    [ "$new" != "$current" ] || die "version source already says $current"
    version_lt "$current" "$new" || die "$new is not higher than the current $current"
    [ "$(unreleased_entries)" -gt 0 ] || die "nothing under Unreleased. A release with no changelog entries has nothing to say."
    if grep -q "^## \[$new\]" CHANGELOG.md; then die "CHANGELOG.md already has a [$new] section"; fi

    branch="chore/release-v$new"
    git switch -c "$branch"

    today=$(date +%Y-%m-%d)
    awk -v ver="$new" -v d="$today" '
      /^## \[Unreleased\]/ && !done { print; print ""; print "## [" ver "] - " d; done = 1; next }
      { print }
    ' CHANGELOG.md > CHANGELOG.md.tmp && mv CHANGELOG.md.tmp CHANGELOG.md

    if [ -f VERSION ]; then
      echo "$new" > VERSION
      git add VERSION
    else
      command -v npm >/dev/null || die "package.json is the version source but npm is not installed"
      npm version "$new" --no-git-tag-version >/dev/null
      git add package.json
      [ -f package-lock.json ] && git add package-lock.json
    fi
    git add CHANGELOG.md

    git commit -q -m "Release v$new" -m "Moves the Unreleased changelog entries under $new and bumps the
version source from $current. Tag after this merges with
scripts/release.sh tag."

    echo "Committed \"Release v$new\" on $branch."
    echo "Next: git push, then open the pull request (title: Release v$new)."
    echo "After it merges: bash scripts/release.sh tag"
    ;;

  tag)
    unsigned=false
    [ "${2:-}" = "--unsigned" ] && unsigned=true

    require_clean_main

    ver=$(read_version)
    tag="v$ver"
    if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then die "$tag already exists"; fi
    grep -Eq "^## \[$ver\] - [0-9]{4}-[0-9]{2}-[0-9]{2}" CHANGELOG.md || die "CHANGELOG.md has no dated [$ver] section. Run release.sh prepare $ver and merge its pull request first."

    head_subject=$(git log -1 --format=%s)
    case "$head_subject" in
      "Release $tag"*) ;;
      *) echo "release: warning: the latest commit on main is \"$head_subject\", not the Release $tag merge. The tag will point at it anyway." >&2 ;;
    esac

    if $unsigned; then
      git tag -a "$tag" -m "$tag"
    else
      [ -n "$(git config user.signingkey || true)" ] || die "release tags must be signed (GIT_SOURCE_OF_TRUTH section 2). Run scripts/setup-machine.sh with --sign, or pass --unsigned to override."
      git tag -s "$tag" -m "$tag"
    fi
    git push origin "$tag"
    echo "Pushed $tag. The Release workflow will create the GitHub Release from the CHANGELOG section."
    ;;

  *)
    sed -n '2,15p' "$0"
    exit 1
    ;;
esac

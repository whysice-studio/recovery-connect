#!/bin/sh
# Check a commit subject or pull request title against GIT_SOURCE_OF_TRUTH section 5.
#
#   sh scripts/check-subject.sh "Add retry to the upload client"
#   sh scripts/check-subject.sh --file .git/COMMIT_EDITMSG     (commit-msg hook)
#
# Fails on: empty, over 72 characters, trailing period, lowercase start
# (unless a Conventional Commits prefix is used), past or third-person verb
# first, and subjects that say nothing ("WIP", "Update files", "fix").
# Warns past 50 characters.

set -eu

if [ "${1:-}" = "--file" ]; then
  subject=$(grep -v '^#' "$2" | sed -n '/[^[:space:]]/{p;q;}')
else
  subject=${1:-}
fi

# Git's own generated subjects and fixup commits pass through untouched.
case "$subject" in
  "Merge "*|"Revert "*|"fixup! "*|"squash! "*|"amend! "*) exit 0 ;;
esac

fail=0
err()  { echo "subject check: $1" >&2; fail=1; }
warn() { echo "subject check (warning): $1" >&2; }

if [ -z "$subject" ]; then
  err "empty subject"
  exit 1
fi

len=$(printf '%s' "$subject" | wc -m | tr -d ' ')
if [ "$len" -gt 72 ]; then
  err "subject is $len characters. Keep it to about 50 and never over 72."
elif [ "$len" -gt 50 ]; then
  warn "subject is $len characters. About 50 or fewer reads best in git log --oneline."
fi

case "$subject" in
  *.) err "no trailing period on the subject line" ;;
esac

# Strip an optional Conventional Commits prefix before the word checks.
rest=$(printf '%s' "$subject" | sed -E 's/^(feat|fix|chore|docs|refactor|test|hotfix|perf|build|ci|style|revert)(\([^)]*\))?!?: //')
lower=$(printf '%s' "$rest" | tr '[:upper:]' '[:lower:]')

case "$lower" in
  wip|wip:*|"wip "*|"[wip]"*|update|updates|"update files"|"updated files"|changes|change|fix|fixes|"fix bug"|misc|stuff|test|tests|tweaks|cleanup|"minor changes"|"small fixes")
    err "the subject says nothing about the change. Name what changed: \"Fix login redirect loop\", not \"fix\"." ;;
esac

first=$(printf '%s' "$rest" | awk '{print $1}')
first_lower=$(printf '%s' "$first" | tr '[:upper:]' '[:lower:]')

if [ "$rest" = "$subject" ]; then
  case "$first" in
    [A-Z]*|[0-9]*) ;;
    *) err "start the subject with a capital letter" ;;
  esac
fi

case "$first_lower" in
  added|fixed|updated|removed|changed|created|deleted|implemented|refactored|renamed|moved|improved|\
  adds|fixes|updates|removes|changes|creates|deletes|implements|refactors|renames|moves|improves|\
  adding|fixing|updating|removing|changing|creating|deleting|implementing|refactoring)
    err "use the imperative mood. \"$first\" should read like \"Add\", \"Fix\", or \"Remove\"." ;;
esac

exit "$fail"

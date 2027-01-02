#!/usr/bin/env bash
# Apply GIT_SOURCE_OF_TRUTH section 2 to this machine. Safe to rerun.
#
#   bash scripts/setup-machine.sh "Full Name" you@domain.org
#   bash scripts/setup-machine.sh "Full Name" you@domain.org --sign
#   bash scripts/setup-machine.sh            (keeps the name and email already set)
#
# --sign turns on SSH signing for commits and tags with ~/.ssh/id_ed25519.pub.
# Release tags must be signed (section 2), so scripts/release.sh tag needs it.

set -euo pipefail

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

name=""
email=""
sign=false
for arg in "$@"; do
  case "$arg" in
    --sign) sign=true ;;
    *) if [ -z "$name" ]; then name="$arg"; elif [ -z "$email" ]; then email="$arg"; fi ;;
  esac
done

if [ -n "$name" ]; then git config --global user.name "$name"; fi
if [ -n "$email" ]; then git config --global user.email "$email"; fi

if [ -z "$(git config --global user.name || true)" ] || [ -z "$(git config --global user.email || true)" ]; then
  echo "user.name or user.email is not set. Rerun with your name and the email verified on GitHub." >&2
  exit 1
fi

git_version=$(git --version | awk '{print $3}')
git_version=${git_version%%[!0-9.]*}
if version_lt "$git_version" 2.37.0; then
  echo "git $git_version is older than 2.37. push.autoSetupRemote needs 2.37 or later; upgrade git first." >&2
  exit 1
fi

git config --global init.defaultBranch main
git config --global pull.rebase true
git config --global push.autoSetupRemote true
git config --global rerere.enabled true
git config --global fetch.prune true
git config --global diff.colorMoved default

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) git config --global core.autocrlf true ;;
  *) git config --global core.autocrlf input ;;
esac

script_dir=$(cd "$(dirname "$0")" && pwd)
if [ ! -f "$HOME/.gitmessage" ]; then
  cp "$script_dir/../.gitmessage" "$HOME/.gitmessage"
fi
git config --global commit.template "$HOME/.gitmessage"

if $sign; then
  key="$HOME/.ssh/id_ed25519.pub"
  if [ ! -f "$key" ]; then
    echo "No $key found. Create one with: ssh-keygen -t ed25519 -C \"$(git config --global user.email)\"" >&2
    exit 1
  fi
  git config --global gpg.format ssh
  git config --global user.signingkey "$key"
  git config --global commit.gpgsign true
  git config --global tag.gpgSign true
  echo "Signing on. Add $key to GitHub as a Signing key (Settings, SSH and GPG keys, New SSH key, type Signing Key)."
fi

echo
echo "Machine setup applied:"
git config --global --list | grep -E '^(user\.|init\.|pull\.|push\.|rerere\.|fetch\.|core\.autocrlf|diff\.colorMoved|commit\.|gpg\.|tag\.)'

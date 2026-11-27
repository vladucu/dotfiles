#!/bin/sh
# Set up a new Mac in one pass: Homebrew, 1Password and its CLI, then chezmoi.
#
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/vladucu/dotfiles/main/install.sh)"
#
# Every step checks first, so a rerun skips what is done. Arguments pass on to
# `chezmoi init`, and DOTFILES_REPO picks another repo to init from.
# docs/bootstrap-rehearsal.md runs this in a tart VM.
set -eu

brew=/opt/homebrew/bin/brew

step() { printf '\n==> %s\n' "$1"; }

# Homebrew's installer installs the Xcode Command Line Tools first.
step Homebrew
if [ -x "$brew" ]; then
  echo "already installed"
else
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$brew" shellenv)"

# The same casks home/.chezmoidata/packages.yaml lists, so the package
# bootstrap finds them installed.
step "1Password and its CLI"
for cask in 1password@beta 1password-cli@beta; do
  brew list --cask "$cask" >/dev/null 2>&1 || brew install --cask "$cask"
done

# chezmoi's config template reads a secret with `op`, which works once the
# app is signed in and lends the CLI its session.
step "1Password sign-in"
if ! op account list 2>/dev/null | grep -q .; then
  open -a 1Password || true
  echo "In 1Password: sign in, then turn on Settings > Developer > Integrate with 1Password CLI."
  until op account list 2>/dev/null | grep -q .; do
    printf 'Press Return when done. '
    read -r _ </dev/tty
  done
fi
op account list

step chezmoi
command -v chezmoi >/dev/null || brew install chezmoi

# --keep-going: the gpg-encrypted files fail until the GPG key is imported,
# and every other target still applies.
exec chezmoi init --apply --keep-going "$@" "${DOTFILES_REPO:-vladucu}"

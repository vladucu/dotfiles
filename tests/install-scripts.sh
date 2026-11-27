#!/bin/bash
# The install scripts work on a new Mac, where chezmoi starts with a PATH that
# has no Homebrew, nix, or mise. Each bug below failed the bootstrap rehearsal
# (docs/bootstrap-rehearsal.md).
. "$(dirname "$0")/lib.bash"

scripts=$out/.chezmoiscripts/darwin

# A script that runs a Homebrew tool sets up Homebrew's PATH first. Scripts 40
# and 50 failed without it.
missing=
for f in "$scripts"/*.sh; do
  grep -qE '^[^#]*\b(brew|mise|ghq|bat|herdr|jq) ' "$f" || continue
  grep -q 'brew"* shellenv' "$f" || missing+=" $(basename "$f")"
done
eq "every script that runs a Homebrew tool loads brew shellenv" "${missing# }" ""

# mise's rust builds herdr-focus-notify. Nothing installed it, so script 60
# only warned.
mise_tools=$(ls "$scripts" | grep -n 'install-mise-tools' | cut -d: -f1)
herdr=$(ls "$scripts" | grep -n 'install-herdr-plugins' | cut -d: -f1)
eq "mise installs its tools before the herdr plugins build" "$( (( ${mise_tools:-99} < ${herdr:-0} )) && echo yes)" yes
eq "the herdr script finds mise's cargo" "$(grep -c 'mise/shims' "$scripts"/*install-herdr-plugins.sh)" 1

# `mas install` hangs before App Store sign-in, which stopped the first apply.
eq "the package script leaves the App Store apps for later" "$(grep -c -- '--manager "$manager"' "$scripts"/*install-packages.sh)" 1

# Script 03 checked `command -v nix`, false until a new shell sources nix's
# profile, so every apply would rerun the installer.
eq "the nix script checks nix by path" "$(grep -c 'x /nix/var/nix/profiles/default/bin/nix' "$scripts"/*install-nix.sh)" 1

# Without GHQ_ROOT, ghq clones agent-config into ~/ghq, not ~/code.
eq "the agent-config script clones into ~/code" "$(grep -c 'GHQ_ROOT=.*/code' "$scripts"/*setup-agent-config.sh)" 1

finish

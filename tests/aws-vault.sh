#!/bin/bash
# .zshenv points aws-vault at the login keychain in every shell, so a lookup
# never misses and falls into a work CLI's recursive credential_process.
. "$(dirname "$0")/lib.bash"

home=$(home_from .zshenv .zprofile .local/bin/ai-aligned-zsh)
# shellcheck disable=SC2016 # zsh expands it, not this script
show='print -rn -- "${AWS_VAULT_KEYCHAIN_NAME-unset}"'
clean_zsh() { (cd "$home" && env -i HOME="$home" PATH=/usr/bin:/bin "$@" "$show" 2>/dev/null); }

eq "interactive zsh" "$(clean_zsh zsh -ic)" login
eq "zsh -c" "$(clean_zsh zsh -c)" login
eq "agent zsh -c" "$(clean_zsh ULTIMATE_PROJECT=/p zsh -c)" login

finish

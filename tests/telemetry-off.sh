#!/bin/bash
# .zshenv turns off telemetry and update checks in every shell: a person's
# interactive and login shells, and an agent's `zsh -c`.
. "$(dirname "$0")/lib.bash"

home=$(home_from .zshenv .zprofile .local/bin/ai-aligned-zsh)
vars=(DO_NOT_TRACK HOMEBREW_NO_ANALYTICS NEXT_TELEMETRY_DISABLED NPM_CONFIG_UPDATE_NOTIFIER PNPM_CONFIG_UPDATE_NOTIFIER)
want='1 1 1 false false'
# shellcheck disable=SC2016 # zsh expands it, not this script
show='for v in '"${vars[*]}"'; do print -rn -- "${(P)v-unset} "; done'
clean_zsh() { (cd "$home" && env -i HOME="$home" PATH=/usr/bin:/bin "$@" "$show" 2>/dev/null); }

eq "interactive zsh" "$(clean_zsh zsh -ic)" "$want "
eq "agent zsh -c" "$(clean_zsh CLAUDECODE=1 zsh -c)" "$want "
eq "login zsh -lc" "$(clean_zsh zsh -lc)" "$want "

finish

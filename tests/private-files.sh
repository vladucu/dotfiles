#!/bin/bash
# Targets that hold a token or a key are readable by Vlad alone. d7aa871 fixed
# ~/.gemrc, written 0644 with the GitHub token in it.
. "$(dirname "$0")/lib.bash"

# The archive keeps the mode chezmoi would write, before any umask. A directory
# lists its contents after itself.
mode() { tar -tvf "$DOTFILES_RENDER/archive.tar" "$1" 2>/dev/null | awk '{print $1; exit}'; }

eq ".gemrc is private" "$(mode .gemrc)" -rw-------
eq ".npmrc is private" "$(mode .npmrc)" -rw-------
eq ".ssh/vladucu is private and read-only" "$(mode .ssh/vladucu)" -r--------
eq ".ssh is private" "$(mode .ssh)" drwx------
eq ".config/op is private" "$(mode .config/op)" drwx------

finish

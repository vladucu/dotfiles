#!/bin/bash
# Git signs every commit with the configured GPG key. 1620cc4 fixed
# `signinkey`, which git ignored, so signing fell back to the committer email.
. "$(dirname "$0")/lib.bash"

git_config() { git config --file "$out/.config/git/config" "$@"; }

eq "git reads user.signingkey" "$(git_config user.signingkey)" verify
eq "git signs commits" "$(git_config --type=bool commit.gpgsign)" true
eq "git reads user.email" "$(git_config user.email)" verify@example.com

finish

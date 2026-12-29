#!/bin/bash
# Git signs every commit with the configured GPG key. 1620cc4 fixed
# `signinkey`, which git ignored, so signing fell back to the committer email.
. "$(dirname "$0")/lib.bash"

git_config() { git config --file "$out/.config/git/config" "$@"; }

eq "git reads user.signingkey" "$(git_config user.signingkey)" verify
eq "git signs commits" "$(git_config --type=bool commit.gpgsign)" true
eq "git reads user.email" "$(git_config user.email)" verify@example.com
eq "git reads user.name" "$(git_config user.name)" Verify

# jj is paused: agents read agent.vcs to pick git or jj, and a repository's own
# value wins over this global one.
repo_vcs() { GIT_CONFIG_GLOBAL="$out/.config/git/config" GIT_CONFIG_NOSYSTEM=1 git -C "$tmp/repo" config --get agent.vcs; }
GIT_CONFIG_GLOBAL=/dev/null git init -q "$tmp/repo"
eq "agents use git" "$(repo_vcs)" git
git -C "$tmp/repo" config --local agent.vcs jj
eq "a repository's own agent.vcs wins" "$(repo_vcs)" jj

finish

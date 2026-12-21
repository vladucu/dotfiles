#!/bin/bash
# In smile-io repos git turns off Ultimate's commit-trailer hook, since
# smile-io forbids agent attribution.
. "$(dirname "$0")/lib.bash"

home=$(home_from .config/git/config .config/git/smile-io.gitconfig)
repo_dir=$home/code/github.com/smile-io/app
other_dir=$home/code/github.com/vladucu/app
git init -q "$repo_dir" && git init -q "$other_dir"
hook() { HOME=$home XDG_CONFIG_HOME=$home/.config GIT_CONFIG_NOSYSTEM=1 git -C "$1" config --type=bool hook.ultimate-prepare-commit-msg.enabled; }

eq "smile-io repos disable the trailer hook" "$(hook "$repo_dir")" false
eq "other repos keep it" "$(hook "$other_dir")" ""

finish

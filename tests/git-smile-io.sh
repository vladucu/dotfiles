#!/bin/bash
# In smile-io repos git turns off Ultimate's commit-trailer hook, since
# those repos take no agent attribution. Only Smile machines (smile=true) get it.
. "$(dirname "$0")/lib.bash"
. "$repo/scripts/render.bash"
render_dir=$DOTFILES_RENDER

hook() { HOME=$1 XDG_CONFIG_HOME=$1/.config GIT_CONFIG_NOSYSTEM=1 git -C "$2" config --type=bool hook.ultimate-prepare-commit-msg.enabled; }

for smile in true false; do
  home=$(home_from .config/git/smile-io.gitconfig)
  cm --override-data "{\"smile\":$smile}" cat "$render_dir/home/.config/git/config" >"$home/.config/git/config"
  [[ $smile == true ]] || rm "$home/.config/git/smile-io.gitconfig"
  repo_dir=$home/code/github.com/smile-io/app
  other_dir=$home/code/github.com/vladucu/app
  git init -q "$repo_dir" && git init -q "$other_dir"
  want=$([[ $smile == true ]] && echo false)
  eq "smile=$smile: smile-io repos' trailer hook is '${want:-unset}'" "$(hook "$home" "$repo_dir")" "$want"
  eq "smile=$smile: other repos keep it" "$(hook "$home" "$other_dir")" ""
  grep -q smile-io "$home/.config/git/config"; eq "smile=$smile: git config names smile-io" "$?" "$([[ $smile == true ]] && echo 0 || echo 1)"
done

finish

#!/bin/bash
# Smile-only files reach a Smile machine alone: the gpg-encrypted scripts, the
# tmuxinator project, and the smile-io git opt-out with the include that reads it.
. "$(dirname "$0")/lib.bash"
. "$repo/scripts/render.bash"
render_dir=$DOTFILES_RENDER

smile_files=(.config/git/smile-io.gitconfig .config/tmuxinator/smile.yml .local/bin/start-smile .local/bin/stop-smile)
managed() { cm --override-data "{\"smile\":$1}" managed --include=files,symlinks | grep -Fx -f <(printf '%s\n' "${smile_files[@]}") | sort; }

eq "smile=true manages every Smile file" "$(managed true)" "$(printf '%s\n' "${smile_files[@]}" | sort)"
eq "smile=false manages none" "$(managed false)" ""

finish

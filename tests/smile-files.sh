#!/bin/bash
# Smile-only files reach a Smile machine alone: the gpg-encrypted scripts, the
# tmuxinator project, and the smile-io git opt-out. Shared targets keep their
# Smile lines behind the flag too.
. "$(dirname "$0")/lib.bash"
. "$repo/scripts/render.bash"
render_dir=$DOTFILES_RENDER

smile_files=(.config/git/smile-io.gitconfig .config/tmuxinator/smile.yml .local/bin/start-smile .local/bin/stop-smile .local/bin/sync-secrets-smile)
managed() { cm --override-data "{\"smile\":$1}" managed --include=files,symlinks | grep -Fx -f <(printf '%s\n' "${smile_files[@]}") | sort; }

eq "smile=true manages every Smile file" "$(managed true)" "$(printf '%s\n' "${smile_files[@]}" | sort)"
eq "smile=false manages none" "$(managed false)" ""

# Shared targets name smile-io only on a Smile machine.
names() { cm --override-data "{\"smile\":$1}" cat "$render_dir/home/$2" | grep -cE 'smile-(io|ci)'; }
for f in .config/git/config .config/jj/config.toml .gemrc .local/bin/sync-secrets; do
  eq "smile=false: $f names no smile-io or smile-ci" "$(names false "$f")" 0
done
eq "smile=true: .gemrc reads the smile-io gem registry" "$(names true .gemrc)" 1
eq "smile=true: jj hides the smile-ci bot" "$(names true .config/jj/config.toml)" 1

finish

#!/bin/bash
# A terminal's zsh, typed into at a prompt once its deferred files have loaded:
# the options, key bindings and aliases a person relies on. Needs the sheldon
# plugins the render found in ~/.local/share/sheldon; skips without them.
. "$(dirname "$0")/lib.bash"

home=$(zsh_home) || { skip "interactive zsh (needs sheldon's plugins in ~/.local/share/sheldon)"; finish; }

# One shell answers every check, one line each.
# shellcheck disable=SC2016 # zsh expands these, not this script
checks=(
  'print -r -- $options[alwaystoend]'
  'print -r -- $options[caseglob]'
  'print -r -- $options[beep]'
  'print -r -- $options[listbeep]'
  'print -r -- $options[histignorespace]'
  'print -r -- ${${(z)$(bindkey -lL main)}[3]}'
  'print -r -- ${${(z)$(bindkey "^J")}[2]}'
  'print -r -- ${${(z)$(bindkey "^R")}[2]}'
  'print -r -- ${+aliases[gs]}'
  'print -r -- ${+aliases[gh]}'
  'print -r -- ${+aliases[sc]}'
  'print -r -- ${fpath[(Ie)$HOME/.bun]}'
  'print -r -- ${path[(Ie)$HOME/.docker/bin]}'
)
IFS=$'\n' read -r -d '' -a got < <(pty_zsh "$home" "$(printf '%s; ' "${checks[@]}")" 2>&1; printf '\0')

eq "completion moves the cursor to the word's end" "${got[0]:-}" on
eq "globs match case-insensitively" "${got[1]:-}" off
eq "the shell never beeps" "${got[2]:-}" off
eq "ambiguous completion never beeps" "${got[3]:-}" off
eq "a command starting with a space stays out of history" "${got[4]:-}" on
eq "the line editor uses vi insert mode" "${got[5]:-}" viins
eq "^J searches history by substring" "${got[6]:-}" history-substring-search-down
eq "^R opens fzf history" "${got[7]:-}" fzf-history-widget-in-tmux-popup
eq "zimfw/git aliases load (gs)" "${got[8]:-}" 1
eq "gh runs GitHub CLI, not zimfw's git help alias (5182542)" "${got[9]:-}" 0
eq "the Smile alias sc loads, last in config.zsh" "${got[10]:-}" 1
eq "bun's completions are on fpath (22b4533)" "$(( ${got[11]:-0} > 0 ))" 1
eq "Docker's bin is on PATH (22b4533)" "$(( ${got[12]:-0} > 0 ))" 1

finish

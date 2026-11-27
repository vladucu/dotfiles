# XDG configuration
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"

# History. Set here, before the first prompt, so the first command is recorded
# with these options and nothing deferred can lose or corrupt the file.
# https://zsh.sourceforge.io/Doc/Release/Options.html#History
HISTFILE=$HOME/.zsh_history
HISTSIZE=10000000
SAVEHIST=10000000
# Don't record an entry that was just recorded again.
setopt HIST_IGNORE_DUPS
# Delete old recorded entry if new entry is a duplicate.
setopt HIST_IGNORE_ALL_DUPS
# Expire duplicate entries first when trimming history.
setopt HIST_EXPIRE_DUPS_FIRST
# Don't record an entry starting with a space.
setopt HIST_IGNORE_SPACE
# Remove superfluous blanks before recording entry.
setopt HIST_REDUCE_BLANKS
# Don't execute immediately upon history expansion.
setopt HIST_VERIFY
# Treat the '!' character specially during expansion.
setopt BANG_HIST
# Write the history file in the ":start:elapsed;command" format.
setopt EXTENDED_HISTORY
# Write to the history file immediately, not when the shell exits.
setopt INC_APPEND_HISTORY
# Share history between all sessions.
setopt NO_SHARE_HISTORY
# Do not display a line previously found.
setopt HIST_FIND_NO_DUPS
# Don't write duplicate entries in the history file.
setopt HIST_SAVE_NO_DUPS

# Line editing and globbing. Set here, not in a deferred file: zsh-defer runs
# each file under `emulate -L zsh`, which restores every option it set.
setopt NO_BEEP
# Move cursor to end of word if a full completion is inserted.
setopt ALWAYS_TO_END
# Case-insensitive globbing (used in pathname expansion)
unsetopt CASE_GLOB
# Don't beep on ambiguous completions.
setopt NO_LIST_BEEP

# Makes path a unique array preventing duplicates
typeset -U path
typeset -U fpath

# User-managed completion functions, and bun's completion (_bun) from its installer
fpath=(~/.zsh/completions $fpath $HOME/.bun)

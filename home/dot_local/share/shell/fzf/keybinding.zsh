#!/usr/bin/env zsh

source "/opt/homebrew/opt/fzf/shell/key-bindings.zsh"

# fzf binds ^R to its own widget in every keymap; .zshrc's widget wraps it in a
# tmux popup.
bindkey -M emacs '^r' fzf-history-widget-in-tmux-popup
bindkey -M viins '^r' fzf-history-widget-in-tmux-popup
bindkey -M vicmd '^r' fzf-history-widget-in-tmux-popup

#!/usr/bin/env zsh

path+=$HOME/.local/bin

path=(/opt/homebrew/opt/ncurses/bin $path)

# pnpm's global bin. `pnpm setup` adds the same to ~/.zshrc; keep it here.
path=($PNPM_HOME/bin $path)

path+=$HOME/.bun/bin
# bun global installs (bunfig.toml sets this dir)
path+=$HOME/.cache/.bun/bin

path+=$GHOSTTY_BIN_DIR

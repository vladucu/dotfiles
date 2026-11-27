#!/bin/sh
# chezmoi runs this before it reads the source state, on every command but
# init. Templates read secrets with `op`, and install.sh installs it.
command -v op >/dev/null || [ -x /opt/homebrew/bin/op ] && exit 0
echo "The 1Password CLI is missing. Run install.sh, or: brew install --cask 1password-cli@beta" >&2
exit 1

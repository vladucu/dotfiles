# Shared by every tests/*.sh: source it first, end with `finish`.
#
#   ok NAME / bad NAME / skip NAME   print one result, named after the test file
#   eq NAME GOT WANT                 ok when GOT equals WANT, else show both
#   out                              the rendered targets, as chezmoi would write them
#   tmp                              a scratch dir, removed on exit
#   home_from FILE...                a fresh home holding those rendered files
#   zsh_home                         a fresh home holding the rendered zsh startup
#                                    files, ~/.local/share/shell included
#   pty_zsh HOME COMMAND             type COMMAND into a login zsh at a prompt in
#                                    HOME, once the deferred files have loaded
#
# tests/run renders the source state once and passes it in DOTFILES_RENDER. A
# test run on its own, `tests/git-config.sh`, renders its own.
set -uo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_name=$(basename "$0" .sh)
failed=0
ok() { printf 'ok   %s: %s\n' "$test_name" "$1"; }
bad() { printf 'FAIL %s: %s\n' "$test_name" "$1"; failed=1; }
skip() { printf 'skip %s: %s\n' "$test_name" "$1"; }
eq() { if [[ $2 == "$3" ]]; then ok "$1"; else bad "$1: got '${2//$'\n'/|}', want '${3//$'\n'/|}'"; fi; }
finish() { exit $failed; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# env.zsh reads secrets with `security`, which reaches the login Keychain
# whatever HOME is. Shells that source it get this stub first on PATH: no item.
mkdir "$tmp/bin"
printf '#!/bin/sh\nexit 44\n' >"$tmp/bin/security"
chmod +x "$tmp/bin/security"

if [[ -z ${DOTFILES_RENDER:-} ]]; then
  pass() { :; }
  fail() { bad "$*"; }
  . "$repo/scripts/render.bash"
  DOTFILES_RENDER=$tmp/render
  render "$DOTFILES_RENDER" || finish
fi
out=$DOTFILES_RENDER/out

homes=0
home_from() {
  local home=$tmp/home$((homes += 1)) f
  for f in "$@"; do
    mkdir -p "$home/$(dirname "$f")"
    cp "$out/$f" "$home/$f"
  done
  printf '%s\n' "$home"
}

# .zshrc sources sheldon's plugins by absolute path, as `sheldon source` printed
# them in the render. Without zsh-defer there is no interactive shell to test:
# the render found no sheldon plugins (a runner without them), so the caller skips.
zsh_home() {
  [[ -f $DOTFILES_RENDER/sheldon-data/repos/github.com/romkatv/zsh-defer/zsh-defer.plugin.zsh ]] || return 1
  local home
  home=$(home_from .zshenv .zprofile .zshrc .local/bin/ai-aligned-zsh)
  mkdir -p "$home/.local/share"
  cp -R "$out/.local/share/shell" "$home/.local/share/shell"
  ln -s "$DOTFILES_RENDER/sheldon-data" "$home/.local/share/sheldon"
  sed -i '' "s|$DOTFILES_RENDER/home/|$home/|g" "$home/.zshrc"
  # Queued last, it runs once every deferred file has loaded. tests/pty-zsh waits for it.
  # shellcheck disable=SC2016 # zsh expands it, not this script
  printf '%s\n' 'zsh-defer -mp -c "print -rn -- DEFERRED\$((40+2)) >\$TTY"' >>"$home/.zshrc"
  printf '%s\n' "$home"
}

pty_zsh() {
  (cd "$1" && env -i HOME="$1" USER="${USER:-}" LOGNAME="${USER:-}" TERM=xterm-256color PATH="$tmp/bin:/usr/bin:/bin" \
    python3 -I "$repo/tests/pty-zsh" "$2")
}

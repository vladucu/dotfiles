# Render the source state into a temp dir, reading no secret and leaving the
# live home alone. Sourced by scripts/verify and tests/run; the caller defines
# pass and fail.
#
#   render <dir>   writes <dir>/out, every rendered target and script
#   cm <args>      runs chezmoi against <dir>, as the render did
#
# A stub `op` answers every onepasswordRead with a placeholder, and encrypted
# files are skipped.

render_src=$(cd "$(dirname "${BASH_SOURCE[0]}")/../home" && pwd)

cm() {
  env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME \
    SHELDON_CONFIG_DIR="$render_dir/sheldon" SHELDON_DATA_DIR="$render_dir/sheldon-data" \
    HOME="$render_dir/home" chezmoi --config "$render_dir/chezmoi.toml" --persistent-state "$render_dir/state.boltdb" \
    --source "$render_src" --destination "$render_dir/home" --no-tty "$@" 2> >(grep -v 'config file template has changed' >&2)
}

render() {
  render_dir=$1
  local src=$render_src ok=0
  mkdir -p "$render_dir/home" "$render_dir/out" "$render_dir/sheldon"

  # Templates run sheldon, which writes its lock file and plugin repos. The
  # render points it at a copy so it never touches the live home.
  if [[ -d $HOME/.local/share/sheldon ]]; then
    cp -cR "$HOME/.local/share/sheldon" "$render_dir/sheldon-data" 2>/dev/null ||
      cp -R "$HOME/.local/share/sheldon" "$render_dir/sheldon-data"
  fi

  cat >"$render_dir/op" <<'EOF'
#!/bin/sh
case "$1" in
  account) echo '[{"url":"stub.1password.com","email":"op@example.com","user_uuid":"USER","account_uuid":"verify"}]' ;;
  read) printf 'VERIFY-PLACEHOLDER' ;;
  *) echo 2.30.0 ;;
esac
EOF
  chmod +x "$render_dir/op"

  # encryption names the encrypted targets as chezmoi would write them; the
  # render excludes them, so gpg never runs.
  cat >"$render_dir/chezmoi.toml" <<EOF
encryption = "gpg"

[data]
name = "Verify"
email = "verify@example.com"
computer_name = "verify"
hostname = "verify"
smile = true
theme = "catppuccin-mocha"
onepassword_account = "verify"
gpg_recipient = "verify"
github_token = "VERIFY-PLACEHOLDER"

[onepassword]
command = "$render_dir/op"
EOF

  # The config template, then every target and script.
  # sheldon reads its config and its local plugin dir, ~/.local/share/shell.
  # A failure here shows up again in the full render below.
  cm execute-template --file "$src/private_dot_config/sheldon/plugins.toml.tmpl" >"$render_dir/sheldon/plugins.toml" 2>/dev/null || true
  mkdir -p "$render_dir/home/.local/share"
  cm apply --exclude=scripts,encrypted,externals "$render_dir/home/.local/share/shell" 2>/dev/null || true
  if cm execute-template --init --file "$src/.chezmoi.toml.tmpl" </dev/null >"$render_dir/out/chezmoi.toml"; then
    pass "render .chezmoi.toml.tmpl"
  else
    rm -f "$render_dir/out/chezmoi.toml"
    fail "render .chezmoi.toml.tmpl"
    ok=1
  fi
  if cm archive --exclude=encrypted,externals --refresh-externals=never --output "$render_dir/archive.tar" &&
    tar -xf "$render_dir/archive.tar" -C "$render_dir/out"; then
    pass "render $(tar -tf "$render_dir/archive.tar" | grep -cv '/$') targets and scripts"
  else
    fail "render targets"
    ok=1
    # Render what still renders, so one broken template hides no other check.
    cm --keep-going apply --exclude=encrypted,externals,scripts --refresh-externals=never >/dev/null 2>&1 || true
    cp -R "$render_dir/home/." "$render_dir/out"
  fi
  return $ok
}

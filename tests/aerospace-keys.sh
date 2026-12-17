#!/bin/bash
# The AeroSpace config parses, binds each chord once, and leaves the chords
# Hammerspoon binds to Hammerspoon. A chord bound in both fires in AeroSpace
# only, so the Hammerspoon key silently does nothing.
. "$(dirname "$0")/lib.bash"

toml=$out/.config/aerospace/aerospace.toml
lua=$out/.hammerspoon/init.lua

# One chord per line, modifiers sorted: "alt-ctrl-h" and "ctrl-alt-h" match.
chords=$(python3 -I - "$toml" <<'EOF'
import sys, tomllib
with open(sys.argv[1], "rb") as f:
    config = tomllib.load(f)
for key in config["mode"]["main"]["binding"]:
    *mods, k = key.split("-")
    print("-".join(sorted(mods) + [k]))
EOF
) || { bad "aerospace.toml parses"; finish; }
ok "aerospace.toml parses"

eq "no chord is bound twice in main mode" "$(sort <<<"$chords" | uniq -d)" ""

# A mode with no way out traps the keyboard until AeroSpace restarts.
trapped=$(python3 -I -c '
import sys, tomllib
modes = tomllib.load(open(sys.argv[1], "rb"))["mode"]
for name, mode in modes.items():
    esc = mode["binding"].get("esc", "")
    if name != "main" and "mode main" not in str(esc):
        print(name)' "$toml")
eq "esc returns to main from every mode" "$trapped" ""

workspaces=$(python3 -I -c 'import sys, tomllib; print(" ".join(tomllib.load(open(sys.argv[1], "rb"))["persistent-workspaces"]))' "$toml")
eq "workspaces 1-8 stay alive" "$workspaces" "1 2 3 4 5 6 7 8"

# hs.hotkey.bind({ 'alt' }, 'c', ...) -> alt-c, skipping commented-out lines.
hs_chord() {
  local key=${1##* } mods
  mods=$(tr -dc 'a-z,' <<<"${1% *}" | tr ',' '\n' | sort | paste -sd- -)
  case $key in
    '[') key=leftSquareBracket ;;
    ']') key=rightSquareBracket ;;
    "$backtick") key=backtick ;;
  esac
  printf '%s-%s\n' "$mods" "$key"
}
backtick=$(printf '\140')
hs_chords=$(grep -v '^ *--' "$lua" | grep -o "hs.hotkey.bind({[^}]*}, *'[^']*'" |
  sed -E "s/hs.hotkey.bind\(\{([^}]*)\}, *'(.*)'/\1 \2/" |
  while read -r line; do hs_chord "$line"; done)
eq "the test finds Hammerspoon's window keys" "$(grep -c '^alt-[^-]*$' <<<"$hs_chords")" 4
eq "AeroSpace leaves Hammerspoon's chords alone" "$(comm -12 <(sort -u <<<"$chords") <(sort -u <<<"$hs_chords"))" ""

finish

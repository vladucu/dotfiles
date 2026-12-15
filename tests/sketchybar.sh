#!/bin/bash
# SketchyBar: the bar redraws on the events AeroSpace triggers, takes its
# colours from the theme, and plugins/workspaces.sh puts each workspace on its
# monitor's display. The workspace script runs here against stub aerospace and
# sketchybar commands, so no GUI is needed.
. "$(dirname "$0")/lib.bash"

dir=$out/.config/sketchybar
rc=$dir/sketchybarrc
[[ -f $rc ]] || { bad "no rendered sketchybarrc"; finish; }

# Executable: SketchyBar runs the rc and each plugin directly.
for f in "$rc" "$dir"/plugins/{workspaces,front_app,battery,clock,icon_map}.sh; do
  [[ -x $f ]] || bad "not executable: ${f#"$out"/}"
done
ok "rc and plugins are executable"

# Every event AeroSpace triggers is declared and redraws the workspaces.
triggers=$(grep -o 'sketchybar --trigger [a-z_]*' "$repo/home/private_dot_config/aerospace/aerospace.toml" | awk '{print $3}' | sort -u)
eq "aerospace triggers" "$(printf '%s\n' "$triggers" | tr '\n' ' ')" "aerospace_focus_change aerospace_workspace_change "
subscribed=$(sed -n '/--subscribe workspaces/,/^$/p' "$rc")
for e in $triggers; do
  grep -q -- "--add event $e\b" "$rc" || bad "event not declared: $e"
  [[ $subscribed == *"$e"* ]] || bad "workspaces not subscribed to: $e"
done
ok "bar subscribes to each AeroSpace trigger"

# Colours: every 0x colour in the rc is an alpha byte plus a theme colour.
theme_rgb=$(sed -n 's/^ *catppuccin-mocha: *{\(.*\)}/\1/p' "$repo/home/.chezmoidata/themes.yaml" | grep -o '"[0-9a-f]\{6\}"' | tr -d '"')
stray=$(grep -o '0x[0-9a-fA-F]\{8\}' "$rc" | sort -u | while read -r c; do
  grep -qx "${c:4}" <<<"$theme_rgb" || echo "$c"
done)
eq "colours outside the theme" "$stray" ""
grep -q "0xff$(grep -A0 'catppuccin-mocha' "$repo/home/.chezmoidata/themes.yaml" | grep -o 'accent: "[0-9a-f]*"' | cut -d'"' -f2)" "$rc" &&
  ok "accent from the theme" || bad "accent from the theme"

# workspaces.sh against stubs: 1 and 2 on display 2, 1 focused; 4 and 6 on
# display 1, 6 visible; 3, 5, 7, 8 empty and hidden; 9 is not ours.
mkdir -p "$tmp/stub"
cat >"$tmp/stub/aerospace" <<'EOF'
#!/bin/bash
case $1 in
  list-workspaces) printf '%s\n' '1|2|true|true' '2|2|false|false' '3|2|false|false' \
    '4|1|false|false' '5|1|false|false' '6|1|false|true' '7|1|false|false' '8|1|false|false' '9|1|false|false' ;;
  list-windows) printf '%s\n' '1|Ghostty' '2|Zed' '2|Google Chrome' '2|Google Chrome' '4|WhatsApp' '9|Finder' ;;
esac
EOF
printf '#!/bin/bash\nprintf "%%s\\n" "$@" >"%s/sketchybar.args"\n' "$tmp" >"$tmp/stub/sketchybar"
chmod +x "$tmp/stub/aerospace" "$tmp/stub/sketchybar"
PATH="$tmp/stub:$PATH" FG=F MUTED=M ACCENT=A ACCENT_TINT=T SURFACE=S \
  bash "$dir/plugins/workspaces.sh" || bad "workspaces.sh exited non-zero"
args=$(tr '\n' ' ' <"$tmp/sketchybar.args" 2>/dev/null)
item() { sed -n "s/.*--set ws\.$1 \(.*\)/\1/p" <<<"$args" | sed 's/ --set .*//'; }
eq "ws.1 focused on display 2" "$(item 1 | grep -o 'drawing=on display=2 icon.color=A')" "drawing=on display=2 icon.color=A"
eq "ws.2 hidden with apps, one icon per app" "$(item 2 | grep -o 'display=2 icon.color=M.*label=:zed: :google_chrome:')" \
  "display=2 icon.color=M icon.padding_right=6 label=:zed: :google_chrome:"
eq "ws.3 empty, not drawn" "$(item 3)" "drawing=off display=2"
eq "ws.6 visible on display 1, a surface pill" "$(item 6 | grep -o 'display=1 icon.color=F\|background.color=S\|drawing=on$' | tr '\n' ' ')" "display=1 icon.color=F background.color=S drawing=on "
[[ $args == *"ws.9"* ]] && bad "ws.9 drawn" || ok "only workspaces 1-8"

finish

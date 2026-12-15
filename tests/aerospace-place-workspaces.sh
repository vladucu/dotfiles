#!/bin/bash
# aerospace-place-workspaces puts 1-3 on the external monitor and 4-6 on the
# built-in, keeps what each monitor showed, and does nothing on the laptop alone.
. "$(dirname "$0")/lib.bash"

script=$out/.local/bin/aerospace-place-workspaces

# A stub aerospace: list-monitors prints $MONITORS, every call is logged.
cat >"$tmp/aerospace" <<'STUB'
#!/bin/bash
echo "$*" >>"$LOG"
case "$1 $2" in
  "list-monitors "*) printf '%s\n' "$MONITORS" ;;
  "list-workspaces --focused") echo 2 ;;
  "list-workspaces --monitor") printf '2\n6\n' ;;
esac
STUB
chmod +x "$tmp/aerospace"

run() { : >"$tmp/log"; MONITORS=$1 LOG=$tmp/log AEROSPACE=$tmp/aerospace bash "$script"; grep -v '^list-' "$tmp/log"; }

eq "two monitors: 1-3 to the DELL, 4-6 to the built-in, then the shown workspaces back" \
  "$(run $'1|Built-in Retina Display\n2|DELL U3225QE')" \
  "$(printf 'move-workspace-to-monitor --workspace %s 2\n' 1 2 3
     printf 'move-workspace-to-monitor --workspace %s 1\n' 4 5 6
     printf 'workspace 6\nworkspace 2')"

eq "monitor order doesn't matter: the external is matched by name" \
  "$(run $'1|LG HDR 4K\n2|Built-in Retina Display' | head -1)" \
  "move-workspace-to-monitor --workspace 1 1"

eq "the laptop alone moves nothing" "$(run '1|Built-in Retina Display')" ""

finish

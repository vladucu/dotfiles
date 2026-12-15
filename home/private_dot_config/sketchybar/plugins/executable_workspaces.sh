#!/bin/bash
# Redraws the eight workspace items, in two steps:
#   1. On a workspace change (AeroSpace's FOCUSED_WORKSPACE and PREV_WORKSPACE)
#      or a click (`workspaces.sh click N`), restyle just those two items at
#      once, from what the last redraw cached: no aerospace query.
#   2. Redraw all eight from two aerospace queries, run in parallel, in one
#      sketchybar call. Each workspace goes to the display of the monitor it is
#      on (AeroSpace's NSScreen index is SketchyBar's display number) and shows
#      one icon per app.
# The sketchybarrc passes the theme's colours in the environment.

cache=${TMPDIR:-/tmp}/sketchybar-workspaces

# Appends one item's style to args. $1 workspace, $2 focused|visible|hidden,
# $3 on when it has windows; the full redraw adds $4 its display and $5 its icons.
args=()
style() {
  local number icons pill fill border pad=6 more=()
  case $2 in
    focused) number=$ACCENT icons=$FG pill=on fill=$ACCENT_TINT border=1 ;;
    visible) number=$FG icons=$FG pill=on fill=$SURFACE border=0 ;;
    *) number=$MUTED icons=$MUTED pill=off fill=$SURFACE border=0 ;;
  esac
  [[ $3 == on ]] || pad=10
  [[ $# -gt 3 ]] && more=(label="$5")
  args+=(--set "ws.$1" drawing=on ${4:+display="$4"} icon.color="$number" icon.padding_right="$pad"
    "${more[@]}" label.drawing="$3" label.color="$icons"
    background.color="$fill" background.border_width="$border" background.drawing="$pill")
}

# Fast path: per workspace, "monitor has-windows" from the last redraw.
if [[ $1 == click ]]; then
  read -r PREV_WORKSPACE 2>/dev/null <"$cache.focused"
  FOCUSED_WORKSPACE=$2
fi
if [[ $FOCUSED_WORKSPACE == [1-8] ]]; then
  mon=() has=()
  while read -r ws m h; do mon[ws]=$m has[ws]=$h; done 2>/dev/null <"$cache"
  echo "$FOCUSED_WORKSPACE" >"$cache.focused"
  style "$FOCUSED_WORKSPACE" focused "${has[FOCUSED_WORKSPACE]:-off}"
  prev=$PREV_WORKSPACE
  if [[ $prev == [1-8] && $prev != "$FOCUSED_WORKSPACE" ]]; then
    if [[ -n ${mon[prev]} && ${mon[prev]} != "${mon[FOCUSED_WORKSPACE]}" ]]; then
      style "$prev" visible "${has[prev]}"
    elif [[ ${has[prev]} == on ]]; then
      style "$prev" hidden on
    else
      args+=(--set "ws.$prev" drawing=off)
    fi
  fi
  sketchybar "${args[@]}"
  args=()
fi
[[ $1 == click ]] && exit

# One switch fires a burst (workspace change, focus change, front app): wait
# out the burst, and let only its last event query.
echo $$ >"$cache.latest"
sleep 0.05
read -r latest <"$cache.latest"
[[ $latest == "$$" ]] || exit 0

# Full redraw. Both queries start at once: windows on fd 3, workspaces below.
exec 3< <(aerospace list-windows --all --format '%{workspace}|%{app-name}')
monitor=() state=() apps=()
while IFS='|' read -r ws mon focused visible; do
  [[ $ws == [1-8] ]] || continue
  monitor[ws]=$mon state[ws]=hidden
  [[ $visible == true ]] && state[ws]=visible
  [[ $focused == true ]] && state[ws]=focused
done < <(aerospace list-workspaces --all --format '%{workspace}|%{monitor-appkit-nsscreen-screens-id}|%{workspace-is-focused}|%{workspace-is-visible}')

# One icon per app, in AeroSpace's window order.
# shellcheck source=/dev/null # the vendored icon map; __icon_map sets icon_result
. "$(dirname "$0")/icon_map.sh"
icon_result=${icon_result-}
while IFS='|' read -r ws app; do
  [[ $ws == [1-8] ]] || continue
  __icon_map "$app"
  [[ " ${apps[ws]} " == *" $icon_result "* ]] || apps[ws]+="${apps[ws]:+ }$icon_result"
done <&3

read -r latest <"$cache.latest"
[[ $latest == "$$" ]] || exit 0

lines=
for ws in 1 2 3 4 5 6 7 8; do
  has=on
  [[ -z ${apps[ws]} ]] && has=off
  lines+="$ws ${monitor[ws]:-0} $has"$'\n'
  [[ ${state[ws]} == focused ]] && echo "$ws" >"$cache.focused"
  if [[ -z ${monitor[ws]} || (${state[ws]} == hidden && $has == off) ]]; then
    args+=(--set "ws.$ws" drawing=off ${monitor[ws]:+display="${monitor[ws]}"})
    continue
  fi
  style "$ws" "${state[ws]}" "$has" "${monitor[ws]}" "${apps[ws]}"
done
printf '%s' "$lines" >"$cache.$$" && mv "$cache.$$" "$cache"
sketchybar "${args[@]}"

#!/bin/bash
# Redraws the eight workspace items from two aerospace queries, in one
# sketchybar call. Each workspace goes to the display of the monitor it is on
# (AeroSpace's NSScreen index is SketchyBar's display number) and shows one
# icon per app. The sketchybarrc passes the theme's colours in the environment.
# shellcheck source=/dev/null # the vendored icon map; __icon_map sets icon_result
. "$(dirname "$0")/icon_map.sh"
icon_result=${icon_result-}

monitor=() state=() apps=()
while IFS='|' read -r ws mon focused visible; do
  [[ $ws == [1-8] ]] || continue
  monitor[ws]=$mon state[ws]=hidden
  [[ $visible == true ]] && state[ws]=visible
  [[ $focused == true ]] && state[ws]=focused
done < <(aerospace list-workspaces --all --format '%{workspace}|%{monitor-appkit-nsscreen-screens-id}|%{workspace-is-focused}|%{workspace-is-visible}')

# One icon per app, in AeroSpace's window order.
while IFS='|' read -r ws app; do
  [[ $ws == [1-8] ]] || continue
  __icon_map "$app"
  [[ " ${apps[ws]} " == *" $icon_result "* ]] || apps[ws]+="${apps[ws]:+ }$icon_result"
done < <(aerospace list-windows --all --format '%{workspace}|%{app-name}')

args=()
for ws in 1 2 3 4 5 6 7 8; do
  item=(--set "ws.$ws")
  if [[ -z ${monitor[ws]} || (${state[ws]} == hidden && -z ${apps[ws]}) ]]; then
    args+=("${item[@]}" drawing=off ${monitor[ws]:+display="${monitor[ws]}"})
    continue
  fi
  case ${state[ws]} in
    focused) number=$ACCENT icons=$FG pill=on fill=$ACCENT_TINT border=1 ;;
    visible) number=$FG icons=$FG pill=on fill=$SURFACE border=0 ;;
    *) number=$MUTED icons=$MUTED pill=off fill=$SURFACE border=0 ;;
  esac
  pad=6 has_apps=on
  [[ -z ${apps[ws]} ]] && pad=10 has_apps=off
  args+=("${item[@]}" drawing=on display="${monitor[ws]}"
    icon.color="$number" icon.padding_right="$pad"
    label="${apps[ws]}" label.drawing="$has_apps" label.color="$icons"
    background.color="$fill" background.border_width="$border" background.drawing="$pill")
done
sketchybar "${args[@]}"

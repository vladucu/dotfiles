#!/bin/bash
# Battery level as a Nerd Font gauge and a percentage; red below 20 % unplugged.
batt=$(pmset -g batt)
[[ $batt =~ ([0-9]+)% ]] || { sketchybar --set "$NAME" drawing=off; exit 0; }
pct=${BASH_REMATCH[1]}

if [[ $batt == *"AC Power"* ]]; then icon=󰂄
elif ((pct >= 90)); then icon=󰁹
elif ((pct >= 70)); then icon=󰂀
elif ((pct >= 50)); then icon=󰁾
elif ((pct >= 30)); then icon=󰁼
elif ((pct >= 10)); then icon=󰁺
else icon=󰂃
fi
low=off
[[ $batt != *"AC Power"* ]] && ((pct < 20)) && low=on

sketchybar --set "$NAME" drawing=on icon="$icon" label="$pct%" \
  icon.highlight=$low label.highlight=$low

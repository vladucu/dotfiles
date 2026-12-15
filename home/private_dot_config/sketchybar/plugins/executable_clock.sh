#!/bin/bash
# Day and 24-hour time, as the menu bar showed them: "Tue 16 Dec  14:05".
sketchybar --set "$NAME" label="$(date '+%a %-d %b  %H:%M')"

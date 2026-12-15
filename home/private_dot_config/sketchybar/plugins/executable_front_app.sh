#!/bin/bash
# The front app's icon and name. front_app_switched passes the name in INFO;
# the first draw asks AeroSpace.
# shellcheck source=/dev/null # the vendored icon map; __icon_map sets icon_result
. "$(dirname "$0")/icon_map.sh"
icon_result=${icon_result-}
app=${INFO:-$(aerospace list-windows --focused --format '%{app-name}' 2>/dev/null)}
__icon_map "$app"
sketchybar --set "$NAME" drawing="$([[ -n $app ]] && echo on || echo off)" \
  icon="$icon_result" label="$app"

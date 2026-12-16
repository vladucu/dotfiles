#!/bin/bash
# The preference scripts pin single keys with `defaults write`, never a whole
# domain: Rex keeps its window frames and sessions in the same plist. Each
# value is the one the app's own Settings writes for that choice.
. "$(dirname "$0")/lib.bash"

scripts=$out/.chezmoiscripts/darwin

# Stubs log every call, so the scripts touch no real preference.
mkdir "$tmp/stub"
for cmd in defaults osascript killall; do
  printf '#!/bin/sh\necho "%s $*" >>"$LOG"\n' "$cmd" >"$tmp/stub/$cmd"
done
printf '#!/bin/sh\nexit "${RUNNING:-1}"\n' >"$tmp/stub/pgrep"
chmod +x "$tmp/stub"/*

run() { LOG=$tmp/log.$1 PATH="$tmp/stub:/usr/bin:/bin" bash "$scripts"/*"$1".sh >"$tmp/out.$1" 2>&1 && cat "$tmp/log.$1"; }

eq "Rex: the pointer's display and Option as left-Alt, nothing else" "$(run preferences-rex)" \
  "defaults write com.superlogical.rex Workspace.quickTerminalDisplay -string containingPointer
defaults write com.superlogical.rex Workspace.terminalOptionKeyBehavior -string leftActsAsAlt"
eq "Rex: no restart notice while it is quit" "$(grep -c 'Quit and reopen' "$tmp/out.preferences-rex")" 0
RUNNING=0 run preferences-rex >/dev/null
eq "Rex: a restart notice while it runs" "$(grep -c 'Quit and reopen' "$tmp/out.preferences-rex")" 1

# SketchyBar is parked (.sketchybar false), so the menu bar shows always.
eq "menu bar: shown always, then the change announced" "$(run preferences-menu-bar | sed 's/osascript .*/osascript/')" \
  "defaults write NSGlobalDomain _HIHideMenuBar -bool false
defaults write com.apple.controlcenter AutoHideMenuBarOption -int 3
osascript"
eq "menu bar: the notification it posts" "$(grep -o 'AppleInterfaceMenuBarHidingChangedNotification' "$tmp/log.preferences-menu-bar")" AppleInterfaceMenuBarHidingChangedNotification

# AeroSpace is in packages.yaml, so separate Spaces per display go off.
eq "aerospace: one Space across displays, windows grouped by app" "$(run preferences-aerospace | grep -v '^defaults read')" \
  "defaults write com.apple.spaces spans-displays -bool true
defaults write com.apple.dock expose-group-apps -bool true
killall Dock"
eq "aerospace: asks for a logout when the setting changes" "$(grep -c 'Log out' "$tmp/out.preferences-aerospace")" 1

finish

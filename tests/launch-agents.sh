#!/bin/bash
# vstack's upstream watch runs daily from launchd. Its plist is valid and runs
# the script on schedule; the loader boots out any old copy, then bootstraps.
. "$(dirname "$0")/lib.bash"

label=io.vstack.upstream-watch
plist=$out/Library/LaunchAgents/$label.plist
key() { plutil -extract "$1" raw -o - "$plist" 2>&1; }

if plutil -lint "$plist" >/dev/null; then ok "plist: lints"; else bad "plist: plutil -lint $(plutil -lint "$plist")"; fi
eq "plist: label" "$(key Label)" "$label"
eq "plist: program" "$(key ProgramArguments.0)" "$DOTFILES_RENDER/home/code/github.com/vladucu/vstack/scripts/upstream-watch"
eq "plist: daily at 09:00" "$(key StartCalendarInterval.Hour):$(key StartCalendarInterval.Minute)" "9:0"
eq "plist: not at load" "$(key RunAtLoad)" false

mkdir "$tmp/stub"
cat >"$tmp/stub/launchctl" <<'STUB'
#!/bin/sh
echo "launchctl $*" >>"$LOG"
[ "$1" != bootout ] || exit 3
STUB
chmod +x "$tmp/stub/launchctl"
LOG=$tmp/log HOME=/h PATH="$tmp/stub:/usr/bin:/bin" bash "$out"/.chezmoiscripts/darwin/*load-upstream-watch.sh >"$tmp/out" 2>&1 ||
  bad "loader: exits $?: $(cat "$tmp/out")"
eq "loader: boots out, then bootstraps, past a not-loaded error" "$(cat "$tmp/log")" \
  "launchctl bootout gui/$(id -u)/$label
launchctl bootstrap gui/$(id -u) /h/Library/LaunchAgents/$label.plist"

finish

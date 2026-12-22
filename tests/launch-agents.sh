#!/bin/bash
# Each LaunchAgent's plist is valid and runs its script on schedule; its loader
# boots out any old copy, then bootstraps.
. "$(dirname "$0")/lib.bash"

mkdir "$tmp/stub"
cat >"$tmp/stub/launchctl" <<'STUB'
#!/bin/sh
echo "launchctl $*" >>"$LOG"
[ "$1" != bootout ] || exit 3
STUB
chmod +x "$tmp/stub/launchctl"

# agent LABEL LOADER PROGRAM HOUR:MINUTE
agent() {
  local label=$1 loader=$2 program=$3 at=$4
  local plist=$out/Library/LaunchAgents/$label.plist
  key() { plutil -extract "$1" raw -o - "$plist" 2>&1; }

  if plutil -lint "$plist" >/dev/null; then ok "$label plist: lints"; else bad "$label plist: plutil -lint $(plutil -lint "$plist")"; fi
  eq "$label plist: label" "$(key Label)" "$label"
  local i args=()
  for ((i = 0; i < $(key ProgramArguments); i++)); do args+=("$(key "ProgramArguments.$i")"); done
  eq "$label plist: program" "${args[*]}" "$program"
  eq "$label plist: daily at $at" "$(key StartCalendarInterval.Hour):$(key StartCalendarInterval.Minute)" "$at"

  rm -f "$tmp/log"
  LOG=$tmp/log HOME=/h PATH="$tmp/stub:/usr/bin:/bin" bash "$out"/.chezmoiscripts/darwin/*"$loader".sh >"$tmp/out" 2>&1 ||
    bad "$label loader: exits $?: $(cat "$tmp/out")"
  eq "$label loader: boots out, then bootstraps, past a not-loaded error" "$(cat "$tmp/log")" \
    "launchctl bootout gui/$(id -u)/$label
launchctl bootstrap gui/$(id -u) /h/Library/LaunchAgents/$label.plist"
}

h=$DOTFILES_RENDER/home
agent io.vstack.upstream-watch load-upstream-watch "$h/code/github.com/vladucu/vstack/scripts/upstream-watch" 9:0
eq "io.vstack.upstream-watch plist: not at load" \
  "$(plutil -extract RunAtLoad raw -o - "$out/Library/LaunchAgents/io.vstack.upstream-watch.plist")" false
agent com.vladucu.ultimate-backup-sync load-ultimate-backup-sync "/bin/bash $h/.ultimate/backup-sync/sync.sh" 3:30

# Without its bucket file, each backup script stops before touching AWS, and says why.
for script in sync setup-bucket; do
  mkdir -p "$tmp/$script"
  cp "$out/.ultimate/backup-sync/$script.sh" "$tmp/$script/"
  got=$(PATH="$tmp/stub:/usr/bin:/bin" bash "$tmp/$script/$script.sh" 2>&1)
  eq "$script.sh: exits 1 without a bucket file" "$?" 1
  [[ $got == *"no bucket name"* ]] && ok "$script.sh: names the missing bucket file" || bad "$script.sh: said '$got'"
done

finish

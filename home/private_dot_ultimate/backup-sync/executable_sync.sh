#!/bin/bash
# Daily: sync Claude Code, Pi and Codex sessions and every Ultimate project's backups/ to S3, and a consistent snapshot of each Pi Roam session. Weekly (Sunday, or FORCE_SNAPSHOT=1): consistent snapshots of the old Ultimate app's live databases.
set -euo pipefail
export PATH=/opt/homebrew/bin:/usr/bin:/bin
export AWS_PROFILE=${AWS_PROFILE:-agent-history-sync}

DIR="$(cd "$(dirname "$0")" && pwd)"
[ -s "$DIR/bucket" ] || { echo "$0: no bucket name in $DIR/bucket; write it there (one line) first" >&2; exit 1; }
BUCKET=$(cat "$DIR/bucket")
PROJECTS="$HOME/.ultimate/projects"
LOG="$DIR/sync.log"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
exec >>"$LOG" 2>&1
echo "== $(date -u +%FT%TZ) start"

fail=0
for home in "$PROJECTS"/*/; do
  name=$(jq -r .name "$home/project.json" 2>/dev/null || basename "$home")
  if [ -d "$home/backups" ]; then
    aws s3 sync "$home/backups" "s3://$BUCKET/ultimate/$name/backups" --only-show-errors --no-progress || { echo "FAIL sync $name"; fail=1; }
  fi
  if [ "$(date +%u)" = 7 ] || [ "${FORCE_SNAPSHOT:-}" = 1 ]; then
    day=$(date -u +%F)
    for db in state trace; do
      [ -f "$home/$db.sqlite" ] || continue
      out="$TMP/$db.sqlite"
      if sqlite3 "$home/$db.sqlite" ".timeout 30000" ".backup '$out'" && zstd -q -T0 -10 --rm "$out" -o "$out.zst" \
        && aws s3 cp "$out.zst" "s3://$BUCKET/ultimate/$name/live/$day/$db.sqlite.zst" --only-show-errors --no-progress; then
        rm -f "$out.zst"
      else
        echo "FAIL snapshot $name/$db"; fail=1; rm -f "$out" "$out.zst"
      fi
    done
  fi
done

for src in claude-code:.claude/projects pi:.pi/agent/sessions codex:.codex/sessions; do
  dir="$HOME/${src#*:}"
  [ -d "$dir" ] || continue
  aws s3 sync "$dir" "s3://$BUCKET/${src%%:*}" --only-show-errors --no-progress || { echo "FAIL sync ${src%%:*}"; fail=1; }
done

# Pi Roam keeps one live database per session, workers/<session id>/store.sqlite.
# Only those are read. The rest of its folder stays out, as it holds sign-ins,
# keys and a browser profile. So session names and project memories, which are in
# server/store.sqlite beside the sign-ins, are not backed up.
# Each snapshot takes its store's last write as its own time, so `aws s3 sync`
# skips a session that hasn't changed since its last upload.
mkdir "$TMP/pi-roam"
for db in "$HOME/Library/Application Support/Pi/pis/default/workers"/*/store.sqlite; do
  [ -f "$db" ] || continue
  id=$(basename "$(dirname "$db")")
  out="$TMP/$id.sqlite"
  changed=$db
  [ -s "$db-wal" ] && [ "$db-wal" -nt "$db" ] && changed=$db-wal
  if ! { touch -r "$changed" "$TMP/changed" && sqlite3 "$db" ".timeout 30000" ".backup '$out'" \
    && zstd -q -T0 -10 --rm "$out" -o "$TMP/pi-roam/$id.sqlite.zst" && touch -r "$TMP/changed" "$TMP/pi-roam/$id.sqlite.zst"; }; then
    echo "FAIL snapshot pi-roam/$id"; fail=1; rm -f "$out" "$TMP/pi-roam/$id.sqlite.zst"
  fi
done
aws s3 sync "$TMP/pi-roam" "s3://$BUCKET/pi-roam/sessions" --only-show-errors --no-progress || { echo "FAIL sync pi-roam"; fail=1; }

echo "== $(date -u +%FT%TZ) done fail=$fail"
exit $fail

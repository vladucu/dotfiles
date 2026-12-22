#!/bin/bash
# Daily: sync Claude Code, Pi and Codex sessions and every Ultimate project's backups/ to S3. Weekly (Sunday, or FORCE_SNAPSHOT=1): consistent snapshots of live databases.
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

echo "== $(date -u +%FT%TZ) done fail=$fail"
exit $fail

#!/bin/bash
# Daily: sync Claude Code, Pi and Codex sessions and every Ultimate project's backups/ to S3, a consistent snapshot of each Pi Roam session, and Pi Roam's project memories and session names. Weekly (Sunday, or FORCE_SNAPSHOT=1): consistent snapshots of the old Ultimate app's live databases.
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
# Of the rest of its folder only the two exports below leave this machine, as it
# holds sign-ins, keys and a browser profile.
# Each snapshot takes its store's last write as its own time, so `aws s3 sync`
# skips a session that hasn't changed since its last upload.
PI_ROAM="$HOME/Library/Application Support/Pi/pis/default"
mkdir "$TMP/pi-roam"
for db in "$PI_ROAM/workers"/*/store.sqlite; do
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

# Project memories and session names are in server/store.sqlite, beside sign-ins
# and stored secrets. So that store is never copied: each query names the columns
# it takes, and only its rows are written, as JSON. These tables are Pi Roam's own
# and an update may change them. Every column is qualified, as SQLite reads an
# unknown "name" as a string and an unknown t.name as an error.
#
# export_pi NAME QUERY: upload the rows as pi-roam/NAME.json. Every field should
# hold something. Where one doesn't, the export fails but is uploaded; where no row
# is whole, or there is none, the last good one stays in the bucket.
export_pi() {
  local out="$TMP/$1.json" whole='map(all(.[]; . != null and . != ""))'
  if ! { sqlite3 -readonly -json -cmd ".timeout 30000" "$PI_ROAM/server/store.sqlite" "$2" | jq . >"$out" \
    && jq -e "$whole | any" "$out" >/dev/null; }; then
    echo "FAIL export pi-roam/$1: nothing usable, not uploaded"; fail=1; return
  fi
  jq -e "$whole | all" "$out" >/dev/null || { echo "FAIL export pi-roam/$1: some rows lack a field"; fail=1; }
  aws s3 cp "$out" "s3://$BUCKET/pi-roam/$1.json" --only-show-errors --no-progress || { echo "FAIL upload pi-roam/$1"; fail=1; }
}
# A session or an @ultimate outside any project sits in the root workspace, the one without a parent.
project="case project.parent when '' then '(no project)' else project.name end as project"
if [ -d "$PI_ROAM" ]; then
  export_pi memories "select $project, memory.slug, memory.kind, memory.line, memory.body,
      strftime('%Y-%m-%dT%H:%M:%SZ', memory.updated / 1000, 'unixepoch') as updated
    from \"ultimate.agent.store:ultimate.agent.memories\" memory
    left join \"ultimate.agent.store:ultimate.agent.standings\" agent on agent.standing = memory.standing
    left join \"pi.things.store:pi.things.workspaces\" project on project.workspace = agent.project
    order by project.name, memory.slug"
  # `session` is the name of the snapshot, sessions/<session>.sqlite.zst.
  export_pi session-names "select distinct agent.session, session.name, $project
    from \"pi.sessions.store:pi.sessions.agents\" agent
    left join \"pi.things.store:pi.things.workspaces\" session on session.workspace = agent.session
    left join \"pi.things.store:pi.things.workspaces\" project on project.workspace = session.parent
    order by agent.session"
fi

echo "== $(date -u +%FT%TZ) done fail=$fail"
exit $fail

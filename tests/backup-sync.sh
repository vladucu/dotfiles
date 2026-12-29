#!/bin/bash
# The nightly backup uploads a readable snapshot of each Pi Roam session, and
# nothing else from Pi Roam's folder, which also holds sign-ins and keys.
. "$(dirname "$0")/lib.bash"

for tool in zstd jq; do
  PATH=/opt/homebrew/bin:/usr/bin:/bin command -v $tool >/dev/null || { skip "no $tool"; finish; }
done

# `aws s3 sync|cp SRC s3://BUCKET/KEY` copies into $S3/KEY.
mkdir "$tmp/stub"
cat >"$tmp/stub/aws" <<'STUB'
#!/bin/bash
[[ $1 == s3 && $4 == s3://test-bucket/* ]] || exit 1
to=$S3/${4#s3://test-bucket/}
mkdir -p "$(dirname "$to")"
case $2 in
  sync) mkdir -p "$to" && cp -Rp "$3/." "$to/" ;;
  cp) cp "$3" "$to" ;;
esac
STUB
chmod +x "$tmp/stub/aws"

# backup HOME: run the script there against the stub, uploading into HOME/s3.
# The script sets its own PATH, so the stub goes in front of that.
backup() {
  mkdir -p "$1/s3"
  printf 'test-bucket\n' >"$1/.ultimate/backup-sync/bucket"
  sed -i '' "s|^export PATH=|&$tmp/stub:|" "$1/.ultimate/backup-sync/sync.sh"
  env -i HOME="$1" S3="$1/s3" FORCE_SNAPSHOT=1 /bin/bash "$1/.ultimate/backup-sync/sync.sh"
}
uploads() { (cd "$1/s3" && find . -type f | sed 's|^\./||' | sort); }

home=$(home_from .ultimate/backup-sync/sync.sh)
pi="$home/Library/Application Support/Pi/pis/default"
mkdir -p "$pi"/{server,ssh,rolandkakonyi.browser/profile} "$pi"/workers/{live,idle,no-store}
for f in ssh/id_ed25519 rolandkakonyi.browser/profile/Cookies port.json; do echo secret >"$pi/$f"; done
for db in server/store server/search workers/live/store workers/idle/store; do
  sqlite3 "$pi/$db.sqlite" "pragma journal_mode=wal; create table entries (record text); insert into entries values ('$db')" >/dev/null
done
# The live store is open while the backup runs, its newest row only in the WAL.
exec 3> >(sqlite3 "$pi/workers/live/store.sqlite" >"$tmp/live")
echo "pragma wal_autocheckpoint=0; insert into entries values ('in the wal'); select 'written';" >&3
for ((i = 0; i < 100; i++)); do grep -q written "$tmp/live" && break; sleep 0.1; done
[[ -s $pi/workers/live/store.sqlite-wal ]] || bad "the live store has no WAL"
touch -t 202601020304 "$pi/workers/idle/store.sqlite"

# The other sources: one file each, and one of the old app's databases.
mkdir -p "$home"/.claude/projects "$home"/.pi/agent/sessions "$home"/.codex/sessions "$home/.ultimate/projects/p1/backups"
touch "$home"/.claude/projects/a "$home"/.pi/agent/sessions/b "$home"/.codex/sessions/c "$home/.ultimate/projects/p1/backups/d"
echo '{"name":"old"}' >"$home/.ultimate/projects/p1/project.json"
sqlite3 "$home/.ultimate/projects/p1/state.sqlite" "create table t (x)"

backup "$home"
eq "exits 0" "$?" 0
exec 3>&-
eq "uploads the sessions and the other sources, nothing else" "$(uploads "$home" | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}/DAY/')" "claude-code/a
codex/c
pi-roam/sessions/idle.sqlite.zst
pi-roam/sessions/live.sqlite.zst
pi/b
ultimate/old/backups/d
ultimate/old/live/DAY/state.sqlite.zst"

# rows SESSION: check its uploaded snapshot, then print what it holds.
rows() {
  PATH=/opt/homebrew/bin:/usr/bin:/bin zstd -qdf "$home/s3/pi-roam/sessions/$1.sqlite.zst" -o "$tmp/$1.sqlite" &&
    sqlite3 "$tmp/$1.sqlite" "pragma integrity_check; select record from entries"
}
eq "a live session opens, with the row that was only in the WAL" "$(rows live 2>&1)" "ok
workers/live/store
in the wal"
eq "an idle session opens" "$(rows idle 2>&1)" "ok
workers/idle/store"
eq "a snapshot is dated by its store's last write, so sync skips it unchanged" \
  "$(stat -f %Sm -t %Y%m%d%H%M "$home/s3/pi-roam/sessions/idle.sqlite.zst")" 202601020304

# One broken store fails the run and stops no other.
echo "not a database, but long enough to be read as one" >"$pi/workers/idle/store.sqlite"
rm -rf "$home/s3"
backup "$home"
eq "a broken store: exits 1" "$?" 1
eq "a broken store: the others are still uploaded" "$(uploads "$home" | grep pi-roam)" "pi-roam/sessions/live.sqlite.zst"
grep -q "FAIL snapshot pi-roam/idle" "$home/.ultimate/backup-sync/sync.log" && ok "a broken store: the log names it" || bad "a broken store: not in the log"

# A Mac without Pi Roam.
rm -rf "$home"
home=$(home_from .ultimate/backup-sync/sync.sh)
mkdir -p "$home/.claude/projects"
touch "$home/.claude/projects/a"
backup "$home"
eq "without Pi Roam: exits 0" "$?" 0
eq "without Pi Roam: the other sources are uploaded" "$(uploads "$home")" "claude-code/a"

finish

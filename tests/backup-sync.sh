#!/bin/bash
# The nightly backup uploads a readable snapshot of each Pi Roam session, and
# from Pi Roam's server store only the project memories and session names: that
# folder also holds sign-ins and keys.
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
for db in server/search workers/live/store workers/idle/store; do
  sqlite3 "$pi/$db.sqlite" "pragma journal_mode=wal; create table entries (record text); insert into entries values ('$db')" >/dev/null
done
# The server store, with the columns of Pi Roam's tables that matter here: a
# project and a session in it, a session outside any project, and next to them
# what must stay on this machine. FAKE marks that.
server=$pi/server/store.sqlite
server_store() {
  rm -f "$server"*
  sqlite3 "$server" >/dev/null <<'SQL'
pragma journal_mode=wal;
create table "pi.things.store:pi.things.workspaces" ("workspace" text primary key, "kind" text not null, "name" text not null, "madeBy" text not null, "parent" text not null, "summary" text not null) strict, without rowid;
insert into "pi.things.store:pi.things.workspaces" values
  ('root', 'pi.things.pi', 'Pi', 'FAKE', '', 'FAKE'),
  ('p1', 'pi.coding.project', 'dotfiles', 'FAKE', 'root', 'FAKE'),
  ('live', 'pi.sessions.session', 'Fix the "prompt"', 'FAKE', 'p1', 'FAKE'),
  ('idle', 'pi.sessions.session', 'Loose', 'FAKE', 'root', 'FAKE');
create table "pi.sessions.store:pi.sessions.agents" ("agentThing" text primary key, "session" text not null, "model" text not null, "location" text not null) strict, without rowid;
insert into "pi.sessions.store:pi.sessions.agents" values ('a1', 'live', 'FAKE', 'FAKE'), ('a2', 'idle', 'FAKE', 'FAKE');
create table "ultimate.agent.store:ultimate.agent.standings" ("standing" text primary key, "project" text not null, "session" text not null) strict, without rowid;
insert into "ultimate.agent.store:ultimate.agent.standings" values ('s1', 'p1', 'FAKE');
create table "ultimate.agent.store:ultimate.agent.memories" ("standing" text not null, "slug" text not null, "kind" text not null, "line" text not null, "body" text not null, "source" text not null, "updated" integer not null, primary key ("standing", "slug")) strict, without rowid;
insert into "ultimate.agent.store:ultimate.agent.memories" values ('s1', 'use-git', 'fact', 'Use git', 'Not jj.' || char(10) || 'Ever.', 'FAKE', 1767323045000);
create table "pi.sign-in.sign-ins:pi.sign-in.sign-ins" ("signIn" text primary key, "hash" text not null) strict, without rowid;
insert into "pi.sign-in.sign-ins:pi.sign-in.sign-ins" values ('FAKE', 'FAKE');
create table "pi.secrets.encrypted-value-store:pi.secrets.encrypted-values" ("token" text primary key, "ciphertext" text not null) strict, without rowid;
insert into "pi.secrets.encrypted-value-store:pi.secrets.encrypted-values" values ('FAKE', 'FAKE');
SQL
}
server_store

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
pi-roam/memories.json
pi-roam/session-names.json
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

eq "the memories, with their project" "$(jq -c '.[]' "$home/s3/pi-roam/memories.json")" \
  '{"project":"dotfiles","slug":"use-git","kind":"fact","line":"Use git","body":"Not jj.\nEver.","updated":"2026-01-02T03:04:05Z"}'
eq "each session's name and project" "$(jq -c '.[]' "$home/s3/pi-roam/session-names.json")" \
  '{"session":"idle","name":"Loose","project":"(no project)"}
{"session":"live","name":"Fix the \"prompt\"","project":"dotfiles"}'
# The session snapshots are compressed, so look inside those too.
fakes() { find "$1/s3" -type f -exec sh -c 'PATH=/opt/homebrew/bin:$PATH; case $1 in *.zst) zstd -qdc "$1" ;; *) cat "$1" ;; esac' _ {} \; | grep -ac FAKE; }
eq "no sign-in, secret or other field of the server store is uploaded" "$(fakes "$home")" 0

# changed WHAT SQL UPLOADED LOGGED: after SQL, the run fails and says LOGGED, the
# session snapshots still go up, and of the exports only UPLOADED replace theirs.
changed() {
  server_store
  [[ -z $2 ]] || sqlite3 "$server" "$2" || bad "$1: the test's SQL failed"
  rm -rf "$home/s3" "$home/.ultimate/backup-sync/sync.log"
  mkdir -p "$home/s3/pi-roam"
  echo old | tee "$home/s3/pi-roam/memories.json" >"$home/s3/pi-roam/session-names.json"
  [[ -n $2 ]] || rm -f "$server"*
  backup "$home"
  eq "$1: exits 1" "$?" 1
  eq "$1: replaces only what is good" "$(cd "$home/s3/pi-roam" && grep -Lx old ./*.json | tr '\n' ' ')" "$3"
  eq "$1: the sessions are still uploaded" "$(uploads "$home" | grep -c pi-roam/sessions/)" 2
  eq "$1: the log says so" "$(grep '^FAIL' "$home/.ultimate/backup-sync/sync.log")" "$4"
}
unusable='nothing usable, not uploaded'
memories='"ultimate.agent.store:ultimate.agent.memories"'
changed "no memories" "delete from $memories" "./session-names.json " "FAIL export pi-roam/memories: $unusable"
changed "a renamed column" "alter table $memories rename column line to summary" "./session-names.json " "FAIL export pi-roam/memories: $unusable"
changed "a renamed table" 'alter table "pi.sessions.store:pi.sessions.agents" rename to agents' "./memories.json " "FAIL export pi-roam/session-names: $unusable"
changed "names moved elsewhere" "update \"pi.things.store:pi.things.workspaces\" set name = '' where kind = 'pi.sessions.session'" "./memories.json " "FAIL export pi-roam/session-names: $unusable"
changed "one session without its workspace" "insert into \"pi.sessions.store:pi.sessions.agents\" values ('a3', 'lost', '', '')" "./memories.json ./session-names.json " \
  "FAIL export pi-roam/session-names: some rows lack a field"
changed "no server store" "" "" "FAIL export pi-roam/memories: $unusable
FAIL export pi-roam/session-names: $unusable"
server_store

# One broken store fails the run and stops no other.
echo "not a database, but long enough to be read as one" >"$pi/workers/idle/store.sqlite"
rm -rf "$home/s3"
backup "$home"
eq "a broken store: exits 1" "$?" 1
eq "a broken store: the others are still uploaded" "$(uploads "$home" | grep pi-roam/sessions/)" "pi-roam/sessions/live.sqlite.zst"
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

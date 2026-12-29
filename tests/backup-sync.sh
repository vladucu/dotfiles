#!/bin/bash
# The nightly backup uploads a readable snapshot of each Pi Roam session, and
# from Pi Roam's server store only the project memories, session names, documents
# and automations: that folder also holds sign-ins and keys. The files attached
# to chats go up as they are.
. "$(dirname "$0")/lib.bash"

for tool in zstd jq; do
  PATH=/opt/homebrew/bin:/usr/bin:/bin command -v $tool >/dev/null || { skip "no $tool"; finish; }
done

# `aws s3 sync|cp SRC s3://BUCKET/KEY` copies into $S3/KEY, following links as aws does.
mkdir "$tmp/stub"
cat >"$tmp/stub/aws" <<'STUB'
#!/bin/bash
[[ $1 == s3 && $4 == s3://test-bucket/* ]] || exit 1
to=$S3/${4#s3://test-bucket/}
mkdir -p "$(dirname "$to")"
case $2 in
  sync)
    mkdir -p "$to"
    if [[ " $* " == *" --no-follow-symlinks "* ]]; then cp -Rp "$3/." "$to/" && find "$to" -type l -delete; else cp -RLp "$3/." "$to/"; fi ;;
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

home=$(home_from .ultimate/backup-sync/sync.sh .ultimate/backup-sync/document-text.jq)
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
create table "pi.things.store:pi.things.things" ("thing" text primary key, "kind" text not null, "name" text not null, "madeBy" text not null, "madeAt" integer not null) strict, without rowid;
insert into "pi.things.store:pi.things.things" values
  ('d1', 'pi.markdown-documents.document', 'Plan', 'FAKE', 1767323045000),
  ('d2', 'pi.markdown-documents.document', 'Empty', 'FAKE', 1767323045000),
  ('x1', 'pi.mcp.server', 'FAKE', 'FAKE', 1767323045000);
create table "pi.things.store:pi.things.places" ("thing" text primary key, "workspace" text not null, "kind" text not null) strict, without rowid;
insert into "pi.things.store:pi.things.places" values
  ('d1', 'live', 'pi.markdown-documents.document'), ('d2', 'p1', 'pi.markdown-documents.document'), ('x1', 'root', 'pi.mcp.server');
-- Two documents as Pi Roam stores their text, beside another plugin's. d1's snapshot is "Hi 😀 old", its characters
-- numbered in UTF-16 units; the log then deletes "old" and types "new" in two goes, the second after a character that
-- is deleted by then, gives the characters new ids and replaces "Hi". Its first row is in the snapshot already.
create table chord_documents (id integer primary key, owner text not null, namespace text not null, kind text not null, key text not null, retired_at integer, version integer not null) strict;
insert into chord_documents values
  (1, 'o', 'chord', 'pi.markdown-documents.text-log', 'd1', null, 1), (2, 'o', 'chord', 'pi.markdown-documents.text-snapshot', 'd1', null, 1),
  (3, 'o', 'chord', 'pi.markdown-documents.text-log', 'd2', null, 1), (4, 'o', 'chord', 'pi.markdown-documents.text-snapshot', 'd2', null, 1),
  (5, 'o', 'chord', 'pi.markdown-documents.text-log', 'gone', 1767323045000, 1), (6, 'o', 'chord', 'pi.mcp.servers', 'x1', null, 1);
create table chord_revisions (document_id integer not null, seq integer not null, kind text not null, version integer not null, content text not null, primary key (document_id, seq)) strict, without rowid;
insert into chord_revisions values
  (1, 1, 'base', 1, '{"lineage":"FAKE","first":0,"rows":[]}'),
  (1, 2, 'base', 1, '{"lineage":"L1","first":0,"rows":[[1,1,1,"FAKE"]]}'),
  (1, 3, 'delta', 1, '[["p",["rows"],1,0,[[0,2,1,1,[[4,"0.0",6,"0.0",8,3],[2,"0.0",5,"1.0",0,"n"]]]]]]'),
  (1, 4, 'delta', 1, '[["p",["rows"],2,0,[[0,3,1,2,[[0,"1.0",0,"e?"]]],[0,4,1,3,[[4,"1.0",2,"1.0",2,1],[0,"1.0",2,"w"]]]]]]'),
  (1, 5, 'delta', 1, '[["s",["lineage"],"L2"],["p",["rows"],4,0,[[2,5,"L2"],[3,6,1]]]]'),
  (1, 6, 'delta', 1, '[["p",["rows"],6,0,[[0,7,2,1,[[4,"0.0",0,"0.0",1,2],[2,null,0,"2.0",0,"\"Hey\"\n"]]]]]]'),
  (2, 1, 'base', 1, '{"lineage":"L1","counter":1,"clients":1,"text":"Hi 😀 old","ids":{"bunchIds":["0.0"],"signedCounts":[9],"startCounterDeltas":[],"startCounterValues":[]},"members":[[1,"FAKE",0,1]]}'),
  (3, 1, 'base', 1, '{"lineage":"L1","first":0,"rows":[]}'),
  (4, 1, 'base', 1, '{"lineage":"L1","counter":0,"clients":0,"text":"","ids":{"bunchIds":[],"signedCounts":[],"startCounterDeltas":[],"startCounterValues":[]},"members":[]}'),
  (5, 1, 'base', 1, '{"lineage":"FAKE","first":0,"rows":[]}'),
  (6, 1, 'base', 1, '{"token":"FAKE"}');
create table "ultimate.automations.store:ultimate.automations.automations" ("automation" text primary key, "session" text not null, "sessionName" text not null, "name" text not null, "text" text not null, "schedule" text not null, "state" text not null, "setBy" text not null, "madeAt" integer not null, "look" text, "known" text not null) strict, without rowid;
insert into "ultimate.automations.store:ultimate.automations.automations" values
  ('m1', 'live', 'FAKE', 'Morning', 'Look at the build.', '{"kind":"cron","line":"0 9 * * 1-5","timeZone":"Europe/Vienna"}', 'on', 'FAKE', 1767323045000, null, ''),
  ('m2', 'idle', 'FAKE', 'Issue', '', '{"kind":"every","ms":900000}', 'paused', 'FAKE', 1767323045000, '{"script":"FAKE","rule":"A new comment","question":null,"to":"inbox","signIn":{"title":"FAKE","why":"FAKE","command":"FAKE"},"plugin":null}', 'FAKE'),
  ('m3', 'live', 'FAKE', 'Once', 'Now.', '{"kind":"once","at":1767323045000}', 'done', 'FAKE', 1767323045000, null, ''),
  ('m4', 'live', 'FAKE', 'After', 'Go on.', '{"kind":"answer","session":"idle"}', 'on', 'FAKE', 1767323045000, null, ''),
  ('m5', 'live', 'FAKE', 'Full', 'Compact.', '{"kind":"context","above":40}', 'on', 'FAKE', 1767323045000, null, '');
SQL
}
server_store

# The live store is open while the backup runs, its newest row only in the WAL.
exec 3> >(sqlite3 "$pi/workers/live/store.sqlite" >"$tmp/live")
echo "pragma wal_autocheckpoint=0; insert into entries values ('in the wal'); select 'written';" >&3
for ((i = 0; i < 100; i++)); do grep -q written "$tmp/live" && break; sleep 0.1; done
[[ -s $pi/workers/live/store.sqlite-wal ]] || bad "the live store has no WAL"
touch -t 202601020304 "$pi/workers/idle/store.sqlite"

# What people attached to chats, beside the pis folder, and links that lead out of it.
attached="$home/Library/Application Support/Pi/uploads"
mkdir -p "$attached/live"
printf 'a\0picture' >"$attached/live/3fa9c21b-image.png"
ln -s "$pi/ssh/id_ed25519" "$attached/live/key"
ln -s "$pi/ssh" "$attached/ssh"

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
pi-roam/automations.json
pi-roam/documents.json
pi-roam/memories.json
pi-roam/session-names.json
pi-roam/sessions/idle.sqlite.zst
pi-roam/sessions/live.sqlite.zst
pi-roam/uploads/live/3fa9c21b-image.png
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
eq "each document's text, with the edits since its snapshot" "$(jq -c '.[]' "$home/s3/pi-roam/documents.json")" \
  '{"document":"d1","name":"Plan","place":"Fix the \"prompt\"","project":"dotfiles","made":"2026-01-02T03:04:05Z","text":"\"Hey\"\n 😀 new"}
{"document":"d2","name":"Empty","place":"dotfiles","project":"dotfiles","made":"2026-01-02T03:04:05Z","text":""}'
eq "each automation, but no script or sign-in command" "$(jq -c '.[] | del(.made)' "$home/s3/pi-roam/automations.json")" \
  '{"automation":"m1","name":"Morning","project":"dotfiles","state":"on","trigger":"cron 0 9 * * 1-5 Europe/Vienna","text":"Look at the build.","session":"live","sessionName":"Fix the \"prompt\""}
{"automation":"m2","name":"Issue","project":"(no project)","state":"paused","trigger":"every 900 seconds","text":"","session":"idle","sessionName":"Loose","look":{"rule":"A new comment","question":null,"newsTo":"inbox","leftOut":"script and sign-in command"}}
{"automation":"m3","name":"Once","project":"dotfiles","state":"done","trigger":"once at 2026-01-02T03:04:05Z","text":"Now.","session":"live","sessionName":"Fix the \"prompt\""}
{"automation":"m4","name":"After","project":"dotfiles","state":"on","trigger":"once session idle answers","text":"Go on.","session":"live","sessionName":"Fix the \"prompt\""}
{"automation":"m5","name":"Full","project":"dotfiles","state":"on","trigger":"when its session'"'"'s context is 40% full","text":"Compact.","session":"live","sessionName":"Fix the \"prompt\""}'
cmp -s "$attached/live/3fa9c21b-image.png" "$home/s3/pi-roam/uploads/live/3fa9c21b-image.png" && ok "an attached file, as it is" || bad "an attached file differs"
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
  echo old | tee "$home/s3/pi-roam"/{automations,documents,memories}.json >"$home/s3/pi-roam/session-names.json"
  [[ -n $2 ]] || rm -f "$server"*
  backup "$home"
  eq "$1: exits 1" "$?" 1
  eq "$1: replaces only what is good" "$(cd "$home/s3/pi-roam" && grep -Lx old ./*.json | tr '\n' ' ')" "$3"
  eq "$1: the sessions are still uploaded" "$(uploads "$home" | grep -c pi-roam/sessions/)" 2
  eq "$1: the log says so" "$(grep '^FAIL' "$home/.ultimate/backup-sync/sync.log")" "$4"
}
unusable='nothing usable, not uploaded'
memories='"ultimate.agent.store:ultimate.agent.memories"'
changed "no memories" "delete from $memories" "./automations.json ./documents.json ./session-names.json " "FAIL export pi-roam/memories: $unusable"
changed "a renamed column" "alter table $memories rename column line to summary" "./automations.json ./documents.json ./session-names.json " "FAIL export pi-roam/memories: $unusable"
changed "a renamed table" 'alter table "pi.sessions.store:pi.sessions.agents" rename to agents' "./automations.json ./documents.json ./memories.json " "FAIL export pi-roam/session-names: $unusable"
changed "names moved elsewhere" "update \"pi.things.store:pi.things.workspaces\" set name = '' where kind = 'pi.sessions.session'" "./documents.json ./memories.json " "FAIL export pi-roam/session-names: $unusable
FAIL export pi-roam/documents: some rows lack a field
FAIL export pi-roam/automations: $unusable"
changed "one session without its workspace" "insert into \"pi.sessions.store:pi.sessions.agents\" values ('a3', 'lost', '', '')" "./automations.json ./documents.json ./memories.json ./session-names.json " \
  "FAIL export pi-roam/session-names: some rows lack a field"
all_but() { printf './%s.json ' automations documents memories session-names | sed "s|\./$1\.json ||"; }
documents="FAIL export pi-roam/documents: $unusable"
things='"pi.things.store:pi.things.things"'
changed "a new version of the text format" "update chord_documents set version = 2" "$(all_but documents)" "$documents"
changed "text stored under another name" "update chord_documents set kind = 'pi.markdown-documents.live-' || kind" "$(all_but documents)" "$documents"
changed "documents under another kind" "update $things set kind = 'pi.documents.document'; delete from chord_documents where key = 'd2'; delete from $things where thing = 'd1'" "$(all_but documents)" "$documents"
changed "no text tables" "drop table chord_revisions" "$(all_but documents)" "$documents"
changed "an unknown edit" "update chord_revisions set content = replace(content, '[4,\"1.0\"', '[9,\"1.0\"')" "$(all_but '')" "FAIL export pi-roam/documents: some rows lack a field"
eq "an unknown edit: no guess at that text, the other is there" "$(jq -c 'map(.text)' "$home/s3/pi-roam/documents.json")" '[null,""]'
automations='"ultimate.automations.store:ultimate.automations.automations"'
changed "a renamed automations table" "alter table $automations rename to automations" "$(all_but automations)" "FAIL export pi-roam/automations: $unusable"
changed "a renamed automations column" "alter table $automations rename column text to message" "$(all_but automations)" "FAIL export pi-roam/automations: $unusable"
changed "an unknown trigger" "update $automations set schedule = '{\"kind\":\"webhook\",\"secret\":\"FAKE\"}' where automation = 'm1'" "$(all_but '')" "FAIL export pi-roam/automations: some rows lack a field"
eq "an unknown trigger: its fields stay here" "$(fakes "$home")" 0
changed "no server store" "" "" "FAIL export pi-roam/memories: $unusable
FAIL export pi-roam/session-names: $unusable
FAIL export pi-roam/documents: $unusable
FAIL export pi-roam/automations: $unusable"

# Having none of them is no failure, and what is in the bucket stays.
server_store
sqlite3 "$server" "delete from $things where kind = 'pi.markdown-documents.document'; delete from chord_documents where key like 'd%'; delete from $automations"
mv "$attached" "$tmp/attached"
rm -rf "$home/s3" "$home/.ultimate/backup-sync/sync.log"
mkdir -p "$home/s3/pi-roam"
echo old | tee "$home/s3/pi-roam/documents.json" >"$home/s3/pi-roam/automations.json"
backup "$home"
eq "no documents, automations or uploads: exits 0" "$?" 0
eq "no documents, automations or uploads: no FAIL" "$(grep -c '^FAIL' "$home/.ultimate/backup-sync/sync.log")" 0
eq "no documents, automations or uploads: the last ones stay" "$(cat "$home/s3/pi-roam"/{documents,automations}.json)" "old
old"
ln -s "$pi/ssh" "$attached"
backup "$home"
eq "the uploads folder is a link: exits 1" "$?" 1
eq "the uploads folder is a link: nothing of it is uploaded" "$(uploads "$home" | grep -c pi-roam/uploads)" 0
rm "$attached"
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
home=$(home_from .ultimate/backup-sync/sync.sh .ultimate/backup-sync/document-text.jq)
mkdir -p "$home/.claude/projects"
touch "$home/.claude/projects/a"
backup "$home"
eq "without Pi Roam: exits 0" "$?" 0
eq "without Pi Roam: the other sources are uploaded" "$(uploads "$home")" "claude-code/a"

finish

# The text of a Pi Roam document. Its server store keeps no plain text, but a
# snapshot of it and a log of the edits since, in version 1 of Pi Roam's shared
# text format. Each of the two is itself stored as a value and changes to it.
# Whatever this file doesn't know is an error: a wrong text must never pass for
# the right one.
#
# Every character has an id that it keeps, (bunch, counter), and edits name those.
# So the text is held as runs in order: {bunch, from, count, units}, with units
# null once deleted, as a later edit may still name a deleted character. Pi Roam
# counts in UTF-16 units, jq in code points.

def units: explode | map(if . > 65535 then (. - 65536 | 55296 + (. / 1024 | floor), 56320 + . % 1024) else . end);
def from_units:
  . as $units
  | def high($i): $i >= 0 and ($units[$i] | . != null and . >= 55296 and . <= 56319);
    def low($i): $units[$i] | . != null and . >= 56320 and . <= 57343;
  [range(length) as $i
    | if high($i) and low($i + 1) then 65536 + ($units[$i] - 55296) * 1024 + $units[$i + 1] - 56320
      elif low($i) and high($i - 1) then empty
      else $units[$i] end]
  | implode;

# The value in [{seq, kind, content}]: its newest base with the changes after it.
def stored:
  sort_by(.seq)
  | (map(.kind == "base") | rindex(true) // error("no base")) as $base
  | reduce .[$base + 1:][].content[] as $op (.[$base].content;
      if $op[0] == "r" then $op[1]
      elif $op[0] == "s" then setpath($op[1]; $op[2])
      elif $op[0] == "d" then delpaths([$op[1]])
      elif $op[0] == "a" then setpath($op[1]; getpath($op[1]) + $op[2])
      elif $op[0] == "p" then setpath($op[1]; getpath($op[1]) | .[:$op[2]] + $op[4] + .[$op[2] + $op[3]:])
      else error("unknown change") end);

# The runs of a snapshot: a count below 0 is of deleted characters, and a run goes
# on where its bunch's last one ended unless its own start is listed.
def runs:
  (.text | units) as $units
  | .ids as $ids
  | ([$ids.startCounterDeltas, $ids.startCounterValues] | transpose
      | reduce .[] as [$delta, $from] ({at: 0, from: {}}; .at += $delta | .from[.at | tostring] = $from) | .from) as $listed
  | reduce range($ids.bunchIds | length) as $i ({at: 0, next: {}, runs: []};
      $ids.bunchIds[$i] as $bunch
      | $ids.signedCounts[$i] as $signed
      | ($signed | fabs) as $count
      | ($listed[$i | tostring] // .next[$bunch] // 0) as $from
      | .next[$bunch] = $from + $count
      | if $signed < 0 then .runs += [{$bunch, $from, $count, units: null}]
        else .runs += [{$bunch, $from, $count, units: $units[.at:.at + $count]}] | .at += $count end)
  | if .at == ($units | length) then .runs else error("ids and text differ") end;

# On runs: which one holds a character, and a cut in front of one.
def holds($bunch; $counter): .bunch == $bunch and .from <= $counter and $counter < .from + .count;
def place($bunch; $counter):
  first(range(length) as $i | select(.[$i] | holds($bunch; $counter)) | $i) // error("unknown character");
def cut($bunch; $counter):
  first(range(length) as $i | select(.[$i] | holds($bunch; $counter) and .from < $counter) | $i) as $i
  | (.[$i] | ($counter - .from) as $head
      | [(.count = $head | .units |= (. // empty | .[:$head])), (.from = $counter | .count -= $head | .units |= (. // empty | .[$head:]))]) as $two
  | .[:$i] + $two + .[$i + 1:];
def cut_if_inside($bunch; $counter): . as $runs | first(cut($bunch; $counter), $runs);

def insert($at; $bunch; $from; $text): ($text | units) as $units | .[:$at] + [{$bunch, $from, count: ($units | length), $units}] + .[$at:];
def edit($edit):
  if $edit[0] == 0 or $edit[0] == 1 then
    $edit as [$_, $bunch, $counter, $text]
    | cut_if_inside($bunch; $counter + 1)
    | insert(place($bunch; $counter) + 1; $bunch; $counter + 1; $text)
  elif $edit[0] == 2 or $edit[0] == 3 then
    $edit as [$_, $after, $counter, $bunch, $from, $text]
    | if $after == null then insert(0; $bunch; $from; $text)
      else cut_if_inside($after; $counter + 1) | insert(place($after; $counter) + 1; $bunch; $from; $text) end
  elif $edit[0] == 4 then
    $edit as [$_, $first, $from, $last, $to]
    | cut_if_inside($first; $from) | cut_if_inside($last; $to + 1)
    | place($first; $from) as $i | place($last; $to) as $j
    | if $i <= $j then .[:$i] + (.[$i:$j + 1] | map(.units = null)) + .[$j + 1:] else error("a range that ends before it starts") end
  else error("unknown edit") end;

# The text of {log, snapshot}, each as `stored` takes it. A row of the log is [0, its
# number, client, batch, edits], or [2, its number, lineage] where the characters got new
# ids; 1 and 3 are clients that came and went. The rows the snapshot holds are skipped.
def document_text:
  (.log | stored) as $log
  | (.snapshot | stored) as $snapshot
  | if [$log.rows[][1]] != [range($log.rows | length) + $log.first + 1] or $snapshot.counter < $log.first
      or $snapshot.counter > $log.first + ($log.rows | length) then error("rows are missing") else . end
  | reduce ($log.rows[] | select(.[1] > $snapshot.counter)) as $row ({lineage: $snapshot.lineage, runs: ($snapshot | runs)};
      if $row[0] == 0 then reduce $row[4][] as $edit (.; .runs |= edit($edit))
      elif $row[0] == 2 then
        .lineage = $row[2]
        | .runs |= (map(.units // empty) | add // [] | [{bunch: "0.0", from: 0, count: length, units: .}])
      elif $row[0] == 1 or $row[0] == 3 then .
      else error("unknown row") end)
  | if .lineage == $log.lineage then .runs | map(.units // empty) | add // [] | from_units else error("another lineage") end;

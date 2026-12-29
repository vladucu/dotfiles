#!/bin/bash
# Agent shells (`zsh -c`, `zsh -lc` from Claude Code, Codex, Pi, Pi Roam) run
# bash semantics and the project's tool versions, from the rendered .zshenv,
# .zprofile and ai-aligned-zsh alone. Interactive shells, zsh scripts and a
# person's `zsh -c` stay plain zsh.
. "$(dirname "$0")/lib.bash"

home=$(home_from .zshenv .zprofile .local/bin/ai-aligned-zsh)
mkdir -p "$home/proj"
# shellcheck disable=SC2016 # zsh expands these, not this script
bashism='V="a b"; for v in $V; do echo "<$v>"; done; echo --include=*.nomatch'
# shellcheck disable=SC2016
split='V="a b"; for v in $V; do echo "<$v>"; done'
# A person's shell has a controlling terminal, an agent's has none. Giving each
# its own keeps the results the same wherever this test runs, also in Pi Roam.
session() { python3 -I -c '
import fcntl, os, pty, subprocess, sys, termios
_, tty = pty.openpty()
def start():
    os.setsid()
    if sys.argv[1] == "terminal":
        fcntl.ioctl(tty, termios.TIOCSCTTY, 0)
sys.exit(subprocess.run(sys.argv[2:], stdin=subprocess.DEVNULL, preexec_fn=start).returncode)' "$@"; }
in_terminal() { session terminal "$@"; }
# As Pi Roam runs an agent's command: no terminal, below the session's worker.
mkdir -p "$tmp/pi-roam/dist"
# shellcheck disable=SC2016
printf '%s\n' '/bin/bash -c "$COMMAND"; exit $?' >"$tmp/pi-roam/dist/worker.js"
in_pi_roam() { session none env COMMAND="$1" /bin/bash "$tmp/pi-roam/dist/worker.js"; }
clean=(env -i HOME="$home" PATH=/usr/bin:/bin:/opt/homebrew/bin
  MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}")
agent_zsh() { (cd "$home/proj" && "${clean[@]}" "$@" 2>&1); }
person_zsh() { (cd "$home/proj" && in_terminal "${clean[@]}" "$@" 2>&1); }

for agent in CLAUDECODE=1 CODEX_SHELL=1 PI_CODING_AGENT=true ULTIMATE_PROJECT=/p; do
  eq "agent zsh -c runs bash ($agent)" "$(agent_zsh "$agent" zsh -c "$bashism")" $'<a>\n<b>\n--include=*.nomatch'
done
eq "human zsh -c stays zsh" "$(person_zsh zsh -c "$bashism")" $'<a b>\nzsh:1: no matches found: --include=*.nomatch'
eq "interactive agent zsh stays zsh" "$(agent_zsh CLAUDECODE=1 zsh -ic "$split")" "<a b>"
eq "zsh -c from a terminal Ultimate opened stays zsh" \
  "$(person_zsh ULTIMATE_PROJECT=/p zsh -ic "zsh -c '$split'")" "<a b>"
# shellcheck disable=SC2016
printf '%s\n' "$split; print -r -- \$path[1]" >"$home/script.zsh"
eq "agent zsh script stays zsh" "$(agent_zsh CLAUDECODE=1 zsh "$home/script.zsh")" $'<a b>\n/usr/bin'

# Pi Roam sets no variable of its own for its agents. PI_ROAM may be there, in
# agent shells and terminals alike, so it must decide nothing.
pi_roam_zsh() { (cd "$home/proj" && in_pi_roam "$(printf '%q ' "${clean[@]}" "$@")" 2>&1); }
eq "agent zsh -c in Pi Roam runs bash" "$(pi_roam_zsh zsh -c "$bashism")" $'<a>\n<b>\n--include=*.nomatch'
eq "agent zsh -lc in Pi Roam runs bash" "$(pi_roam_zsh zsh -lc "$bashism")" $'<a>\n<b>\n--include=*.nomatch'
eq "agent zsh script in Pi Roam stays zsh" "$(pi_roam_zsh zsh "$home/script.zsh")" $'<a b>\n/usr/bin'
eq "interactive zsh in Pi Roam stays zsh" "$(person_zsh PI_ROAM=/p zsh -ic "$split")" "<a b>"
eq "zsh script from a Pi Roam terminal stays zsh" \
  "$(person_zsh PI_ROAM=/p zsh -ic "zsh $home/script.zsh" | head -1)" "<a b>"
eq "zsh -c from a Pi Roam terminal stays zsh" \
  "$(person_zsh PI_ROAM=/p zsh -ic "zsh -c '$bashism'")" $'<a b>\nzsh:1: no matches found: --include=*.nomatch'
eq "AI_ALIGNED_ZSH=off holds in Pi Roam" "$(pi_roam_zsh AI_ALIGNED_ZSH=off zsh -c "$split")" "<a b>"

# mise's shims come first in agent shells, before Homebrew in a login shell.
# A stand-in shims dir at mise's default place, so this runs without mise.
shims=$home/.local/share/mise/shims
mkdir -p "$shims"
# shellcheck disable=SC2016
first=(env -i HOME="$home" PATH=/usr/bin:/bin)
# shellcheck disable=SC2016
print_first='echo "${PATH%%:*}"'
first_path() { (cd "$home/proj" && "${first[@]}" "$@" "$print_first" 2>&1); }
eq "agent zsh -c puts mise shims first" "$(first_path CODEX_SANDBOX=1 zsh -c)" "$shims"
eq "agent zsh -lc puts mise shims first" "$(first_path ULTIMATE_PROJECT=/p zsh -lc)" "$shims"
eq "agent zsh -c in Pi Roam puts mise shims first" \
  "$(in_pi_roam "$(printf '%q ' "${first[@]}" zsh -c "$print_first")" 2>&1)" "$shims"
eq "human zsh -lc gets no mise shims" "$(in_terminal "${first[@]}" zsh -lc "$print_first" 2>&1)" /opt/homebrew/bin
rmdir "$shims"

# The real shims pick the node a project pins over the global one. Needs mise
# and two installed node versions.
data=${MISE_DATA_DIR:-$HOME/.local/share/mise}
if command -v mise >/dev/null && global=$(cd / && mise current node 2>/dev/null) &&
  pinned=$(find "$data/installs/node" -mindepth 1 -maxdepth 1 -exec basename {} \; 2>/dev/null |
    grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | grep -vxF "$global" | head -1) && [[ -n $pinned ]]; then
  echo "node $pinned" >"$home/proj/.tool-versions"
  eq "agent zsh -lc runs the project's node" "$(agent_zsh CLAUDECODE=1 zsh -lc 'node -v')" "v$pinned"
  eq "agent zsh -c runs the project's node" "$(agent_zsh ULTIMATE_PROJECT=/p zsh -c 'node -v')" "v$pinned"
else
  skip "agent zsh runs the project's node (needs mise and a second installed node)"
fi

finish

#!/bin/bash
# ssh reads the file `rex terminfo setup` writes. The Include sits in the
# source state, so `chezmoi apply` keeps it, and before the first Host block,
# since an Include under a Host applies only to that host.
. "$(dirname "$0")/lib.bash"

config=$out/.ssh/config

first=$(grep -m1 -v -e '^#' -e '^$' "$config")
eq "the Include comes before every Host" "$first" "Include ~/.config/rex/ssh_config"

if ssh -F "$config" -G example.com >/dev/null 2>"$tmp/ssh.err"; then
  ok "ssh parses the config"
else
  bad "ssh parses the config: $(cat "$tmp/ssh.err")"
fi

finish

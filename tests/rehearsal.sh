#!/bin/bash
# The rehearsal VM shares the host's network. Given the config's default
# names, script 99 named it like the host, and macOS renamed the host to
# "vladucu's macbook (2)", Tailscale with it. scripts/rehearse-bootstrap must
# answer both name prompts with something other than the default.
. "$(dirname "$0")/lib.bash"

# Split the prompts line as the VM's shell does: a value with a quote in it
# splits differently there too.
eval "$(grep '^prompts=' "$repo/scripts/rehearse-bootstrap")"
args=()
eval "args=($prompts)"
answer() { # prompt text: the value the rehearsal gives it
  local i
  for ((i = 0; i < ${#args[@]} - 1; i++)); do
    [[ ${args[i]} == --promptString && ${args[i + 1]} == "$1="* ]] && printf '%s' "${args[i + 1]#*=}"
  done
}

# prompt text, config variable
for pair in "Computer name:computer_name" "Host name:hostname"; do
  prompt=${pair%%:*} var=${pair#*:}
  default=$(sed -n "s/.*\$$var := get . \"$var\" | default \"\(.*\)\" -}}.*/\1/p" "$repo/home/.chezmoi.toml.tmpl")
  grep -q "promptStringOnce . \"$var\" \"$prompt\"" "$repo/home/.chezmoi.toml.tmpl" ||
    bad "the config template no longer prompts '$prompt' for $var"
  value=$(answer "$prompt")
  if [[ -z $value ]]; then
    bad "the rehearsal answers '$prompt'"
  elif [[ -z $default ]]; then
    bad "found the config's default $var"
  elif [[ $value == "$default" ]]; then
    bad "the rehearsal's $var differs from the default: both '$value'"
  else
    ok "the rehearsal names the VM's $var '$value', not '$default'"
  fi
done

finish

#!/bin/bash
# `mise bootstrap` installs the rendered package list, and mise resolves no
# Homebrew alias: `gpg` installs nothing, `gnupg` does.
. "$(dirname "$0")/lib.bash"

list=$out/.config/mise/conf.d/bootstrap-darwin.toml
formulae=$(sed -n 's/^"brew:\([^"]*\)".*/\1/p' "$list")
casks=$(sed -n 's/^"brew-cask:\([^"]*\)".*/\1/p' "$list")
eq "the list names formulae and casks" "$( [[ -n $formulae && -n $casks ]] && echo yes)" yes

# Homebrew's API cache lists every alias as `alias|name`. A fresh runner has
# none until brew first reads the API.
api=$(brew --cache 2>/dev/null)/api
if [[ -s $api/formula_aliases.txt ]]; then
  aliases=$(cut -d'|' -f1 "$api/formula_aliases.txt" | grep -xF -f <(printf '%s\n' "$formulae") || true)
  eq "every formula is a canonical name" "$aliases" ""
else
  skip "every formula is a canonical name (needs Homebrew's API cache)"
fi

# Homebrew 7 ignores formulae and casks from untrusted taps, so script 10 must
# trust every owner/tap/name entry before mise installs it.
script=$out/.chezmoiscripts/darwin/10-install-packages.sh
want=$( { sed 's/^/--formula /' <<<"$formulae"; sed 's/^/--cask /' <<<"$casks"; } | grep -E ' [^/]+/[^/]+/[^/]+$' | sort)
got=$(sed -n 's/^"\$brew" trust --quiet \(--[a-z]*\) "\(.*\)"$/\1 \2/p' "$script" | sort)
eq "the list names third-party packages" "$( [[ -n $want ]] && echo yes)" yes
eq "every third-party package is trusted" "$got" "$want"
trust=$(grep -n 'trust --quiet' "$script" | tail -1 | cut -d: -f1)
apply=$(grep -n 'bootstrap packages apply --yes' "$script" | head -1 | cut -d: -f1)
eq "trust runs before mise installs" "$( (( ${trust:-0} > 0 && trust < ${apply:-0} )) && echo yes)" yes

finish

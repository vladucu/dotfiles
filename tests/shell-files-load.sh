#!/bin/bash
# Every top-level alias, function and export in ~/.local/share/shell is defined
# once its file is sourced. zsh-defer hides a deferred file's errors, so an
# error that stops a file drops every definition after it without a word.
. "$(dirname "$0")/lib.bash"

home=$(home_from .local/share/shell/init.zsh)
cp -R "$out/.local/share/shell/." "$home/.local/share/shell"

while IFS= read -r f; do
  file=$home/.local/share/shell/$f
  names=$(sed -nE 's/^alias ([^=]+)=.*/alias:\1/p; s/^export ([A-Za-z_][A-Za-z0-9_]*)=.*/export:\1/p
    s/^(function )?([A-Za-z_][A-Za-z0-9_-]*) ?\(\) *\{.*/function:\2/p' "$file")
  [[ -n $names ]] || continue
  # shellcheck disable=SC2016 # zsh expands it, not this script
  missing=$(env -i HOME="$home" PATH="$tmp/bin:/usr/bin:/bin" zsh -f -i -c '
    source ~/.local/share/shell/init.zsh
    source $1 >/dev/null 2>&1
    for kind name in ${(s.:.)${(pj.:.)${(f)2}}}; do
      case $kind in
        alias) (( ${+aliases[$name]} )) ;;
        export) [[ ${parameters[$name]} == *export* ]] ;;
        function) (( ${+functions[$name]} )) ;;
      esac || print -rn -- "$kind $name, "
    done' zsh "$file" "$names" 2>/dev/null)
  eq "$f defines all $(wc -l <<<"$names" | tr -d ' ') of its names" "${missing%, }" ""
done < <(cd "$home/.local/share/shell" && find . -name '*.zsh' | sed 's|^\./||' | sort)

finish

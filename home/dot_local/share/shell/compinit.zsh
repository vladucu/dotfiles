#!/usr/bin/env zsh

autoload -U compinit

# Agent shells get their own dump: their fpath differs, and one shared dump
# would be rebuilt every time the other kind of shell starts.
ZSH_COMPDUMP=$XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION
(( ${+CLAUDECODE} + ${+PI_SESSION_ID} + ${+CODEX_THREAD_ID} )) && ZSH_COMPDUMP+=-agent
[[ -d $ZSH_COMPDUMP:h ]] || mkdir -p $ZSH_COMPDUMP:h

# -C skips the scan for new completion functions, so rebuild the dump when
# fpath changes. The last line of the dump records the fpath it was built from.
zcompdump_fpath="#fpath: $fpath"
if [[ ${${(f)"$(<$ZSH_COMPDUMP)"}[-1]} != "$zcompdump_fpath" ]] 2>/dev/null; then
  command rm -f "$ZSH_COMPDUMP"
  compinit -u -d "$ZSH_COMPDUMP"
  print -r -- $zcompdump_fpath >>! "$ZSH_COMPDUMP"
else
  compinit -u -C -d "$ZSH_COMPDUMP"
fi
unset zcompdump_fpath

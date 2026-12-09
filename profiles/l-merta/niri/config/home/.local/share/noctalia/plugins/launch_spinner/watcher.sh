#!/usr/bin/env bash
# Prints one line for every new process that carries an XDG activation
# token, the ticket Noctalia (and niri) hand an app when they start it:
#   <token> TAB <pid> TAB <name it was started as>
# Only looks at process ids that are new since the last look, a few times a
# second, using shell built-ins only, so it costs next to nothing.
last=$(</proc/sys/kernel/ns_last_pid)
declare -A tries=()

# 0 = printed or not interesting, 2 = not started yet (look again)
check() {
  local p=$1 comm kv tok="" arg0=""
  [[ -r /proc/$p/environ ]] || return 0
  read -r comm </proc/$p/comm 2>/dev/null || return 0
  # Still Noctalia's own copy, before the app's program has replaced it.
  [[ $comm == noctalia* ]] && return 2
  while IFS= read -r -d '' kv; do
    if [[ $kv == XDG_ACTIVATION_TOKEN=* ]]; then
      tok=${kv#XDG_ACTIVATION_TOKEN=}
      break
    fi
  done </proc/$p/environ 2>/dev/null
  [[ -n $tok ]] || return 0
  IFS= read -r -d '' arg0 </proc/$p/cmdline 2>/dev/null
  arg0=${arg0##*/}
  printf '%s\t%s\t%s\n' "$tok" "$p" "${arg0:-$comm}"
  return 0
}

while :; do
  sleep 0.12
  read -r now </proc/sys/kernel/ns_last_pid
  if (( now > last )); then
    for ((p = last + 1; p <= now; p++)); do tries[$p]=0; done
  fi
  last=$now
  for p in "${!tries[@]}"; do
    check "$p"
    if (( $? == 2 && tries[$p] < 10 )); then
      tries[$p]=$(( tries[$p] + 1 ))
    else
      unset "tries[$p]"
    fi
  done
done

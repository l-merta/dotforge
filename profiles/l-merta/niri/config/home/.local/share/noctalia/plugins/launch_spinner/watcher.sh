#!/usr/bin/env bash
# Prints one line for every new process that carries an XDG activation
# token, the ticket Noctalia (and niri) hand an app when they start it:
#   <token> TAB <pid> TAB <parent pid> TAB <1 if the parent has the same token> TAB <first few arguments, joined by \x1f>
# (Children inherit the token, so every command run later in a terminal
# that was started from the dock carries it too: those are marked 1.)
# Only looks at process ids that are new since the last look, a few times a
# second, using shell built-ins only (no sleep, no other programs), so it
# costs next to nothing and starts no processes of its own.
read -r last </proc/sys/kernel/ns_last_pid
# An empty pipe to wait on: `read -t` on it is a sleep that starts nothing.
exec {nap}<> <(:)
declare -A tries=()

# 0 = printed or not interesting, 2 = not started yet (look again)
check() {
  local p=$1 comm kv tok="" stat ppid args=() line same=0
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
  read -r stat </proc/$p/stat 2>/dev/null || return 0
  stat=${stat##*) }
  read -r _ ppid _ <<<"$stat"
  while IFS= read -r -d '' kv; do
    if [[ $kv == "XDG_ACTIVATION_TOKEN=$tok" ]]; then
      same=1
      break
    fi
  done </proc/$ppid/environ 2>/dev/null
  mapfile -d '' -n 6 args </proc/$p/cmdline 2>/dev/null
  (( ${#args[@]} )) || args=("$comm")
  printf -v line '%s\x1f' "${args[@]}" # (printf -v: no subshell)
  line=${line//$'\n'/ }
  line=${line//$'\t'/ }
  printf '%s\t%s\t%s\t%s\t%s\n' "$tok" "$p" "$ppid" "$same" "$line" || exit 0
  return 0
}

# Quit with Noctalia (or when it stops reading): a restart must not leave
# an old copy running.
parent=$PPID
trap 'exit 0' PIPE
while [[ -d /proc/$parent ]]; do
  read -r -t 0.12 -u "$nap"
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

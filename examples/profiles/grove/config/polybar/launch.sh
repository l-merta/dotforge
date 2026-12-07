#!/usr/bin/env bash
# Starts one Grove bar on every monitor (and restarts it on i3 reload).
polybar-msg cmd quit >/dev/null 2>&1
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.2; done
if command -v xrandr >/dev/null; then
  for m in $(xrandr --query | awk '/ connected/ {print $1}'); do
    MONITOR=$m polybar --reload grove >/dev/null 2>&1 &
  done
else
  polybar --reload grove >/dev/null 2>&1 &
fi

#!/bin/sh
# usage: tools/turn.sh COMMAND ...
# Runs a build, check or test when it is its turn: at most six at a time on this computer, whoever asks, and only while
# 5 GB of memory are free. A compiler takes up to 2.5 GB, and too many at once end in "out of memory", which has already
# stopped an agent. The turn lasts as long as the command; its exit code is passed on.
[ $# -gt 0 ] || { sed -n 2,5p "$0"; exit 2; }
said=""
while :; do
  for k in 1 2 3 4 5 6; do
    exec 9> "/tmp/millionfold-turn.$k"
    if flock -n 9; then
      if [ "$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)" -gt 5000 ]; then
        # Whoever comes next sees the memory this one takes.
        exec 8> /tmp/millionfold-turn.start
        flock 8
        [ "$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)" -gt 5000 ] && { (sleep 8) 9>&- < /dev/null > /dev/null 2>&1 & exec 8>&-; exec "$@"; }
        exec 8>&-
      fi
      flock -u 9
      break
    fi
  done
  [ -n "$said" ] || { echo "waiting for a turn on this computer" >&2; said=yes; }
  sleep 3
done

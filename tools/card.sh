#!/bin/bash
# usage: tools/card.sh picture|measure COMMAND…   Runs a program on the graphics card when it is its turn, in the order of asking.
#   picture   up to three side by side, while 1.2 GB of the card's memory are free
#   measure   alone on the card, for everything whose time counts, three minutes at most (LIMIT=300 for five). It gets most of the
#             processors as well (tools/bench.sh), so it needs no other lock
# The old way (flock /tmp/millionfold-gpu.lock …) still works and counts as measure, but may wait longer.
set -u
g=${CARD:-/tmp/millionfold-gpu}
kind=${1:-}
[ $# -ge 2 ] || kind=help
[ $# -eq 0 ] || shift
exec 7> "$g.gate"
case "$kind" in
picture)
  flock 7
  while :; do
    for k in 1 2 3; do exec 9> "$g.slot$k"; flock -n 9 && break 2; done
    sleep 0.3
  done
  exec 8>> "$g.lock"
  flock -s 8
  for _ in $(seq 60); do
    free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2> /dev/null | head -n 1) || break
    [ "${free:-9999}" -lt 1200 ] || break
    sleep 1
  done ;;
measure)
  flock 7
  exec 8>> "$g.lock"
  flock 8
  exec 7>&-
  ONLY_SHARE=yes LIMIT=${LIMIT:-180} exec "$(dirname "$0")/bench.sh" "$@" ;;
*) sed -n 2,6p "$0"; exit 2 ;;
esac
exec 7>&-
exec "$@"

#!/bin/bash
# usage: tools/card.sh picture|measure COMMAND…   Runs a program on the graphics card when it is its turn, in the order of asking.
#        tools/card.sh queue                      who has the card and since when, and who waits (`ps` shows both alike)
#   picture   up to three side by side, while 1.2 GB of the card's memory are free, five minutes at most (LIMIT=600 for ten)
#   measure   alone on the card, for everything whose time counts, three minutes at most (LIMIT=300 for five). It gets most of the
#             processors as well (tools/bench.sh), so it needs no other lock
# The limit counts from the moment the program gets the card. Then it is ended with all it has started, and the exit code is 124.
# The old way (flock /tmp/millionfold-gpu.lock …) still works and counts as measure, but may wait longer.
set -u
g=${CARD:-/tmp/millionfold-gpu}
kind=${1:-}
[ $# -ge 2 ] || [ "$kind" = queue ] || kind=help
if [ "$kind" = queue ]; then
  # Everybody has a file with what they do and since when, and a lock on it for as long as they live.
  for f in "$g".who/*; do
    [ -e "$f" ] || continue
    if flock -n "$f" true; then rm -f "$f"; continue; fi
    read -r what since rest < "$f" && printf '%-5s %4s s  %s\n' "$what" $(($(date +%s) - since)) "$rest"
  done | sort -k1,1 -k2,2nr
  if ! flock -n "$g.lock" true && ! grep -qs '^has' "$g".who/*; then
    echo "has          somebody with flock or an older card.sh. Who has opened the lock, and the age of each program, waiting included:"
    # shellcheck disable=SC2046 # one word for each process
    ps -o etimes=,args= -p $(fuser "$g.lock" 2> /dev/null | xargs | tr ' ' ,) | cut -c1-150
  fi
  exit 0
fi
[ $# -eq 0 ] || shift
if [ "$kind" = picture ]; then
  limit=${LIMIT:-300}
  [[ $limit =~ ^[0-9]+$ ]] && [ "$limit" -ge 1 ] && [ "$limit" -le 600 ] || { echo "card.sh: LIMIT is 1 to 600 seconds" >&2; exit 2; }
fi
if [ "$kind" = picture ] || [ "$kind" = measure ]; then
  mkdir -p "$g.who"
  exec 6> "$g.who/$$"
  flock 6
  trap 'rm -f "$g.who/$$"' EXIT
  doing="$kind in ${PWD##*/}: $(printf '%s ' "$@" | tr '\n' ' ' | cut -c1-120)"
  note() { echo "$1 $(date +%s) $doing" > "$g.who/$$"; }
  note waits
fi
exec 7> "$g.gate"
case "$kind" in
picture)
  flock 7 6>&-
  while :; do
    for k in 1 2 3; do exec 9> "$g.slot$k"; flock -n 9 && break 2; done
    sleep 0.3 6>&-
  done
  exec 8>> "$g.lock"
  flock -s 8 6>&-
  for _ in $(seq 60); do
    free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2> /dev/null | head -n 1) || break
    [ "${free:-9999}" -lt 1200 ] || break
    sleep 1
  done ;;
measure)
  flock 7 6>&-
  exec 8>> "$g.lock"
  flock 8 6>&-
  note has
  exec 7>&-
  ONLY_SHARE=yes LIMIT=${LIMIT:-180} exec "$(dirname "$0")/bench.sh" "$@" ;;
*) sed -n 2,8p "$0"; exit 2 ;;
esac
exec 7>&-
# `timeout` holds the locks and the program does not, so the card is free as soon as either ends, whatever is left behind.
# It makes a group of processes of its own and ends all of it; a signal for this script goes there too.
trap 'kill "$run" 2> /dev/null' TERM INT HUP
start=$SECONDS
note has
# shellcheck disable=SC2016 # for the inner shell
timeout -k 5 "$limit" bash -c 'exec 6>&- 8>&- 9>&-; exec "$@"' card.sh "$@" <&0 &
run=$!
exec 8>&- 9>&-
wait "$run" 2> /dev/null; code=$?
# A signal interrupts the waiting, not the program.
while kill -0 "$run" 2> /dev/null; do wait "$run" 2> /dev/null; code=$?; done
# 137: it did not listen, and was ended by force.
if [ $((SECONDS - start)) -ge "$limit" ] && { [ $code -eq 124 ] || [ $code -eq 137 ]; }; then
  echo "card.sh: ended after $((SECONDS - start)) s on the card, LIMIT=$limit: $(printf '%s ' "$@" | cut -c1-200)" >&2
  exit 124
fi
exit $code

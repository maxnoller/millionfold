#!/bin/sh
# usage: tools/turn.sh COMMAND ...
# Runs a check, test or build when it is its turn, whoever asks on this computer, and passes on its exit code.
#   blood check, blood lint: up to three at a time in a lane of their own, for they take seconds once the first has run
#   everything else:         up to six at a time, and only while 5 GB of memory are free: a compiler takes up to 2.5 GB,
#                            and too many at once end in "out of memory", which has already stopped an agent
# In each lane, whoever came first goes first. `tools/turn.sh` alone shows who has a turn.
# Each gets two threads, unless BLOOD_THREADS and BLOOD_JOBS say otherwise: a compiler left alone takes all twelve.
export BLOOD_THREADS="${BLOOD_THREADS:-2}" BLOOD_JOBS="${BLOOD_JOBS:-2}"
came=$(date +%s)
turns=${TURNS:-/tmp/millionfold-turn}
if [ $# -eq 0 ]; then
  sed -n 2,8p "$0"
  for f in "$turns".q? "$turns".[1-6]; do
    [ -e "$f" ] && ! flock -n "$f" true && echo "${f##*.}: $(cat "$f.who" 2> /dev/null)"
  done
  exit 2
fi
case "$1 $2" in
"blood check" | "blood lint") lane=q slots="q1 q2 q3" need=3000 kind=0 ;;
*) lane=long slots="1 2 3 4 5 6" need=5000 kind=5 ;;
esac
# Whoever started within the last 20 seconds has not taken all of its memory yet, so 2.5 GB are kept for each of them.
free() {
  young=0
  for f in "$turns".*.who; do
    [ -n "$(find "$f" -newermt "-20 seconds" 2> /dev/null)" ] || continue
    flock -n "${f%.who}" true || young=$((young + 1))
  done
  [ "$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)" -gt $((need + 2500 * young)) ]
}

# The kernel serves those who wait for a lock in the order they came, so the first in line looks for a slot alone.
exec 7> "$turns.next-$lane"
flock -n 7 || { echo "waiting for a turn on this computer" >&2; said=yes; flock 7; }
while :; do
  for k in $slots; do
    exec 9> "$turns.$k"
    if flock -n 9; then
      if free; then
        echo "$(date +%H:%M) $(basename "$PWD") $*" | cut -c1-150 > "$turns.$k.who"
        exec 7>&-
        waited=$(($(date +%s) - came))
        [ $waited -lt 3 ] || echo "waited $waited s for the turn" >&2
        out=""
        [ "$1 $2" != "blood build" ] || out=$(printf '%s\n' "$@" | awk 'next_one { print; exit } $0 == "-o" { next_one = 1 } sub(/^-o=/, "") { print; exit }')
        [ -n "$out" ] || exec nice -n "$kind" "$@"
        # Which sources the program is made of, for tools/built.sh.
        state=$("$(dirname "$0")/built.sh" state)
        nice -n "$kind" "$@" &
        run=$!
        trap 'kill $run 2> /dev/null' TERM INT HUP
        wait $run
        code=$?
        while kill -0 $run 2> /dev/null; do wait $run; code=$?; done
        [ $code != 0 ] || "$(dirname "$0")/built.sh" note "$out" "$state" 2> /dev/null
        exit $code
      fi
      flock -u 9
      break
    fi
  done
  [ -n "$said" ] || { echo "waiting for a turn on this computer" >&2; said=yes; }
  sleep 1
done

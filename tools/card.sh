#!/bin/bash
# usage: tools/card.sh picture|measure COMMAND…   Runs a program on the graphics card when it is its turn, in the order of asking.
#        tools/card.sh queue                      who has the card and since when, and who waits (`ps` shows both alike)
#   picture   up to three side by side, while 1.2 GB of the card's memory are free, five minutes at most (LIMIT=600 for ten)
#   measure   alone on the card, for everything whose time counts, three minutes at most (LIMIT=300 for five). It gets most of the
#             processors as well (tools/bench.sh), so it needs no other lock
#   URGENT=1  goes before all others, for measurements of the large town only: a view or a file with `million` in its name
# `PROGRAM views …`, called directly, gets ready while others draw and has the card only for its pictures, a second or two for each.
# Everything else has it from its start to its end, so load and build before, if you can. The limit counts from the moment the
# program gets the card. Then it is ended with all it has started, and the exit code is 124.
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
    read -r what since rest < "$f" && printf '%-7s %4s s  %s\n' "$what" $(($(date +%s) - since)) "$rest"
  done | sort -k1,1 -k2,2nr
  if ! flock -n "$g.lock" true && ! grep -qs '^has' "$g".who/*; then
    echo "has            somebody with flock or an older card.sh. Who has opened the lock, and the age of each program, waiting included:"
    # shellcheck disable=SC2046 # one word for each process
    ps -o etimes=,args= -p $(fuser "$g.lock" 2> /dev/null | xargs | tr ' ' ,) | cut -c1-150
  fi
  exit 0
fi
case "$kind" in
picture) limit=${LIMIT:-300} most=600 ;;
measure) limit=${LIMIT:-180} most=300 ;;
*) sed -n 2,10p "$0"; exit 2 ;;
esac
shift
[[ $limit =~ ^[0-9]+$ ]] && [ "$limit" -ge 1 ] && [ "$limit" -le $most ] || { echo "card.sh: LIMIT is 1 to $most seconds" >&2; exit 2; }
if [ -n "${URGENT:-}" ] && { [ "$kind" != measure ] || [[ " $* " != *million* ]]; }; then
  echo "card.sh: URGENT=1 is for measurements of the large town, with \`million\` in the command" >&2; exit 2
fi

mkdir -p "$g.who"
exec 6> "$g.who/$$"
flock 6
trap 'rm -f "$g.who/$$"' EXIT
doing="$kind${URGENT:+, urgent,} in ${PWD##*/}: $(printf '%s ' "$@" | tr '\n' ' ' | cut -c1-120)"
note() { echo "$1 $(date +%s) $doing" > "$g.who/$$"; }
note waits

# The locks: whoever holds `gate` is the next one. `front` belongs to somebody who goes first, until they have the card, and the one
# at the gate lets them by; then it is the turn of the gate, so nobody waits for ever. `lock` is the card itself.
share=-x; [ "$kind" = measure ] || share=-s
go_first() { # takes the card before all who stand at the gate. Waits beside `flock`, so that a signal is heard at once
  exec 5> "$g.front"
  flock 5 6>&- & lock=$!
  wait $lock
  exec 8>> "$g.lock"
  flock $share 8 6>&- & lock=$!
  wait $lock
  exec 5>&-
}

# A program that asks by itself: it says so with this name, and no script stands around it.
case "${1##*/} ${2:-}" in
*.sh\ * | *.py\ *) asks="" ;;
*\ views) asks=$(grep -qs CARD_TURN_VIEWS "$(command -v "$1")" && [[ " $* " != *" --pair "* ]] && [[ " $* " != *" --grow "* ]] && echo yes) ;;
*) asks="" ;;
esac

if [ "$asks" ]; then
  # Three get ready at a time, and one more who is urgent: each holds a gigabyte of the card's memory and builds with many threads.
  line=$g.line places="1 2 3"
  [ -z "${URGENT:-}" ] || { line=$g.line-urgent places=urgent; }
  exec 7> "$line"
  flock 7 6>&-
  while :; do
    for k in $places; do exec 9> "$g.place-$k"; flock -n 9 && break 2; done
    sleep 0.2 6>&-
  done
  exec 7>&-
  for _ in $(seq 120); do
    free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2> /dev/null | head -n 1) || break
    [ "${free:-9999}" -lt 2500 ] || break
    sleep 0.5 6>&-
  done
  turn=$(mktemp -d "$g.turn.XXXXXX")
  trap 'rm -rf "$g.who/$$" "$turn"' EXIT
  note builds
  export CARD_TURN_VIEWS=$turn BLOOD_THREADS="${BLOOD_THREADS:-12}"
  unset URGENT
  # A group of its own beside those of the other agents, so that the program alone gets most of the processors while it is measured.
  scope="" group=()
  if [ "$kind" = measure ]; then
    place=$(sed -n 's|^0::.*/\([^/]*\.slice\)/[^/]*$|\1|p' /proc/self/cgroup)
    scope=millionfold-card-$$.scope
    group=(systemd-run --user --scope --quiet --collect --unit="$scope" ${place:+--slice="$place"})
    systemd-run --user --scope --quiet --collect ${place:+--slice="$place"} true 2> /dev/null || { scope="" group=(); }
  fi
  weigh() { [ -z "$scope" ] || systemctl --user set-property --runtime "$scope" CPUWeight="$1" 2> /dev/null; }
  # `timeout` makes a group of processes and ends all of it. An hour is for the case that this script is killed by force.
  timeout -k 5 3600 "${group[@]}" "$@" 6>&- 8>&- 9>&- <&0 &
  run=$! lock=""
  rest() { [ "$(cat "$g.quiet" 2> /dev/null)" != $$ ] || rm -f "$g.quiet"; }
  # shellcheck disable=SC2086 # nothing, when nobody waits
  trap 'rest; kill $run $lock 2> /dev/null; wait $run 2> /dev/null; exit 143' TERM INT HUP
  # While one of them measures, the others stand still: that is a matter of seconds, and the times are those of a program alone.
  # `timeout` itself goes on, so that nobody stands still for ever.
  quiet=$g.quiet still=""
  hold() { # hold STOP|CONT
    pgrep -g "$run" | grep -vx "$run" | xargs -r kill -"$1" 2> /dev/null
    still=$([ "$1" = CONT ] || echo yes)
  }
  n=1 m=1 state=builds since=$SECONDS code=0
  while kill -0 "$run" 2> /dev/null; do
    if [ -e "$turn/weigh.$m" ]; then
      # What this program alone has of the card's memory, in megabytes.
      pids=" $(pgrep -g "$run" | tr '\n' ' ')"
      nvidia-smi pmon -c 1 -s m 2> /dev/null | awk -v p="$pids" 'index(p, " " $2 " ") {print $4}' > "$turn/memory"
      mv "$turn/memory" "$turn/memory.$m"
      m=$((m + 1))
    fi
    other=""
    [ $state = has ] || { read -r other < "$quiet"; } 2> /dev/null
    if [ -n "$other" ] && [ "$other" != $$ ] && kill -0 "$other" 2> /dev/null; then
      [ "$still" ] || hold STOP
    elif [ "$still" ]; then
      hold CONT
    fi
    if [ $state = builds ] && [ -e "$turn/ask.$n" ]; then
      note waits
      go_first
      if [ "$kind" = measure ]; then
        echo $$ > "$quiet"
        sleep 0.2 6>&- 8>&- 9>&-
      fi
      weigh 10000
      note has
      state=has since=$SECONDS
      : > "$turn/go.$n"
    elif [ $state = has ] && [ -e "$turn/done.$n" ]; then
      [ "$kind" != measure ] || rm -f "$quiet"
      exec 8>&-
      weigh 100
      note builds
      state=builds since=$SECONDS n=$((n + 1))
    elif [ $state = has ] && [ $((SECONDS - since)) -ge "$limit" ]; then
      code=124 why="ended after $limit s on the card"; break
    elif [ $state = builds ] && [ $((SECONDS - since)) -ge 600 ]; then
      code=124 why="ended, for it has not become ready in ten minutes"; break
    fi
    sleep 0.03 6>&- 8>&- 9>&-
  done
  rest
  if [ $code = 124 ]; then
    kill "$run"
    wait "$run" 2> /dev/null
    echo "card.sh: $why: $(printf '%s ' "$@" | cut -c1-200)" >&2
    exit 124
  fi
  wait "$run" 2> /dev/null
  exit $?
fi

if [ -n "${URGENT:-}" ]; then
  go_first
else
  exec 7> "$g.gate"
  flock 7 6>&-
  exec 5> "$g.front"
  flock -s 5 6>&-
  exec 5>&-
  if [ "$kind" = picture ]; then
    while :; do
      for k in 1 2 3; do exec 9> "$g.slot$k"; flock -n 9 && break 2; done
      sleep 0.3 6>&-
    done
  fi
  exec 8>> "$g.lock"
  flock $share 8 6>&-
fi
if [ "$kind" = measure ]; then
  note has
  exec 7>&-
  unset URGENT
  ONLY_SHARE=yes LIMIT=$limit exec "$(dirname "$0")/bench.sh" "$@"
fi
for _ in $(seq 60); do
  free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2> /dev/null | head -n 1) || break
  [ "${free:-9999}" -lt 1200 ] || break
  sleep 1 6>&-
done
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

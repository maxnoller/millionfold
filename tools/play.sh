#!/bin/bash
# For the owner, who plays on the computer that all agents share. Only the lead calls it, and only when the owner has asked for it: it is the
# one program that opens a window on the owner's display and plays sound.
# usage: tools/play.sh owner-asked [ARGUMENT…]   builds the newest origin/main before everybody else, or takes it if it is built already, starts
#                                                the game, and returns with its exit code
#        tools/play.sh prepare                   only builds, with a turn like everybody, so that the next start takes no time
#        tools/play.sh quiet PID                 only keeps the computer free while PID runs, for a game that somebody has started already
# From the call until the game ends, the graphics card, three of the six turns to build and the long measurements of the processors are
# free. Whoever has the card finishes, five minutes at most. Runs with a town on the card take it off, keep their place in the line and load again
# afterwards (`away` in tools/card.sh), and `tools/card.sh queue` says that the owner plays.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
g=${CARD:-/tmp/millionfold-gpu} turns=${TURNS:-/tmp/millionfold-turn} bench=${BENCH:-/tmp/millionfold-bench}
dir=${PLAY:-${XDG_CACHE_HOME:-$HOME/.cache}/millionfold/play}
parts=(src assets mods package.blood package.lock)

built() { # the program is that of origin/main, or one that differs in nothing the game reads
  [ -x "$dir/millionfold" ] && [ -s "$dir/commit" ] && git -C "$here" diff --quiet "$(cat "$dir/commit")" origin/main -- "${parts[@]}" ':!src/*_tests.blood' 2> /dev/null
}
# The sources lie in a checkout of their own, whose compiler knows all that has not changed since the last time.
build() { # WRAPPER… before the compiler
  local commit
  commit=$(git -C "$here" rev-parse origin/main) || return 1
  if [ -e "$dir/src/.git" ]; then git -C "$dir/src" checkout -q --force --detach "$commit"; else git -C "$here" worktree prune && git -C "$here" worktree add -q --detach "$dir/src" "$commit"; fi || return 1
  (cd "$dir/src" && "$@" blood build millionfold.main -o "$dir/new" --release) > "$dir/build.log" 2>&1 || { tail -n 5 "$dir/build.log" >&2; return 1; }
  # What the game reads lies beside it, so that the next build changes nothing under a game that runs.
  rm -rf "$dir/assets" "$dir/mods"
  cp -R "$dir/src/assets" "$dir/src/mods" "$dir/" && mv "$dir/new" "$dir/millionfold" && echo "$commit" > "$dir/commit"
}

keep_free() {
  exec 6> "$g.who/$$"
  flock 6
  echo "plays $(date +%s) the owner plays, everybody waits until the game ends" > "$g.who/$$"
  exec 5> "$g.play"
  # Others look at it all the time, for a moment each.
  flock -w 3 5 || { echo "play.sh: the owner plays already" >&2; rm -f "$g.who/$$"; exit 2; }
  quiet=$(mktemp -d "$g.quiet.XXXXXX")
  trap 'rm -rf "$g.who/$$" "$quiet"' EXIT
  on() { [ -d "$quiet" ] && kill -0 $$ 2> /dev/null; }
  # Scripts try for a turn once a second, and this stands at the lock itself, so it gets the next one that is free.
  for k in 4 5 6; do
    (exec 9>> "$turns.$k"; flock 9; on || exit; echo "$(date +%H:%M) the owner plays" > "$turns.$k.who"; : > "$quiet/turn"; while on; do sleep 1; done) 5>&- 6>&- &
  done
  (exec 8>> "$bench.lock"; flock 8; while on; do sleep 1; done) 5>&- 6>&- &
  # Nobody loads, neither by a script that does not know `play` yet.
  (exec 7>> "$g.loads"; flock 7; while on; do sleep 1; done) 5>&- 6>&- &
  # Nobody goes for the card any more while somebody holds `first`, so it is the next one.
  (exec 3> "$g.first"; flock 3; exec 8>> "$g.lock"; flock 8; on || exit; echo "has $(date +%s) the owner plays, everybody waits until the game ends" > "$g.who/$$"
    exec 3>&-; while on; do sleep 1; done) 5>&- 6>&- &
}

mkdir -p "$dir" "$g.who"
case "${1:-}" in
owner-asked)
  shift
  timeout 20 git -C "$here" fetch -q origin main 2> /dev/null || echo "play.sh: no answer from GitHub, so this is origin/main as last fetched" >&2
  keep_free
  # Beside the groups of the agents, with a hundred times the share of each.
  place=$(sed -n 's|^0::.*/\([^/]*\.slice\)/[^/]*$|\1|p' /proc/self/cgroup)
  group=(systemd-run --user --scope --quiet --collect ${place:+--slice="$place"} -p CPUWeight=10000)
  "${group[@]}" true 2> /dev/null || group=()
  if ! built; then
    echo "play.sh: builds $(git -C "$here" log -1 --format='%h, %s' origin/main)" >&2
    until [ -e "$quiet/turn" ] && [ "$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)" -gt 5000 ]; do sleep 0.5; done
    if ! BLOOD_JOBS=8 BLOOD_THREADS=8 build "${group[@]}"; then
      [ -x "$dir/millionfold" ] || { echo "play.sh: it cannot be built, and there is none from before" >&2; exit 1; }
      echo "play.sh: it cannot be built, see $dir/build.log, so this is the one from before" >&2
    fi
  fi
  echo "play.sh: starts $(cut -c1-8 "$dir/commit") at $(date +%T)" >&2
  DISPLAY=${DISPLAY:-$(systemctl --user show-environment 2> /dev/null | sed -n 's/^DISPLAY=//p')}
  export DISPLAY MILLIONFOLD_TURN=1
  cd "$dir" || exit 1
  [ ! -e game.log ] || mv game.log before.log
  "${group[@]}" ./millionfold "$@" > game.log 2>&1 5>&- 6>&- &
  game=$!
  trap 'kill $game 2> /dev/null' TERM INT HUP
  wait $game; code=$?
  while kill -0 $game 2> /dev/null; do wait $game; code=$?; done
  echo "play.sh: the game ended at $(date +%T) with exit code $code" >&2
  [ $code = 0 ] || { cp game.log "fault-$(date +%F-%H%M).log"; tail -n 5 game.log >&2; echo "play.sh: what it said stands in $dir/fault-….log" >&2; }
  exit $code ;;
prepare)
  timeout 20 git -C "$here" fetch -q origin main 2> /dev/null
  exec 5> "$g.play"
  flock -n -s 5 || { echo "play.sh: not while the owner plays" >&2; exit 2; }
  exec 5>&-
  built || build "$here/tools/turn.sh" || exit 1
  echo "play.sh: $(cut -c1-8 "$dir/commit") is ready" ;;
quiet)
  [[ "${2:-}" =~ ^[0-9]+$ ]] && kill -0 "$2" || exit 2
  keep_free
  while kill -0 "$2" 2> /dev/null; do sleep 1; done ;;
*) sed -n 2,10p "$0"; exit 2 ;;
esac

#!/bin/sh
# usage: tools/prune.sh [GB]
# Makes the compiler's cache smaller. Caches of checkouts that are gone go at once. If more than GB (12) are left, the
# compiler removes what was used longest ago: about 1 GB for each checkout in use is right, less costs everybody a cold
# start of a minute. That must never happen beside a build, which would lose its packages ("manifest missing"), so new
# turns wait while the running ones end, for ten minutes at most.
set -eu
PATH="$HOME/.blood/bin:$PATH"
cache=${BLOOD_CACHE_DIR:-$HOME/.cache/blood}
turns=${TURNS:-/tmp/millionfold-turn}
size() { du -sm "$cache" | cut -f1; }
before=$(size)
for store in "$cache"/v1/ws/*/; do
  place=$(sed -n 's/.*"physical_path":"\([^"]*\)".*/\1/p' "$store/origin" 2> /dev/null) || continue
  case "$place" in /*) [ -e "$place" ] || { echo "gone: $place"; rm -r "$store"; } ;; esac
done
if [ "$(size)" -gt $((${1:-12} * 1024)) ]; then
  exec 5> "$turns.next-q" 6> "$turns.next-long"
  flock -w 600 5 && flock -w 600 6 || { echo "the queue does not end"; exit 1; }
  end=$(($(date +%s) + 600))
  # Not everybody uses the queue, so the compilers themselves are what counts.
  while pgrep -x blood > /dev/null; do
    [ "$(date +%s)" -lt $end ] || { echo "a compiler is still running, nothing pruned"; exit 1; }
    sleep 1
  done
  blood cache prune --max-gb "${1:-12}"
fi
echo "the cache had $before MB and has $(size) MB"

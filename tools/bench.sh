#!/bin/bash
# usage: tools/bench.sh COMMAND…   Runs a measurement of the processors when it is its turn, in the order of asking, and passes on its exit code.
#        LIMIT=120 tools/bench.sh COMMAND…   lets it run for two minutes (1 if not said, 5 at most); then it is ended with exit code 124
# While it runs it gets most of the processors, whatever the compilers of the others do: it has a group of its own with a hundred
# times the share of any other agent. That halves the disturbance and does not end it, for all still share cores, caches and memory: compare
# two versions in turn, A B A B, and take the fastest of each. Times from another hour, tools/baseline.txt too, say nothing beside others.
# Not for frames: whatever draws needs only `tools/card.sh measure`, which gives it the same share. Never use both for one command.
set -u
[ $# -gt 0 ] || { sed -n 2,6p "$0"; exit 2; }
limit=${LIMIT:-60}
[[ $limit =~ ^[0-9]+$ ]] && [ "$limit" -ge 1 ] && [ "$limit" -le 300 ] || { echo "bench.sh: LIMIT is 1 to 300 seconds" >&2; exit 2; }
if [ "${ONLY_SHARE:-}" != yes ]; then
  case " $* " in *card.sh*) echo "bench.sh: frames need only tools/card.sh measure" >&2; exit 2 ;; esac
  # The kernel serves those who wait for a lock in the order they came.
  exec 8>> "${BENCH:-/tmp/millionfold-bench}.lock"
  flock -n 8 || { start=$SECONDS; flock 8; echo "bench.sh: waited $((SECONDS - start)) s for its turn" >&2; }
fi
export BLOOD_THREADS="${BLOOD_THREADS:-12}"
unset ONLY_SHARE
# Beside the groups of the other agents, so that the desktop keeps its share and the limits on memory hold.
place=$(sed -n 's|^0::.*/\([^/]*\.slice\)/[^/]*$|\1|p' /proc/self/cgroup)
group=(systemd-run --user --scope --quiet --collect ${place:+--slice="$place"} -p CPUWeight=10000)
"${group[@]}" true 2> /dev/null || { group=(); echo "bench.sh: no group of its own here, so the times say less" >&2; }
[ "$BLOOD_THREADS" = 12 ] || echo "bench.sh: with BLOOD_THREADS=$BLOOD_THREADS" >&2
start=$SECONDS
# Whatever the command leaves behind must not keep the lock.
timeout -k 5 "$limit" "${group[@]}" "$@" 8>&- 6>&-
code=$?
[ $code -ne 137 ] || [ $((SECONDS - start)) -lt "$limit" ] || code=124 # it did not listen, and was ended by force
[ $code -ne 124 ] || echo "bench.sh: ended after $limit s; LIMIT=120 gives it more" >&2
exit $code

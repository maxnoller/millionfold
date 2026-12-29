#!/bin/sh
# Everything a change should pass, in about a minute: types, lint, tests, a short soak, the same city on
# 1, 4 and 12 threads, and a short benchmark against tools/baseline.txt.
# Steps that do not need quiet run side by side, on at most six threads together.
#   tools/check.sh          check
#   tools/check.sh save     also store the measured times as the new baseline
set -u
cd "$(dirname "$0")/.." || exit 2
PATH="$HOME/.blood/bin:$PATH"
export PATH BLOOD_THREADS=2 BLOOD_JOBS=2
logs=$(mktemp -d) || exit 2
trap 'rm -rf "$logs"' EXIT
failed=0

# step NAME COMMAND...: runs a command in the background and keeps its output and result.
step() {
    name=$1
    shift
    (
        start=$(date +%s)
        "$@" >"$logs/$name" 2>&1
        echo "$? $(($(date +%s) - start))" >"$logs/$name.done"
    ) &
}

# report NAME LINES: one line for a step that passed, its last lines for one that failed.
report() {
    read -r code seconds <"$logs/$1.done"
    if [ "$code" -eq 0 ]; then
        printf 'ok    %-10s %3ss  %s\n' "$1" "$seconds" "$(tail -n 1 "$logs/$1" | cut -c1-110)"
    else
        printf 'FAIL  %-10s %3ss\n' "$1" "$seconds"
        tail -n "$2" "$logs/$1" | sed 's/^/      /'
        failed=1
    fi
}

lint() {
    # Findings are advice; only a linter that cannot run, or an error, stops the change.
    blood lint >"$logs/findings" 2>&1
    if grep -q ': error' "$logs/findings"; then
        grep ': error' "$logs/findings"
        return 1
    fi
    echo "$(grep -c ' warning lint' "$logs/findings") warnings, $(grep -c ' advice lint' "$logs/findings") pieces of advice"
}

blood check >"$logs/check" 2>&1
echo "$? 0" >"$logs/check.done"
report check 40
[ "$failed" -eq 0 ] || exit 1

step lint lint
step test blood test --release
step build blood build millionfold.stress.main -o "$logs/stress"
wait
report lint 20
report test 40
report build 40

if [ -x "$logs/stress" ]; then
    step soak "$logs/stress" soak "${SEED:-0}" 12 80 8000 jobs=3
    step same "$logs/stress" same 200000 2
    wait
    report soak 40
    report same 10
    # Times mean something only when nobody else measures. Each phase counts by its fastest day.
    if [ "${1:-}" = save ]; then keep=save=tools/baseline.txt; else keep=; fi
    step bench flock /tmp/millionfold-bench.lock env BLOOD_THREADS=4 "$logs/stress" bench 1000000 8 \
        against=tools/baseline.txt limit=60 $keep
    wait
    [ -f "$logs/bench" ] && cat "$logs/bench"
    report bench 0
fi
[ "$failed" -eq 0 ] && echo "all good"
exit "$failed"

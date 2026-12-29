#!/bin/sh
# What a change should pass, in about a minute on a quiet machine: types, lint, the test files of the sources
# that differ from `millionfold`, a short soak, the same city on 1, 4 and 12 threads, and a
# short benchmark against tools/baseline.txt.
# Steps that do not need quiet run side by side, on at most six threads together.
#   tools/check.sh          check
#   tools/check.sh all      with every test, through tools/suite.sh, which queues with everybody else's
#   tools/check.sh save     also store the measured times as the new baseline
#   SEED=100 tools/check.sh soak other seeds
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

# The test files of the sources that differ.
tests=
for f in $(git diff --name-only --diff-filter=d "$(git merge-base HEAD millionfold)" -- 'src/*.blood'); do
    t=${f%_tests.blood}
    t=${t%.blood}_tests.blood
    case " $tests " in *" $t "*) continue ;; esac
    [ -f "$t" ] && tests="$tests $t"
done
[ -n "$tests" ] || tests=src/stress_tests.blood

step lint lint
# shellcheck disable=SC2086 # one word for each file
if [ "${1:-}" = all ]; then step test tools/suite.sh; else step test env BLOOD_THREADS=4 blood test --release --timeout 300 $tests; fi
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

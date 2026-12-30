#!/bin/sh
# All tests in parts that run side by side, one suite at a time on the whole machine. Every test file runs exactly once.
# usage: tools/suite.sh [PARTS] [TEST_FILE...]     without files: all of them
# Prints a line per part and ends with 0 only if every part passed.
cd "$(dirname "$0")/.." || exit 1
export PATH="$HOME/.blood/bin:$PATH"
unset DISPLAY WAYLAND_DISPLAY
if [ -z "$SUITE_LOCKED" ]; then SUITE_LOCKED=1 exec flock /tmp/millionfold-suite.lock "$0" "$@"; fi
parts=${1:-3}
[ $# -gt 0 ] && shift
out=$(mktemp -d)
files=${*:-$(grep -rlE '^[[:space:]]*test ' src --include='*.blood' | xargs ls -S)}
i=0
for f in $files; do echo "$f" >> "$out/part$((i % parts))"; i=$((i + 1)); done
echo "$i files in $parts parts, output in $out"
for p in "$out"/part*; do
  (
    s=$(date +%s)
    # shellcheck disable=SC2046 # one word for each file
    BLOOD_THREADS=3 BLOOD_JOBS=3 blood test --release --timeout 300 --slowest 3 $(cat "$p") > "$p.log" 2>&1
    echo $? > "$p.code"
    echo "$(basename "$p"): exit $(cat "$p.code") after $(($(date +%s) - s)) s, $(grep -E 'listed=' "$p.log" | head -1)"
  ) &
done
wait
bad=0
for c in "$out"/part*.code; do [ "$(cat "$c")" = 0 ] || { bad=1; grep -vE 'pass cases|^ *pass' "${c%.code}.log" | head -60; }; done
[ $bad = 0 ] && rm -r "$out"
exit $bad

#!/bin/sh
# usage: tools/shard.sh PART PARTS
# Runs one part of the test files, dealt out in turn, so that several machines can share the suite.
set -eu
cd "$(dirname "$0")/.."
part=$1 parts=$2
files=$(grep -rlE '^[[:space:]]*test ' src --include='*.blood' | LC_ALL=C sort | awk -v k="$part" -v n="$parts" 'NR % n == k % n')
[ -n "$files" ] || { echo "no tests in part $part of $parts"; exit 1; }
echo "$files"
log=$(mktemp)
tries=0
while :; do
    tries=$((tries + 1))
    code=0
    # shellcheck disable=SC2086 # one word for each file
    blood test --release --timeout 600 --slowest 5 $files > "$log" 2>&1 || code=$?
    # A compiler whose store is cold sometimes cannot start. A test that has run and failed is never repeated.
    if [ "$code" -ne 0 ] && [ "$tries" -lt 4 ] && grep -q "compiler store could not be read" "$log" && ! grep -q "executed=[1-9]" "$log"; then
        echo "the compiler could not start, once more"
        sleep 3
        continue
    fi
    break
done
cat "$log"
exit "$code"

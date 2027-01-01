#!/bin/sh
# What a change should pass before it is pushed: types, errors and warnings of the linter, and the tests of the changed sources. It
# waits its turn, says little, keeps the whole output in a file, and ends with 0 only if everything passed.
#   tools/check.sh                  the sources that differ from origin/main, committed or not, each with its NAME_tests.blood and
#                                   those of `also` below
#   tools/check.sh NAME...          only the tests of these: tools/check.sh land save
#   tools/check.sh -k TEXT NAME...  only the tests with TEXT in their title
#   tools/check.sh long [save]      a soak, the same city on 1, 4 and 12 threads, and a benchmark against tools/baseline.txt;
#                                   SEED=100 takes other seeds, `save` keeps the times as the new baseline
# All tests that a change can reach run on GitHub. To see them: blood test --all-reaching src/NAME.blood --list
set -u
cd "$(dirname "$0")/.." || exit 2
PATH="$HOME/.blood/bin:$PATH"
export PATH BLOOD_THREADS="${BLOOD_THREADS:-2}" BLOOD_JOBS="${BLOOD_JOBS:-2}"
unset DISPLAY WAYLAND_DISPLAY
logs=$(mktemp -d /var/tmp/millionfold-check.XXXXXX) || exit 2
find /var/tmp -maxdepth 1 -user "$(id -un)" -name 'millionfold-check.??????' -mmin +1440 -exec rm -r {} + 2> /dev/null

# How much of the time went by before it was our turn.
waited() {
    said=$logs/$1
    [ "$1" != lint ] || said=$logs/findings
    sed -n 's/^waited \([0-9]* s\) for the turn$/(\1 of them waiting) /p' "$said" | tail -n 1
}

# run NAME LINES COMMAND...: one line if it passed, the lines that matter if not.
run() {
    name=$1 lines=$2
    shift 2
    start=$(date +%s)
    if "$@" > "$logs/$name" 2>&1; then
        printf 'ok    %-6s %3ss  %s%s\n' "$name" $(($(date +%s) - start)) "$(waited "$name")" "$(tail -n 1 "$logs/$name" | cut -c1-110)"
    else
        printf 'FAIL  %-6s %3ss  %sall of it: %s\n' "$name" $(($(date +%s) - start)) "$(waited "$name")" "$logs/$name"
        grep -vE '^ *pass|^query-v2|^wait(ing|ed) |dbg_in_release|\(depth [0-9]+, ' "$logs/$name" | head -n "$lines" | cut -c1-400
        exit 1
    fi
}
lint() {
    # Errors and warnings stop a change, here as on GitHub. Advice on the files of this change is for the reader.
    tools/turn.sh blood lint > "$logs/findings" 2>&1 || { grep -v ': advice lint' "$logs/findings"; return 1; }
    # One piece of advice stops it too: a new field that the tests of saved games do not name may be missing in them.
    if grep ': advice lint\[omitted_default_field\]' "$logs/findings"; then return 1; fi
    echo "no warnings, $(grep ' advice lint' "$logs/findings" | grep -cF "${files:-none}") pieces of advice on these files: $logs/findings"
}

# also FILE: tests that bear another name than the source whose mistakes they find.
also() {
    case "${1#src/}" in
    # Whatever the game names needs a text in both languages, and a page of the handbook.
    world.blood | words.blood | *_words.blood | text.blood | names.blood | catalogue.blood | scene.blood | handbook.blood | book.blood | *_pages.blood)
        echo src/text_tests.blood src/handbook_tests.blood ;;
    esac
}

if [ "${1:-}" = long ]; then
    run build 40 tools/turn.sh blood build millionfold.stress.main -o "$logs/stress" --release
    run soak 40 "$logs/stress" soak "${SEED:-0}" 12 80 8000 jobs=3
    run same 10 "$logs/stress" same 200000 2
    if [ "${2:-}" = save ]; then keep=save=tools/baseline.txt; else keep=; fi
    # Only on a quiet computer: beside the compilers of others an unchanged game is up to 60 % slower than these stored times.
    LIMIT=120 BLOOD_THREADS=4 tools/bench.sh "$logs/stress" bench 1000000 8 against=tools/baseline.txt limit=60 $keep
    exit
fi

title=
if [ "${1:-}" = -k ]; then title=$2; shift 2; fi
if [ $# -gt 0 ]; then
    files=$(for n; do n=${n#src/}; n=${n%.blood}; echo "src/${n%_tests}.blood"; done)
else
    files=$({ git diff --name-only --diff-filter=d "$(git merge-base HEAD origin/main)" -- 'src/*.blood'; git ls-files -o --exclude-standard -- 'src/*.blood'; } | sort -u)
fi
tests=$(for f in $files; do t=${f%_tests.blood}; t=${t%.blood}_tests.blood; [ -f "$t" ] && echo "$t"; [ $# -gt 0 ] || also "$f" | tr ' ' '\n'; done | sort -u)
run check 60 tools/turn.sh blood check
[ $# -gt 0 ] || run lint 20 lint
[ -n "$tests" ] || { echo "no test file belongs to ${files:-this change}"; exit 0; }
# shellcheck disable=SC2086 # one word for each file
run test 80 tools/turn.sh blood test --release --timeout 300 $tests ${title:+-k "$title"}

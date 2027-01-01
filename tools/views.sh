#!/bin/sh
# views.sh BEFORE AFTER DIR [VIEW...]   Takes the reference views of docs/views.md with two programs and puts them side by side:
# DIR/VIEW.jpg for each, small enough for tools/pictures.sh, and DIR/table.md with what they cost, for the text of a pull request.
# BEFORE and AFTER are programs, or folders with pictures that `millionfold views` took earlier. LEVEL=high takes another level,
# FILM=1 counts what flickers, PICTURES=1 measures nothing and lets others use the card at the same time.
set -eu
[ $# -ge 3 ] || { sed -n 2,5p "$0"; exit 2; }
cd "$(dirname "$0")/.."
before=$1; after=$2; dir=$3; shift 3
unset DISPLAY WAYLAND_DISPLAY
mkdir -p "$dir"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
program=""
kind=measure; [ -z "${PICTURES:-}" ] || kind=picture
queue=${QUEUE:-tools/card.sh}
turn() { # turn picture|measure COMMAND...
    if [ -x "$queue" ]; then "$queue" "$@"; else shift; flock /tmp/millionfold-gpu.lock "$@"; fi
}
# Programs that ask for the card by themselves do so for each view and load the town once. An older one has the card from its start to
# its end, so it starts for each view, that others get at the card in between; then the other one does the same, to be compared.
asks=yes
for p in "$before" "$after" "$queue"; do [ -d "$p" ] || grep -qs CARD_TURN_VIEWS "$p" || asks=""; done
take() { # take WHICH SOURCE VIEW...
    which=$1; from=$2; shift 2
    if [ -d "$from" ]; then ln -s "$(realpath "$from")" "$work/$which"; return; fi
    program=$(realpath "$from")
    # shellcheck disable=SC2046 # one word for each view
    [ $# -gt 0 ] || set -- $(sed -n 's/^\([a-z][a-z-]*\) .*/\1/p' assets/views.txt)
    if [ -z "$asks" ]; then for view; do one "$view"; done; return; fi
    # One start for each town: after another town a few small things are different.
    large=$(awk '$2 == "million" {printf " %s ", $1}' assets/views.txt) small=""
    for view; do case "$large" in *" $view "*) one "$view" ;; *) small="$small $view" ;; esac; done
    # shellcheck disable=SC2086
    [ -z "$small" ] || one $small
}
one() { # one VIEW...
    # 75: the card's memory was full meanwhile, so the times do not count. Once more, then it is an error.
    once "$@" || { [ $? -eq 75 ] && once "$@"; }
}
once() {
    # shellcheck disable=SC2086
    turn "$kind" "$program" views "$work/$which" "$@" --level "${LEVEL:-best}" ${PICTURES:+--pictures} ${FILM:+--film} --hidden
}
# The towns are grown before the card is asked for. Programs from before January 2027 cannot do that alone: they do it with the first view.
if [ -f "$after" ] && grep -q "views --grow" "$after"; then "$(realpath "$after")" views --grow "$@"; fi
if [ -f "$after" ]; then program=$(realpath "$after"); elif [ -f "$before" ]; then program=$(realpath "$before"); fi
[ -n "$program" ] || { echo "one of the two has to be a program" >&2; exit 2; }
# Both at once: each gets ready while the other draws, and the same view of both is measured within seconds.
(take before "$before" "$@") & first=$!
(take after "$after" "$@") & second=$!
trap 'pkill -P "$first,$second"; kill $first $second 2> /dev/null; wait; rm -rf "$work"; exit 143' TERM INT HUP
failed=0
wait $first || failed=$?
wait $second || failed=$?
[ $failed -eq 0 ] || exit $failed
"$program" views --pair "$work/before" "$work/after" "$work/sheets" "$@" 2> "$dir/table.md"
for sheet in "$work"/sheets/*.png; do
    out="$dir/$(basename "$sheet" .png).jpg"
    for q in 2 3 4 5 7 9 12; do
        ffmpeg -v error -y -i "$sheet" -q:v $q "$out"
        [ "$(wc -c < "$out")" -gt 600000 ] || break
    done
done
cat "$dir/table.md"

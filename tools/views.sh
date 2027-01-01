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
take() { # take WHICH SOURCE VIEW...
    which=$1; from=$2; shift 2
    if [ -d "$from" ]; then ln -s "$(realpath "$from")" "$work/$which"; return; fi
    program=$(realpath "$from")
    # A few views at a time, so that others get at the card in between and the desktop does not stand still.
    # shellcheck disable=SC2046 # one word for each view
    [ $# -gt 0 ] || set -- $(sed -n 's/^\([a-z][a-z-]*\) .*/\1/p' assets/views.txt)
    while [ $# -gt 0 ]; do
        some=""
        for _ in 1 2 3 4; do [ $# -eq 0 ] || { some="$some $1"; shift; }; done
        # shellcheck disable=SC2086
        turn "$kind" "$program" views "$work/$which" $some --level "${LEVEL:-best}" ${PICTURES:+--pictures} ${FILM:+--film} --hidden
    done
}
take before "$before" "$@"
take after "$after" "$@"
[ -n "$program" ] || { echo "one of the two has to be a program" >&2; exit 2; }
"$program" views --pair "$work/before" "$work/after" "$work/sheets" "$@" 2> "$dir/table.md"
for sheet in "$work"/sheets/*.png; do
    out="$dir/$(basename "$sheet" .png).jpg"
    for q in 2 3 4 5 7 9 12; do
        ffmpeg -v error -y -i "$sheet" -q:v $q "$out"
        [ "$(wc -c < "$out")" -gt 600000 ] || break
    done
done
cat "$dir/table.md"

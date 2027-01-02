#!/bin/sh
# What has changed for the player. Every pull request that a player notices brings a file of its own, changes/AREA-TOPIC.md,
# with one or more points ("- **Bold name**: what is different"), so that no two of them write in the same place.
#   tools/notes.sh next           shows them all, and says which file is not a list of points (CI does this)
#   tools/notes.sh join 0.4.0     moves them into CHANGELOG.md as the section of this version, sorted by area (tools/release.sh does it)
#   tools/notes.sh join 0.4.0 FILE   takes the text in FILE for it, which a person has written from them. Its first line says what it knows:
#                                 <!-- notes up to COMMIT -->. If a note is newer than that commit, this names it and does nothing
#   tools/notes.sh v0.4.0         prints the text of a release: that section, and how to start and check the archive
set -eu
cd "$(dirname "$0")/.."
idle="What comes next stands in \`changes\`, one file for each change."
section() { awk -v n="## $1" '$0 == n { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md; }
points() { for f in changes/*.md; do [ ! -f "$f" ] || [ "$f" = changes/README.md ] || echo "$f"; done; }

case "${1:-}" in
next)
    for f in $(points); do
        # A point begins with "- ", and its further lines with two spaces.
        if [ ! -s "$f" ] || [ "$(head -c 2 "$f")" != "- " ] || grep -nvE '^(- |  )[^ ]' "$f"; then echo "$f is not a list of points" >&2; exit 1; fi
        cat "$f"
    done
    exit ;;
join)
    number=${2:?which version?}
    [ -z "$(section "$number")" ] || { echo "CHANGELOG.md has $number already" >&2; exit 1; }
    "$0" next > /dev/null
    new=$(mktemp)
    trap 'rm -f "$new"' EXIT
    # shellcheck disable=SC2046 # the names have no spaces
    if [ -n "${3:-}" ]; then
        known=$(sed -n '1s/^<!-- notes up to \([0-9a-f]*\) -->$/\1/p' "$3")
        { [ -n "$known" ] && git merge-base --is-ancestor "$known" HEAD 2> /dev/null; } ||
            { echo "the first line of $3 has to be <!-- notes up to COMMIT -->, with a commit of this branch" >&2; exit 1; }
        later=$(git diff --name-only --diff-filter=d "$known" -- changes ':!changes/README.md')
        [ -z "$later" ] || { echo "$3 does not know of these notes yet:" >&2; echo "$later" >&2; exit 1; }
        sed -e 1d -e "/^## $number\$/d" "$3" | sed '/./,$!d' > "$new"
        echo >> "$new"
    elif [ -n "$(points)" ]; then tools/notes_join.py $(points) > "$new"; fi
    [ -s "$new" ] || { echo "nothing has changed" >&2; exit 1; }
    awk -v file="$new" -v number="$number" -v idle="$idle" '
        $0 == "## Next" { print; print ""; print idle; print ""; print "## " number; print ""
            while ((getline line < file) > 0) print line
            skip = 1; next }
        /^## / { skip = 0 }
        !skip' CHANGELOG.md > "$new.all"
    mv "$new.all" CHANGELOG.md
    for f in $(points); do rm "$f"; done
    exit ;;
v*) tag=$1 ;;
*) sed -n 2,8p "$0"; exit 2 ;;
esac

number=${tag#v}
[ -z "$(points)" ] || { echo "changes/ still holds points: tools/notes.sh join ${number%%-*}" >&2; exit 1; }
text=$(section "${number%%-*}")
[ -n "$text" ] || { echo "CHANGELOG.md says nothing about $number" >&2; exit 1; }
name=millionfold-$tag-linux-x86_64.tar.gz
cat <<N
![Towers beside a wide river in the evening sun](https://raw.githubusercontent.com/maxnoller/millionfold/$tag/docs/pictures/evening.jpg)
$text

## Start it

For Linux on x86-64 (Ubuntu 22.04 or newer, or similar) with X11 or XWayland and OpenGL 4.3:

\`\`\`sh
tar -xzf $name
millionfold-$tag-linux-x86_64/play.sh
\`\`\`

To make sure that the archive is the one that CI built from this version:

\`\`\`sh
sha256sum -c $name.sha256
gh attestation verify $name --repo maxnoller/millionfold
\`\`\`
N

#!/bin/sh
# A new version of the game. AGENTS.md says when there is one and what it waits for; the lead reads, merges and tags.
#   tools/release.sh check 0.4.0           says of each condition whether it holds, from results that exist, in seconds
#   tools/release.sh start soak|medals     starts what takes minutes: the long runs on GitHub (all, or those whose name fits a third
#                                          word), or the medals of the scenarios, also there, whose table stays for `check`
#   tools/release.sh prepare 0.4.0         makes the branch release/0.4.0 from origin/main: the notes joined, the numbers of the
#                                          README, the town for assets/old_saves, and the pictures if PICTURES=1 (they need the card).
#                                          NOTES=FILE takes a finished text for the notes, see tools/notes.sh
# `check` says "ok", "NO" (the release waits for it), "prepare" (that command does it) or "look" (only a person can tell), and ends
# with 1 if there is a NO. FRESH=24 is how many hours older than main a long run may be.
set -eu
cd "$(dirname "$0")/.."
usage() { sed -n 2,11p "$0"; exit 2; }
verb=${1:-}
fresh=${FRESH:-24}
main=${MAIN:-origin/main} # another one only to try this script
kept=$HOME/.cache/millionfold/medals.txt
pictures=tools/readme_pictures.py
ok() { echo "ok       $*"; }
no() { echo "NO       $*"; }
todo() { echo "prepare  $*"; }
look() { echo "look     $*"; }
api() { gh api "repos/{owner}/{repo}/$1" --jq "$2"; }
# The time of a commit, and how many merges have come after it.
at() { git log -1 --format=%ct "$1"; }
released() { git rev-parse "refs/released/$last^{commit}"; }
since() { git rev-list --count "$1..$main"; }
known() { git cat-file -e "$1^{commit}" 2> /dev/null; }
new_enough() { [ $(($(at "$main") - $(at "$1"))) -le $((fresh * 3600)) ]; }

version() {
    case "${1:-}" in *[!0-9.]* | "") usage ;; *.*.*) number=$1 ;; *) usage ;; esac
    # The tags as GitHub has them, in a place of their own: those of a clone may be older, and are not touched.
    git fetch -q --no-tags origin main '+refs/tags/v*:refs/released/v*'
    last=$(git for-each-ref --format='%(refname:lstrip=2)' refs/released | grep -xE 'v[0-9]+\.[0-9]+\.[0-9]+' | sort -V | tail -1)
    [ "$(printf '%s\n' "$last" "v$number" | sort -V | tail -1)" = "v$number" ] && [ "$last" != "v$number" ] ||
        { echo "$last is out already" >&2; exit 2; }
}

# The newest run in which all tests ran, not one that only looked whether there is something new.
tests() {
    for run in $(api "actions/workflows/hourly.yml/runs?branch=main&status=completed&per_page=100" \
        '.workflow_runs[] | select(.conclusion == "success" or .conclusion == "failure") | "\(.id),\(.conclusion),\(.head_sha),\(.html_url)"'); do
        id=${run%%,*}; rest=${run#*,}; result=${rest%%,*}; rest=${rest#*,}; commit=${rest%%,*}
        [ "$(api "actions/runs/$id/jobs?per_page=100" '[.jobs[] | select(.name | startswith("all / "))] | length')" -gt 0 ] || continue
        if [ "$result" = success ]; then ok "all tests passed at $(short "$commit"), $(since "$commit") merges ago"
        else no "all tests: the last complete run failed at $(short "$commit"), ${rest#*,}"; fi
        return
    done
    no "all tests: no complete run found"
}
short() { echo "$1" | cut -c1-8; }

# Each of the long runs counts by its newest result, for after a repair only the one that failed is started again.
soak() {
    found=$(mktemp)
    api "actions/workflows/soak.yml/runs?status=completed&per_page=12" '.workflow_runs[] | "\(.id) \(.head_sha)"' | while read -r id commit; do
        known "$commit" && new_enough "$commit" || continue
        api "actions/runs/$id/jobs?per_page=100" '.jobs[] | select(.conclusion == "success" or .conclusion == "failure") | "\(.conclusion) \(.name)"' |
            sed "s/^/$commit /"
    done > "$found"
    missing="" failed="" oldest=""
    names=$(mktemp)
    git show "$main:.github/workflows/soak.yml" | grep -o '"name[\\]*": *[\\]*"[^"\\]*' | sed 's/.*"//' > "$names"
    while read -r name; do
        line=$(grep -m 1 -E "^[0-9a-f]+ [a-z]+ $name\$" "$found" || true)
        case "$line" in
        "") missing="$missing, $name" ;;
        *" failure "*) failed="$failed, $name ($(short "$line"))" ;;
        *) [ -n "$oldest" ] && [ "$(at "$oldest")" -le "$(at "${line%% *}")" ] || oldest=${line%% *} ;;
        esac
    done < "$names"
    rm -f "$found" "$names"
    [ -z "$failed" ] || no "long runs that failed: ${failed#, }"
    [ -z "$missing" ] || no "long runs without a result of the last $fresh hours: ${missing#, } (tools/release.sh start soak)"
    [ -n "$failed$missing" ] || ok "all long runs are clean, the oldest at $(short "$oldest"), $(since "$oldest") merges ago"
}

towns() {
    readme=assets/old_saves/README.md
    row=$(grep -F "release \`$last\`" $readme || true)
    if [ -n "$row" ]; then ok "$(ls assets/old_saves/*.city | wc -l) towns of older versions open: the tests of all of them belong to the complete run"
    else no "no town of $last in assets/old_saves"; fi
    row=$(grep -F "release \`v$number\`" $readme | tail -1 || true)
    if [ -z "$row" ]; then todo "the town that $number leaves in assets/old_saves"; return; fi
    commit=$(echo "$row" | cut -d'|' -f3 | tr -d ' ')
    moved=$(git rev-list --count "$commit..$main" -- src/save.blood)
    if [ "$moved" = 0 ]; then ok "the town that $number leaves was written at $commit, and the format of saves has not changed since"
    else no "the town that $number leaves was written at $commit, and src/save.blood has changed $moved times since: write it again"; fi
}

faults() {
    open=$(api "issues?labels=bug&state=open&per_page=50" '.[] | select(.pull_request | not) | "#\(.number) \(.title)"')
    if [ -z "$open" ]; then ok "nobody has reported an open fault (issues with the label bug)"; else look "open faults: $(echo "$open" | paste -sd ';')"; fi
    open=$(api "pulls?state=open&per_page=100" '.[] | select(.title | test("crash|hang|freez|\\blos[est]|open again|cannot be opened|killed"; "i")) | "#\(.number) \(.title)"')
    if [ -n "$open" ]; then look "open pull requests that may repair a crash or a lost town: $(echo "$open" | paste -sd ';')"
    else look "no open pull request speaks of a crash or a lost town; what the agents have reported, only the lead knows"; fi
}

medals() {
    commit=$(sed -n 1p "$kept" 2> /dev/null || true)
    if [ -z "$commit" ] || ! known "$commit" || ! new_enough "$commit"; then
        no "medals: no table of the last $fresh hours${commit:+, the last is of $(short "$commit")} (tools/release.sh start medals, five minutes)"
        return
    fi
    if ! git diff --quiet "$commit" "$main" -- src/scenario.blood; then
        no "medals: the scenarios have changed since the table of $(short "$commit") (tools/release.sh start medals, five minutes)"
        return
    fi
    # Gold has to be won by some games of a scenario, and by less than half of the plain ones ("hands 1").
    wrong=$(awk '/^DAYS / { s = $2; sub(/,.*/, "", s); match($0, /gold [0-9]+/); g = substr($0, RSTART + 5, RLENGTH - 5) + 0
            n = 0; rest = $0; sub(/;.*/, "", rest); k = split(rest, w, /[ ,]+/); for (i = 1; i < k; i++) if (w[i] ~ /^(gold|silver|bronze|lost)$/) n += w[i + 1]
            seen[s] = 1; gold[s] += g; if (/hands 1:/ && g * 2 >= n) print s " is free (gold in " g " of " n ")" }
        END { for (s in seen) if (!gold[s]) print "nobody won gold in " s; if (length(seen) < 10) print "only " length(seen) " scenarios have a line" }' "$kept" | paste -sd ';')
    if [ -z "$wrong" ]; then ok "gold can be won in every scenario and is not free, at $(short "$commit"), $(since "$commit") merges ago: $kept"
    else
        case "$wrong" in *"nobody won"* | *only*) tell=no ;; *) tell=look ;; esac
        $tell "medals at $(short "$commit"): $(echo "$wrong" | sed 's/;/; /g') ($kept, and the first lines of tools/medals.sh say what is right)"
    fi
}

notes() {
    if [ -n "$(awk -v n="## $number" '$0 == n' CHANGELOG.md)" ]; then
        lines=$(awk -v n="## $number" '$0 == n { on = 1; next } /^## / { on = 0 } on && /^- /' CHANGELOG.md | wc -l)
        if [ "$lines" -gt 60 ]; then look "$number has $lines points in CHANGELOG.md: too many to read, a person shortens them"
        else ok "$number has $lines points in CHANGELOG.md"; fi
        [ "$(find changes -name '*.md' ! -name README.md | wc -l)" = 0 ] || no "changes/ still holds points that came later: put them into CHANGELOG.md by hand"
    elif wrong=$(tools/notes.sh next 2>&1 > /dev/null); then todo "$(tools/notes.sh next | grep -c '^- ') points in changes/ become the section $number"
    else no "$wrong"; fi
}

# What the window "What is new" says, as it stands on main. Its form is for the tests: src/whatsnew_tests.blood.
news() {
    text=$(git show "$main:assets/news.txt" 2> /dev/null || true)
    top=$(echo "$text" | sed -n 's/^# //p' | head -1)
    lines=$(echo "$text" | awk '/^# / {n++; next} n == 1 && NF {k++} END {print k + 0}')
    if [ "$top" != "$number" ]; then no "assets/news.txt begins with ${top:-nothing} and not with $number: somebody writes its one to five lines"
    elif [ "$lines" = 0 ]; then no "assets/news.txt has no line for $number"
    else ok "the window \"What is new\" has lines for $number: $lines"; fi
}

readme() {
    if wrong=$(python3 tools/readme_numbers.py); then ok "numbers of the README: $wrong"; else todo "numbers of the README: $(echo "$wrong" | paste -sd ';')"; fi
    look "the table \"A million, measured\" is written by hand, and was last changed $(git log -1 --format=%cs -G'A day in the city|A picture, usual|Memory of the simulation' -- README.md)"
    old="" count=0 released=$(at "$(released)")
    for f in $(grep -oE 'docs/pictures/[a-z0-9-]+\.(jpg|png)' README.md | sort -u); do
        count=$((count + 1))
        c=$(git log -1 --format=%H -- "$f")
        [ -n "$c" ] && [ "$(at "$c")" -gt "$released" ] && continue
        old="$old ${f##*/} ($(since "$c"))"
    done
    if [ -z "$old" ]; then ok "all $count pictures of the README are newer than $last"
    else no "pictures of the README that are not newer than $last (merges since):$old${pictures:+; $pictures}"; fi
}

case "$verb" in
check)
    version "${2:-}"
    hours=$((($(at "$main") - $(at "$(released)")) / 3600))
    echo "$number: $(since "$(released)") merges in $hours hours since $last; this checkout is at $(git rev-parse --short HEAD), main at $(git rev-parse --short "$main")"
    # GitHub takes seconds to answer, so all are asked side by side.
    said=$(mktemp -d)
    for part in tests soak towns faults medals notes news readme; do $part > "$said/$part" 2>&1 & done
    wait
    (cd "$said" && cat tests soak towns faults medals notes news readme) | tee "$said/all"
    bad=$(grep -c '^NO ' "$said/all" || true)
    [ "$(grep -cE '^(ok|NO|prepare|look) ' "$said/all")" = "$(wc -l < "$said/all")" ] || { echo "a part of this check did not work" >&2; bad=1; }
    rm -rf "$said"
    [ "$bad" = 0 ] ;;
start)
    case "${2:-}" in
    soak) gh workflow run soak.yml --ref main ${3:+-f only="$3"}; echo "the long runs begin: gh run list --workflow soak.yml" ;;
    medals)
        # They belong to a commit, and GitHub gets the committed state.
        new=$(mktemp)
        git rev-parse HEAD > "$new"
        tools/medals.sh | tee -a "$new"
        grep -q '^DAYS' "$new" || { echo "no table came back" >&2; rm -f "$new"; exit 1; }
        mkdir -p "$(dirname "$kept")"; mv "$new" "$kept" ;;
    *) usage ;;
    esac ;;
prepare)
    version "${2:-}"
    [ -z "$(git status --porcelain)" ] || { echo "this checkout has changes of its own" >&2; exit 2; }
    said=$(news)
    case "$said" in NO*) echo "$said" >&2; exit 2 ;; esac
    work=$(mktemp -d -p /var/tmp release.XXXX)
    trap 'rm -rf "$work"' EXIT
    [ -z "${NOTES:-}" ] || cp "$NOTES" "$work/notes"
    from=$(git branch --show-current)
    from=${from:-$(git rev-parse HEAD)}
    git switch -q --no-track -c "release/$number" "$main"
    commit=$(git rev-parse --short=7 HEAD)
    n=$(($(ls assets/old_saves/old*.city | sed 's/.*old\([0-9]*\)\.city/\1/' | sort -n | tail -1) + 1))
    # What ends half way leaves nothing behind.
    undo() {
        rm -rf "$work"
        [ -z "$from" ] || { rm -f "assets/old_saves/old$n.city"; git checkout -qf "$from"; git branch -qD "release/$number"; echo "nothing was prepared" >&2; }
    }
    trap undo EXIT
    trap 'exit 130' INT TERM HUP
    # First what fails in a second.
    tools/notes.sh join "$number" ${NOTES:+"$work/notes"}
    python3 tools/readme_numbers.py --write
    echo "-- the town that $number leaves"
    tools/turn.sh blood build millionfold.oldtown.main -o "$work/oldtown" --release
    # It ends with 1 if the game refused one of its orders, and then the town is not what it should be.
    "$work/oldtown" "$work" "old$n" > "$work/said" 2>&1 || { cat "$work/said" >&2; exit 1; }
    cat "$work/said"
    python3 tools/release_town.py "old$n" "$number" "$commit" "$work/said"
    cp "$work/old$n.city" assets/old_saves/
    if [ -n "${PICTURES:-}" ]; then
        echo "-- pictures"
        tools/turn.sh blood build millionfold.main -o "$work/millionfold" --release
        "$pictures" "$work/millionfold"
    fi
    git add -A
    git commit -qm "Version $number"
    from=""
    cat <<N
release/$number is ready here. What is left:
  1. CHANGELOG.md: read the section $number, and shorten it by hand to what a player wants to know
  2. tools/release.sh check $number, and tools/check.sh old_saves save_fields for the new town
  3. git push -u origin HEAD, the pull request, and after its merge the tag v$number on that commit
N
    ;;
*) usage ;;
esac

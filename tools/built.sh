#!/bin/bash
# usage: tools/built.sh PROGRAM…   Of which commit a program is, and whether its branch has gone on since.
# Prints for each program whose branch has: NUMBER COMMIT BRANCH PROGRAM, the number of own commits since that change the game. Nothing for a
# program that is up to date, came from `main` or from no branch, or was not noted by tools/turn.sh, which
# built it, or tools/program.sh, which brought it (`state` or `commit`, `note`).
# A program is known by its content, so copies and other names do not matter. Of the sources count all that end up in a program, and
# not their commit alone: who builds first and commits the same afterwards is up to date, and so is who only brings in `main`.
built=${BUILT:-${XDG_CACHE_HOME:-$HOME/.cache}/millionfold/built}
parts=(src package.blood package.lock)
what() { grep -v '_tests\.blood$' | sort | sha1sum | cut -c1-40; }
of_commit() { git ls-tree -r "$1" -- "${parts[@]}" | awk '{ print $3, $4 }' | what; }

case "${1:-}" in
"" | -*) sed -n 2,6p "$0"; exit 2 ;;
state) # COMMIT BRANCH STATE of the sources here, also of what is not committed
  top=$(git rev-parse --show-toplevel 2> /dev/null) && cd "$top" && head=$(git rev-parse -q --verify HEAD) || exit 1
  changed=$({ git diff --name-only HEAD -- "${parts[@]}"; git ls-files -o --exclude-standard -- src; } | sort -u)
  state=$(
    git ls-tree -r HEAD -- "${parts[@]}" | awk -v changed="$changed" 'BEGIN { split(changed, l, "\n"); for (k in l) gone[l[k]] } !($4 in gone) { print $3, $4 }' |
      cat - <(while read -r f; do [ ! -f "$f" ] || echo "$(git hash-object "$f") $f"; done <<< "$changed") | what
  )
  echo "$head $(git symbolic-ref -q --short HEAD || echo -) $state $(git rev-parse --path-format=absolute --git-common-dir)"
  ;;
commit) # COMMIT BRANCH MADE_OF: the same line for a program that was built elsewhere, of the sources of MADE_OF
  echo "$2 $3 $(of_commit "$4") $(git rev-parse --path-format=absolute --git-common-dir)"
  ;;
note) # PROGRAM STATE, as `state` said it before the build
  [ -f "$2" ] && [ "${3:-}" ] && mkdir -p "$built" || exit 1
  echo "$3" > "$built/.$$" && mv "$built/.$$" "$built/$(sha1sum "$2" | cut -c1-40)"
  find "$built" -type f -mtime +14 -delete
  ;;
*)
  sha1sum "$@" 2> /dev/null | while read -r is program; do
    read -r commit branch state repo 2> /dev/null < "$built/$is" || continue
    case "$branch" in - | main) continue ;; esac
    export GIT_DIR=$repo
    head=$(git rev-parse -q --verify "refs/heads/$branch") && [ "$head" != "$commit" ] || continue
    for c in $(git rev-list --first-parent -n 30 "$commit..$head"); do
      [ "$(of_commit "$c")" != "$state" ] || { commit=$c; break; }
    done
    since=$(git rev-list --first-parent --no-merges --count "$commit..$head" ^origin/main -- "${parts[@]}" ':!src/*_tests.blood')
    [ "${since:-0}" != 0 ] || continue
    # A branch also builds `main`, to compare with it: its files in the folder of the branch, or a program whose content is the same.
    for c in $(git merge-base "$commit" origin/main) $(git rev-list --first-parent -n 20 origin/main -- "${parts[@]}"); do
      [ "$(of_commit "$c")" != "$state" ] || continue 2
    done
    echo "$since ${commit:0:8} $branch $program"
  done
  ;;
esac

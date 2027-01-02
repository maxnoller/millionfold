#!/bin/bash
# usage: tools/program.sh COMMIT|PULL_REQUEST|main OUT
# The game of a state that GitHub has built already, in seconds and without a turn here: for the "before" of a comparison
#   tools/program.sh main build/before                                         the newest state of main
#   tools/program.sh "$(git merge-base HEAD origin/main)" build/before         the one that this branch started from or brought in last
#   tools/program.sh 333 build/after                                           pull request 333, together with main as it was then
# Every merge that changes the game is packed (.github/workflows/program.yml), and every pull request that is no draft; they stay for 14
# days. Options and processor are those of `blood build --release` here. It reads the assets of the folder it is started in, like any other.
# If there is none for a commit, this names the nearest one and ends with 1. All checkouts share the last twenty programs.
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# = 2 ] || { sed -n 2,9p "$0"; exit 2; }
what=$1
out=$(realpath -m "$OLDPWD/$2")
[[ $2 != /* ]] || out=$2
kept=${PROGRAMS:-${XDG_CACHE_HOME:-$HOME/.cache}/millionfold/programs}
name=millionfold-linux-x86_64
api="repos/{owner}/{repo}"
parts=(src package.blood package.lock ':!src/*_tests.blood')
mkdir -p "$kept" "$(dirname "$out")"

git fetch -q --no-tags origin main 2> /dev/null || echo "GitHub does not answer, so main is the one known here" >&2
pull=""
case "$what" in
main) commit=$(git rev-parse origin/main) branch=main ;;
[0-9] | [0-9][0-9] | [0-9][0-9][0-9] | [0-9][0-9][0-9][0-9] | [0-9][0-9][0-9][0-9][0-9])
  pull=$what
  read -r commit branch from < <(gh api "$api/pulls/$pull" --jq '"\(.head.sha) \(.head.ref) \(.head.repo.full_name == .base.repo.full_name)"')
  [ "$from" = true ] || { echo "pull request $pull comes from another repository. What is fetched here is run here, so its program is not taken" >&2; exit 1; } ;;
*)
  commit=$(git rev-parse -q --verify "$what^{commit}") || { echo "no commit $what here" >&2; exit 2; }
  branch=-
  ! git merge-base --is-ancestor "$commit" origin/main || branch=main ;;
esac

# Two that want the same program fetch it once.
exec 9> "$kept/.lock"
flock 9

# Anybody may open a pull request here, and GitHub packs that too. So only runs for a commit of our own repository count, whatever the
# commit or the branch is called.
ours='select(.head_repository.id == .repository.id)'
# have COMMIT: the newest packed program of a run for this commit, as "RUN", or nothing
have() {
  for run in $(gh api "$api/actions/runs?head_sha=$1&per_page=50" --jq ".workflow_runs[] | $ours | .id"); do
    [ -z "$(gh api "$api/actions/runs/$run/artifacts?name=$name" --jq '.artifacts[] | select(.expired | not) | .id')" ] || { echo "$run"; return; }
  done
}
# On main many merges change no program, and then the one before has the same.
alike() {
  for c in $(git rev-list --first-parent -n 30 "$1"); do
    git diff --quiet "$c" "$1" -- "${parts[@]}" || return 0
    echo "$c"
  done
}
found="" run=""
states=$commit
[ "$branch" != main ] || states=$(alike "$commit")
for c in $states; do [ ! -s "$kept/$c/about" ] || { found=$c; break; }; done
if [ -z "$found" ]; then
  for c in $states; do run=$(have "$c"); [ -z "$run" ] || { found=$c; break; }; done
fi
if [ -z "$found" ]; then
  echo "GitHub has no program of $what$([ "$what" = "${commit:0:${#what}}" ] || echo ", ${commit:0:8}")." >&2
  [ -z "$(gh api "$api/actions/runs?head_sha=$commit&per_page=50" --jq ".workflow_runs[] | $ours | select(.status != \"completed\") | .id")" ] ||
    echo "It is at work on this commit: a program takes about three minutes from the merge, in a pull request six." >&2
  # The nearest on main: the fewest merges that change the game in between.
  from=$(git merge-base "$commit" origin/main 2> /dev/null || git rev-parse origin/main)
  best="" least=9999
  for c in $(gh api "$api/actions/artifacts?name=$name&per_page=100" --jq '.artifacts[] | select(.expired | not) | select(.workflow_run.head_branch == "main" and .workflow_run.head_repository_id == .workflow_run.repository_id) | .workflow_run.head_sha' | awk '!seen[$0]++'); do
    between=$(git rev-list --first-parent --count "$c...$from" -- "${parts[@]}" 2> /dev/null) || continue
    [ "$between" -ge "$least" ] || { best=$c least=$between; }
  done
  [ -z "$best" ] || echo "The nearest of main is $(git log -1 --format='%h, "%s"' "$best"), $least merges away that change the game: tools/program.sh ${best:0:8} $2" >&2
  exit 1
fi

to=$kept/$found
if [ ! -s "$to/about" ]; then
  work=$(mktemp -d "$kept/.new.XXXX")
  trap 'rm -rf "$work"' EXIT
  gh run download "$run" -n "$name" -D "$work"
  (cd "$work" && sha256sum --quiet -c ./*.sha256) || { echo "what came is not what was packed: nothing is kept" >&2; exit 1; }
  pack=$(basename "$(ls "$work"/*.tar.gz)" .tar.gz)
  tar -xzf "$work/$pack.tar.gz" -C "$work" --no-same-owner --strip-components=1 "$pack/millionfold"
  rm "$work"/*.tar.gz*
  (cd "$work" && sha256sum millionfold > sum)
  # A pull request is built together with main; the name of the pack says which commit that was.
  made=${pack#millionfold-}
  made=$(gh api "$api/commits/${made%%-*}" --jq .sha)
  git cat-file -e "$made" 2> /dev/null || git fetch -q --no-tags origin "$made"
  about="main at ${found:0:8}"
  if [ "$made" != "$found" ]; then about="${found:0:8} of $branch together with main at $(git rev-parse --short=8 "$made^1")"; fi
  tools/built.sh commit "$found" "$branch" "$made" > "$work/state"
  echo "$about" > "$work/about"
  rm -rf "$to"
  mv "$work" "$to"
fi
(cd "$to" && sha256sum --quiet -c sum) || { rm -rf "$to"; echo "the kept program was damaged and is gone: ask again" >&2; exit 1; }
touch "$to"
# Beside it first, for a program that runs cannot be written over.
cp "$to/millionfold" "$out.$$"
mv "$out.$$" "$out"
tools/built.sh note "$out" "$(cat "$to/state")"
for old in $(ls -t "$kept" | tail -n +21); do rm -rf "${kept:?}/$old"; done
echo "$2: $(cat "$to/about")$([ "$found" = "$commit" ] || echo ", which is the same game as ${commit:0:8}")"

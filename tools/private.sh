#!/bin/sh
# Keeps private things out of this public repository: mail addresses, paths of somebody's computer, keys. It also refuses a state with the
# marks of an unsolved conflict in any file, for every push and every pull request goes through here.
#   private.sh            looks through the committed state (CI does this)
#   private.sh COMMITS    looks through commits, for example origin/main..HEAD: contents, messages and authors
#   private.sh text       looks through what comes in, for example a command that GitHub will show to everybody
#   private.sh install    checks every push from this clone from now on, and refuses pushes to main
set -eu
mail='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[a-z]{2,}'
bad="(^|[^A-Za-z0-9_.~}])(/home/|/Users/)[A-Za-z]|gh[opsu]_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9]|PRIVATE KEY|$mail"
fine='users\.noreply\.github\.com|noreply@github\.com|git@github\.com|/home/(user|runner)([/$]|$)|noreply@anthropic\.com'
# The licences of others name their authors, and this file names what it looks for.
others=':(exclude)assets/font/LICENSE.txt :(exclude)tools/private.sh'

report() { # report WHAT FILE
    [ -s "$2" ] || return 0
    echo "private.sh: $1 must not be published:" >&2
    cut -c1-160 "$2" | head -n 10 >&2
    return 1
}
marks() { # marks COMMIT
    git grep -InE '^(<<<<<<<|>>>>>>>)( |$)' "$1" > "$out/marks" || true
    [ ! -s "$out/marks" ] || { echo "private.sh: a conflict is not solved:" >&2; cut -d: -f2- "$out/marks" | cut -c1-160 | head -n 10 >&2; return 1; }
}
commits() { # commits REVISIONS…
    git log --format='%h %ae %ce' "$@" | grep -vE '^[0-9a-f]+ [^ ]+@users\.noreply\.github\.com [^ ]*noreply[^ ]*$' > "$out/who" || true
    git log --format='%h %B' "$@" | grep -E "$bad" | grep -vE "$fine" > "$out/said" || true
    # shellcheck disable=SC2086
    git log -p -m --first-parent --no-ext-diff --format='%h' "$@" -- . $others | grep '^+' | grep -aE "$bad" | grep -avE "$fine" > "$out/added" || true
    report "the mail address of an author (git config user.email NUMBER+NAME@users.noreply.github.com)" "$out/who"
    report "this part of a commit message" "$out/said"
    report "this line" "$out/added"
}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
case "${1:-}" in
install)
    hook=$(git rev-parse --git-common-dir)/hooks/pre-push
    printf '#!/bin/sh\nexec "$(git rev-parse --show-toplevel)/tools/private.sh" push\n' > "$hook"
    chmod +x "$hook"
    echo "every push is checked now" ;;
push) # git gives "LOCAL_REF LOCAL REMOTE_REF REMOTE" for each branch
    while read -r _ new to _; do
        case "$new" in *[!0]*) ;; *) continue ;; esac
        if [ "$to" = refs/heads/main ]; then echo "private.sh: main only takes pull requests" >&2; exit 1; fi
        marks "$new"
        commits "$new" --not --remotes=origin
    done ;;
text)
    grep -aE "$bad" | grep -avE "$fine" > "$out/text" || true
    report "this" "$out/text" ;;
'')
    # shellcheck disable=SC2086
    git grep -InE "$bad" HEAD -- . $others | grep -vE "$fine" > "$out/tree" || true
    report "this line" "$out/tree"
    marks HEAD ;;
*) commits "$@" ;;
esac

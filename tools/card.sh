#!/bin/bash
# usage: tools/card.sh picture|measure COMMAND…   Runs a program on the graphics card when it is its turn, in the order of asking.
#        tools/card.sh queue                      who has the card and since when, who waits in which line, and for how long about;
#                                                 OLD: at least thirty merges went into main since that program was built;
#                                                 BEHIND: its own branch has gone on since, by so many commits (tools/built.sh)
#        tools/card.sh drop TEXT                  ends the runs of this checkout that still wait and have TEXT in their line
#   REPLACE=NAME  takes the place of the run that this checkout started with that name before, if it still waits; that one ends with 76
#   picture   up to three side by side, while 3 GB of the card's memory are free, five minutes at most (LIMIT=600 for ten)
#   measure   alone on the card, for everything whose time counts, three minutes at most (LIMIT=300 for five). It gets most of the
#             processors as well (tools/bench.sh), so it needs no other lock
#   URGENT=1  a line of its own, for measurements of the large town (`million` in the command) that an open pull request waits for
# The lines take turns, one of each: urgent, measure, up to three pictures. In each line the agents take turns, whatever number of runs they
# have there, each with its oldest. An urgent turn of a script goes on with further urgent runs until a minute is used, first with the
# next one of the same script, and with those for two minutes, so that A and B stand together. A program that got ready while others drew
# goes before all of them at the next change, for it needs seconds. Those have two lines for loading, urgent and not, which take turns too.
# Everything that draws goes through this script. `tools/card.sh picture PROGRAM views …` (or measure), without a script of your own in
# between, gets ready while others draw and has the card only for its pictures, a second or two for each.
# Everything else has it from its start to its end, so load and build before, if you can. The limit counts from the moment the
# program gets the card. Then it is ended with all it has started, and the exit code is 124.
# 75 is the exit code of a measurement during which the card's memory was nearly full: its times may be twice too long, so repeat it.
# The last line of a measurement says how much of the card others used: the desktop, or a program outside this queue. From 10 % on it
# is DISTURBED, and its times may be too long. `PROGRAM views …` then measures once more by itself if that took less than a minute.
# Called without this script, a program of the game that draws without a window refuses where the lock file exists (exit code 77).
# An old one does not know that; a measurement beside it names it and its folder, so that whoever measures can write to its owner.
# All stand in one queue, so in every checkout the card.sh of `origin/main`, as last fetched, takes over, and the first line of a run says
# so. Only a branch that changes it runs its own, or MILLIONFOLD_CARD_OWN=1 for a trial, best with CARD=/var/tmp/… for a queue of its own.
set -u
g=${CARD:-/tmp/millionfold-gpu}
kind=${1:-}
# The script takes over by `exec`, with the process, its group and what it was called with. Runs wait for hours, so older and newer ones always
# stand side by side: what the files of the queue are called and mean must stay as it is, or the new has to understand the old as well.
# It lies with all of its tools/ in a folder with the name of that tree, which is complete and read by bash before it gets the name.
newest() {
  local here top tree to new old last
  why="there is no origin/main here"
  here=$(dirname "$0")
  top=$(git -C "$here" rev-parse --show-toplevel 2> /dev/null) && tree=$(git -C "$top" rev-parse -q --verify origin/main:tools 2> /dev/null) &&
    blob=$(git -C "$top" rev-parse -q --verify "$tree:card.sh" 2> /dev/null) || return 1
  why="this branch changes it"
  # With what is not committed. The other two are those that it calls.
  GIT_OPTIONAL_LOCKS=0 git -C "$here" diff --quiet "$(git -C "$top" merge-base HEAD origin/main 2> /dev/null || echo none)" -- card.sh card_others.py bench.sh 2> /dev/null || return 1
  why="that of origin/main cannot be used"
  to=$g.tools/$tree
  if [ ! -x "$to/card.sh" ]; then
    mkdir -p "$g.tools" && new=$(mktemp -d "$g.tools/new.XXXXXX") || return 1
    # Somebody else may be quicker with the same one, and then it is theirs.
    git -C "$top" archive "$tree" 2> /dev/null | tar -x -C "$new" 2> /dev/null && bash -n "$new/card.sh" 2> /dev/null && mv -T "$new" "$to" 2> /dev/null
    rm -rf "$new"
    for old in "$g.tools"/*; do
      # Three days after its last use, and if nobody runs it: bash keeps its script open.
      [ "$old" != "$to" ] && [ "$(find "$old" -maxdepth 0 -mmin +4320 2> /dev/null)" ] || continue
      find /proc/[0-9]*/fd -lname "$old/*" 2> /dev/null | grep -q . || rm -rf "$old"
    done
  fi
  if [ ! -x "$to/card.sh" ]; then
    # Better the last one that all others use than that of each checkout.
    last=""
    for old in "$g.tools"/[0-9a-f]*; do
      [ -x "$old/card.sh" ] && { [ -z "$last" ] || [ "$old" -nt "$last" ]; } && last=$old
    done
    [ -z "$last" ] || to=$last blob=$(git hash-object "$last/card.sh") what="main before, for the newest cannot be used"
  fi
  [ -x "$to/card.sh" ] && [ -O "$to/card.sh" ] && touch "$to" || return 1
  script=$to/card.sh
}
says() { case "$kind" in picture | measure) echo "card.sh: script $1" >&2 ;; esac; }
# Who has taken over, or starts itself again, stays what it is. The file counts, for bash makes a whole path of a short one.
if [ ! "${CARD_SCRIPT:-}" -ef "$0" ]; then
  blob="" script="" what=main why="MILLIONFOLD_CARD_OWN is set"
  if [ -z "${MILLIONFOLD_CARD_OWN:-}" ] && newest; then
    says "${blob:0:8}, $what"
    shopt -s execfail
    # shellcheck disable=SC2093 # with execfail it goes on with its own if that fails
    CARD_SCRIPT=$script exec "$script" "$@"
    shopt -u execfail
  fi
  says "$(git hash-object "$0" 2> /dev/null | cut -c1-8), own: $why"
fi
unset CARD_SCRIPT
# The owner's next game is built while nobody waits for it. Not for a trial.
case "$kind${CARD:-}" in picture | measure) "$(dirname "$0")/play.sh" keep-ready > /dev/null 2>&1 ;; esac
[ $# -ge 2 ] || [ "$kind" = queue ] || [ "$kind" = hold ] || kind=help
mkdir -p "$g.who" "$g.of"
# The checkout in which somebody stands, or the folder if it is none.
checkout() { git -C "$1" rev-parse --show-toplevel 2> /dev/null || echo "$1"; }
# Who waits: each agent has a group of processes of its own, whatever folder it works in and whatever it leaves running. Without one, the checkout.
owner() {
  local group
  group=$(sed -n 's|^0::.*/||p' "/proc/$1/cgroup" 2> /dev/null)
  case "$group" in *.scope) echo "${group%.scope}" ;; *) checkout "$(readlink "/proc/$1/cwd")" | tr -c 'A-Za-z0-9.\n' - ;; esac
}
workspace() { # the folder in /var/tmp or /tmp, or the checkout
  local folder
  folder=$(readlink "/proc/$1/cwd")
  case "$folder" in /var/tmp/*) folder=${folder#/var/tmp/} ;; /tmp/*) folder=${folder#/tmp/} ;; *) folder=$(checkout "$folder"); folder=${folder##*/} ;; esac
  echo "${folder%%/*}"
}
if [ "$kind" = drop ]; then
  mine=$(checkout "$PWD") n=0
  [ "$2" ] || { echo "card.sh: drop needs a text" >&2; exit 2; }
  for f in "$g".who/*; do
    [ -e "$f" ] && ! flock -n "$f" true || continue
    read -r what _ doing < "$f"
    [ "$what" = waits ] && [[ "$doing" == *"$2"* ]] && [ "$(checkout "$(readlink "/proc/${f##*/}/cwd")")" = "$mine" ] || continue
    # Its children too, for they wait at the locks. A program that got ready is ended by the script itself.
    waiting=$(pgrep -P "${f##*/}" -x flock)
    # shellcheck disable=SC2086 # one word for each process
    kill "${f##*/}" $waiting 2> /dev/null && n=$((n + 1)) && echo "dropped: $doing"
  done
  echo "$n dropped. A script that started one goes on with its next."
  [ $n -gt 0 ]; exit
fi
if [ "$kind" = queue ]; then
  # How many merges went into main since the program in a line was built, if they are at least thirty, about an hour of a busy day. With
  # five nearly every line would say so, for that many come while it waits. A script is no program.
  merged=$(git log --first-parent --since="3 days ago" --format=%ct origin/main 2> /dev/null)
  program_of() { # PID TEXT
    local program=${2#*: }
    program=${program%% *}
    case "$program" in /*) echo "$program" ;; *) echo "$(readlink "/proc/$1/cwd")/$program" ;; esac
  }
  # All at once, for most programs wait several times.
  behind=$(for f in "$g".who/[0-9]*; do read -r _ _ rest 2> /dev/null < "$f" && program_of "${f##*/}" "$rest"; done | sort -u | xargs -r -d '\n' "$(dirname "$0")/built.sh" 2> /dev/null)
  old() { # PID TEXT
    local program merges
    program=$(program_of "$1" "$2")
    [ -f "$program" ] && [ "$(head -c 4 "$program" | tr -d '\0')" = $'\x7fELF' ] || return 0
    merges=$(awk -v built="$(stat -c %Y "$program")" '$1 > built { n++ } END { print n + 0 }' <<< "$merged")
    [ "$merges" -lt 30 ] || echo -n "OLD($merges) "
    [ -z "$behind" ] || awk -v p="$program" '{ n = $1; sub(/^[^ ]+ [^ ]+ [^ ]+ /, "") } $0 == p { print "BEHIND(" n ")" }' <<< "$behind"
  }
  # Everybody has a file with what they do and since when, and a lock on it for as long as they live. How long a turn took stands in
  # `turns`, so the time until somebody's own is the turns of all lines that are not empty, as often as others are before it in its own.
  for f in "$g".who/*; do
    [ -e "$f" ] || continue
    if flock -n "$f" true; then rm -f "$f"; continue; fi
    read -r what since rest < "$f" || continue
    if [ "$what" = waits ]; then
      rest="$rest $(old "${f##*/}" "$rest")"
      echo "${f##*/}" >&9
    fi
    echo "$what $since $rest"
  done 9> "$g.who/.$$" | sort -s -k1,1 -k2,2n | awk -v now="$(date +%s)" -v turns="$g.turns" '
    function line(text) { return text ~ /^[a-z]+, urgent, ready before/ ? "hurry" : text ~ /^[a-z]+, urgent/ ? "urgent" : text ~ /^[a-z]+, ready before/ ? "loads" : text ~ /^picture/ ? "picture" : "measure" }
    function more(l, at) { return l == "loads" || l == "hurry" ? at * took["loads"] * (many["loads"] && many["hurry"] ? 2 : 1) : (l == "picture" ? int((at + 2) / 3) : l == "urgent" ? int((at + share - 1) / share) : at) * round }
    BEGIN {
      took["urgent"] = 60; took["measure"] = 90; took["picture"] = 40; took["loads"] = 40
      while ((getline row < turns) > 0) { split(row, t, " "); sum[t[1]] += t[2]; n[t[1]]++ }
      for (l in n) if (n[l] >= 5) took[l] = sum[l] / n[l]
      # So many urgent runs share a turn.
      share = int(60 / took["urgent"]) + 1; took["urgent"] *= share
    }
    { what[NR] = $1; age[NR] = now - $2; sub(/^[^ ]+ [^ ]+ /, ""); text[NR] = $0; of[NR] = line($0)
      if (what[NR] == "waits") place[NR] = ++many[of[NR]] }
    END {
      for (l in many) round += l == "loads" || l == "hurry" ? 20 : took[l]
      for (i = 1; i <= NR; i++) if (what[i] != "waits") printf "%-7s %4d s               %s\n", what[i], age[i], text[i]
      split("urgent hurry loads picture measure", order, " ")
      for (k = 1; k <= 5; k++) for (i = 1; i <= NR; i++) if (what[i] == "waits" && of[i] == order[k])
        printf "%-7s %4d s, %3d min more  %s\n", "waits", age[i], more(order[k], place[i]) / 60 + 0.5, text[i]
    }'
  # Whose they are, whatever folder they stand in, so that everybody sees what he asks of the others.
  while read -r p; do echo "$(owner "$p") $(workspace "$p")"; done < "$g.who/.$$" | sort | uniq -c | sort -rn |
    awk '{ n[$2] += $1; all += $1; if (!($2 in name)) { name[$2] = $3; order[++k] = $2 } else if (index(" " name[$2] " ", " " $3 " ") == 0) name[$2] = name[$2] " " $3 }
      END { if (!all) exit; for (i = 1; i <= k; i++) { b = 0; for (o in n) if (!(o in done) && (!b || n[o] > n[b])) b = o; done[b] = 1; text = text (i > 1 ? ", " : "") n[b] " " name[b] }
        print all " wait, by workspace: " text }'
  rm -f "$g.who/.$$"
  if ! flock -n "$g.lock" true && ! grep -qs '^has' "$g".who/*; then
    echo "has            somebody with flock. Who has opened the lock, and the age of each program, waiting included:"
    # shellcheck disable=SC2046 # one word for each process
    ps -o etimes=,args= -p $(fuser "$g.lock" 2> /dev/null | xargs | tr ' ' ,) | cut -c1-150
  fi
  exit 0
fi
# Whoever is ready holds `first` until it has the card.
nobody_ready() { flock -n -s "$g.first" true; }
session() { ps -o sid= -p "$1" 2> /dev/null | tr -d ' '; }
if [ "$kind" = more ]; then
  # Keeps the card, which it has from the run that called it, while others follow in the same turn. An urgent run takes seconds, and a round
  # of all lines takes minutes. Nobody is ended for it: the minute only decides whether one more begins.
  # An invitation is a file with the session of the guest or `first` in its name, and the guest takes it by renaming it. It holds `guest`
  # instead of the card, as long as its program lives.
  mine=$2 since=$3
  rm -f "$g".invite.* "$g".came.*
  let_in() { # WHOM TENTHS
    : > "$g.invite.$1"
    for _ in $(seq "$2"); do
      compgen -G "$g.came.*" > /dev/null && break
      sleep 0.1
    done
    rm -f "$g.invite.$1"
    came=$(compgen -G "$g.came.*") || return 1
  }
  used() { echo $(($(date +%s) - since)); }
  while [ "$(used)" -lt 120 ]; do
    # A script needs a moment until it starts its next run.
    { pgrep -s "$mine" > /dev/null && let_in "$mine" 15; } || { [ "$(used)" -lt 60 ] && nobody_ready && ! flock -n "$g.urgent" true && let_in first 12; } || break
    mine=$(session "${came##*.}")
    flock "$g.guest" rm -f "$came"
  done
  exit 0
fi
# In each line stands one run of each agent, the oldest. The others wait behind it, in the order they came, and the next one joins the end
# of the line when that one has its turn. So whoever has one short run waits for one turn of every other agent, not for all of their runs.
of() { echo "$g.of/$1.$(owner $$)"; }
if [ "$kind" = hold ]; then
  # For tools/budget.py: has the line of those who get ready until its input ends, and says so. Its runs get CARD_LINE=held meanwhile.
  exec 6> "$g.who/$$"
  flock 6
  trap 'rm -f "$g.who/$$"' EXIT
  echo "waits $(date +%s) measure, ready before, in ${PWD##*/}: a comparison" > "$g.who/$$"
  exec 9> "$(of loads)" 7> "$g.loads"
  flock 9 6>&-
  flock 7 6>&-
  exec 9>&-
  echo "holds $(date +%s) the line for a comparison in ${PWD##*/}" > "$g.who/$$"
  echo yours
  cat > /dev/null
  exit 0
fi
case "$kind" in
picture) limit=${LIMIT:-300} most=600 ;;
measure) limit=${LIMIT:-180} most=300 ;;
*) sed -n 2,25p "$0"; exit 2 ;;
esac
shift
[[ $limit =~ ^[0-9]+$ ]] && [ "$limit" -ge 1 ] && [ "$limit" -le $most ] || { echo "card.sh: LIMIT is 1 to $most seconds" >&2; exit 2; }
if [ -n "${URGENT:-}" ] && { [ "$kind" != measure ] || [[ " $* " != *million* ]]; }; then
  echo "card.sh: URGENT=1 is for measurements of the large town, with \`million\` in the command" >&2; exit 2
fi

again=${AGAIN:-} disturbed="" waited=0
# The place in the line that a run has kept while the owner played: `loads` or `ready`.
place=${CARD_PLACE:-}
unset AGAIN CARD_PLACE
# Tells the program that it is its turn, see `refusal` in src/gl.blood.
export MILLIONFOLD_TURN=1
exec 6> "$g.who/$$"
flock 6
trap 'rm -f "$g.who/$$"' EXIT
# A program that asks by itself: it says so with this name, and no script stands around it.
case "${1##*/} ${2:-}" in
*.sh\ * | *.py\ *) asks="" ;;
*\ views) asks=$(grep -qs CARD_TURN_VIEWS "$(command -v "$1")" && [[ " $* " != *" --pair "* ]] && [[ " $* " != *" --grow "* ]] && echo yes) ;;
*) asks="" ;;
esac

line=$kind; [ -z "${URGENT:-}" ] || line=urgent; [ -z "$asks" ] || line=loads
doing="$kind${URGENT:+, urgent}${asks:+, ready before}$([ -z "${URGENT:-}$asks" ] || echo ,) in ${PWD##*/}: $(printf '%s ' "$@" | tr '\n' ' ' | cut -c1-120)"
note() { echo "$1 $(date +%s) $doing" > "$g.who/$$"; }
# Said when it asks, for who waits for an hour may rather end it, and again with the times.
program=$(command -v "$1")
newest_state() {
  local since commit branch
  read -r since commit branch _ < <("$(dirname "$0")/built.sh" "$program" 2> /dev/null) || return 0
  echo "card.sh: NOT THE NEWEST, this program is $commit of $branch, which has $since more of its own commits that change the game" >&2
}
newest_state
# Somebody who asked with the same name has newer work, see tools/replace.sh.
gone() { echo "card.sh: REPLACED by a newer run with REPLACE=$REPLACE, nothing was measured" >&2; exit 76; }
if [ -n "${REPLACE:-}" ]; then
  trap gone USR1
  [ "$place" ] || "$(dirname "$0")/replace.sh" $$ 6>&- || exit 2
fi
# Nothing that takes time between this note and the line: a comparison reads it as "stands in line", and gives the line on after it.
note waits

# The locks: `lock` is the card itself, and the kernel serves those who wait for it in the order they came. One of each line stands
# there at a time, so the lines take turns: one from `urgent` and whoever holds `next`. Both give the card on at once if somebody is ready
# (`first`, see `loads` below), and nobody of them is ended for it. For `next`
# one from `long`, a measurement, takes turns with the pictures, which hold it together. They share the card too and could slip in
# again and again, so they let those who hold `front` go first, for ten seconds at most.
share=-x; [ "$kind" = measure ] || share=-s
await() { wait "$lock"; }
take_card() { # waits beside `flock`, so that a signal is heard at once
  exec 5> "$g.front"
  flock -s 5 6>&-
  exec 8>> "$g.lock"
  flock $share 8 6>&- & lock=$!
  await "$@"
  exec 5>&-
}
# For those who may have to let somebody go first.
take_card_after() {
  while :; do
    flock -s "$g.first" true 6>&-
    exec 8>> "$g.lock"
    flock $share 8 6>&-
    ! nobody_ready || return 0
    exec 8>&-
  done
}
# An urgent run stands in `urgent` until it is the first, then at the card like all others. Meanwhile it looks for an invitation into the
# turn of another one, see `more`.
# Of several runs of one script the one that was started first goes first, for A B A B is to stay A B A B.
eldest() {
  local f what rest began own
  own=$(cut -d' ' -f22 "/proc/$$/stat")
  for f in "$g".who/[0-9]*; do
    read -r what _ rest 2> /dev/null < "$f" || continue
    [ "$what" = waits ] && [[ "$rest" == "measure, urgent, in "* ]] && [ "$(session "${f##*/}")" = "$mine" ] || continue
    began=$(cut -d' ' -f22 "/proc/${f##*/}/stat" 2> /dev/null) && [ "$began" -lt "$own" ] && return 1
  done
  return 0
}
invited() {
  local name
  for name in "$mine" $first; do
    [ -e "$g.invite.$name" ] && { [ "$name" != "$mine" ] || eldest; } || continue
    exec 3> "$g.guest"
    if flock -n 3 && mv "$g.invite.$name" "$g.came.$$" 2> /dev/null; then return 0; fi
    exec 3>&-
  done
  return 1
}
urgent_turn() {
  mine=$(session $$) first="" guest=""
  exec 4<> <(:) # never says anything, so reading from it is a pause without a program
  exec 9> "$(of urgent)" 7> "$g.urgent"
  for l in 9 7; do
    flock $l 6>&- 4>&- & lock=$!
    while kill -0 $lock 2> /dev/null; do ! invited || { guest=yes; break 2; }; read -rt 0.3 -u 4; done
  done
  exec 9>&-
  if [ ! "$guest" ]; then
    first=first
    exec 5> "$g.front"
    flock -s 5 6>&- 4>&-
    until [ "$guest" ]; do
      if nobody_ready; then
        exec 8>> "$g.lock"
        flock 8 6>&- 4>&- & lock=$!
        while kill -0 $lock 2> /dev/null; do ! invited || { guest=yes; break 2; }; read -rt 0.3 -u 4; done
        ! nobody_ready || break
        exec 8>&-
      fi
      ! invited || guest=yes
      read -rt 0.3 -u 4
    done
    exec 5>&-
  fi
  [ ! "$guest" ] || { kill $lock 2> /dev/null; wait $lock 2> /dev/null; exec 8>&3 3>&-; }
  exec 4>&-
}
# Is its memory full, the driver moves parts of every program out, and they stay out. So it is read twice a second while somebody
# measures; that somebody is told at the end, and not in a line that gets overlooked, but with an exit code of its own.
watch_room() {
  rooms=$g.who/.$$
  nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits -lms 500 > "$rooms" 2> /dev/null 4>&- 5>&- 6>&- 7>&- 8>&- 9>&- &
  watcher=$!
  # Which other programs the card worked for: the desktop, or one that somebody started without this queue.
  "$(dirname "$0")/card_others.py" "$g.who/$$" $$ > "$rooms.others" 2> /dev/null 4>&- 5>&- 6>&- 7>&- 8>&- 9>&- &
  meter=$!
}
was_full() {
  kill "$watcher" "$meter" 2> /dev/null
  wait "$watcher" "$meter" 2> /dev/null
  local least share="" whose=""
  read -r share whose < "$rooms.others"
  rm -f "$rooms.others"
  disturbed=$whose
  if [ "$whose" ]; then
    echo "card.sh: DISTURBED, others used up to $share % of the card meanwhile: $whose. Compare only with a run that was not." >&2
  elif [ "$share" ]; then
    echo "card.sh: others used up to $share % of the card meanwhile" >&2
  fi
  # Beside the times, for whoever reads them later.
  [ -z "$share" ] || [ "${2:-}" != views ] || [ ! -d "${3:-}" ] || echo "$(date '+%F %T')  $share %  ${*:4}" >> "$3/others.txt"
  least=$(grep -x '[0-9]*' "$rooms" | sort -n | head -n 1)
  rm -f "$rooms"
  [ "${least:-9999}" -lt 500 ] || return 1
  echo "card.sh: THESE TIMES DO NOT COUNT, for only $least MB of the card's memory were free meanwhile. Measure again: $(printf '%s ' "$@" | cut -c1-200)" >&2
}
# Measures a second time in the same place of the line: the locks stay open. Only what writes its times over the first ones, so no
# script, which might add them to its list.
once_more() {
  [ "$disturbed" ] && [ $code = 0 ] && [ -z "$again" ] && [ "${2:-}" = views ] && [ $((SECONDS - start - waited)) -lt 60 ] || return 0
  case "$1" in *.sh | *.py) return 0 ;; esac
  echo "card.sh: measures once more" >&2
  # Who gets ready beside others gives the card back for that, and stays the one that is ready.
  [ -z "${turn:-}" ] || { exec 8>&-; rm -rf "$turn"; }
  [ "$line" != urgent ] || export URGENT=1
  CARD_SCRIPT=$0 AGAIN="$since ${guest:-}" exec "$0" "$kind" "$@"
}
room() { nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2> /dev/null | head -n 1; } # megabytes
# What the others may still take, in megabytes: up to 2.7 GB for each who draws and 2.1 for each who loads, less what it has already. They must
# find that, whoever stands ready beside them. With `one`, somebody who draws is reckoned with even if nobody does yet.
still_to_come() {
  local f what drawing="" loading=""
  for f in "$g".who/[0-9]*; do
    read -r what _ 2> /dev/null < "$f" || continue
    case "$what" in has) drawing="$drawing ${f##*/}" ;; builds) loading="$loading ${f##*/}" ;; esac
  done
  { ps -eo pid=,ppid=; echo; nvidia-smi pmon -c 1 -s m 2> /dev/null; } | awk -v drawing="$drawing" -v loading="$loading" -v one="${1:-}" '
    BEGIN { n = split(drawing, who, " "); for (k = 1; k <= n; k++) most[who[k]] = 2700; k = split(loading, who, " "); for (; k; k--) most[who[k]] = 2100 }
    !NF { second = 1; next }
    !second { up[$1] = $2; next }
    $2 in up && $4 ~ /^[0-9]+$/ { for (p = $2; p > 1; p = up[p]) if (p in most) { used[p] += $4; break } }
    END { for (p in most) if (used[p] < most[p]) sum += most[p] - used[p]; print sum + (n || !one ? 0 : 2700) }'
}

start=$SECONDS
ended() { echo "$line $((SECONDS - start))" >> "$g.turns"; newest_state; }

if [ "$asks" ]; then
  # One loads its town at a time, and holds `loads` for that. Then it holds `ready` until it ends, and the next one loads meanwhile, so that
  # two have a town on the card at most beside the one who draws.
  # While the owner plays (tools/play.sh), nobody loads, and who has a town on the card and waits takes it off. The run keeps its place, and begins
  # again with loading when the game is over.
  playing() { ! flock -n -s "$g.play" true; }
  away() {
    kill "$run" "$lock" ${watcher:+"$watcher"} ${meter:+"$meter"} 2> /dev/null
    wait "$run" 2> /dev/null
    exec 3>&- 5>&- 8>&-
    [ "$place" = ready ] || { place=loads; exec 9>&-; }
    rm -rf "$turn" "$g.who/.$$" "$g.who/.$$.others"
    note waits
    flock -s "$g.play" true 6>&- & lock=$!
    wait $lock
    CARD_SCRIPT=$0 CARD_PLACE=$place exec "$0" "$kind" "$@"
  }
  await() { # until $lock has it
    while kill -0 "$lock" 2> /dev/null; do
      sleep 1 3>&- 4>&- 5>&- 6>&- 7>&- 8>&- 9>&- & tick=$!
      wait -n "$lock" $tick
      kill $tick 2> /dev/null
      ! playing || away "$@"
    done
  }
  [ -z "$again" ] || place=ready
  if [ -z "$place" ]; then
    # tools/budget.py has both from `hold`, so that the programs it compares come one right after the other.
    if [ "${CARD_LINE:-}" = held ]; then
      # One after the other as well. Who stands behind them in `held` has his turn when all of them have loaded.
      exec 7> "$g.held"
      flock 7 6>&-
    else
      # Who is urgent has a line of his own for that. The first of each stands at `town` below, so they take turns.
      theirs=loads; [ -z "${URGENT:-}" ] || theirs=hurry
      exec 9> "$(of $theirs)" 7> "$g.$theirs"
      flock 9 6>&-
      flock 7 6>&-
      exec 9>&-
    fi
  fi
  start=$SECONDS
  if [ "$place" != ready ]; then
    # Whoever comes with `held` after the line was given on, for a second try, still loads alone.
    exec 5> "$g.town"
    flock 5 6>&-
    # Room for its own town and for the one who draws, and half a gigabyte that has to stay free, see `was_full`.
    need=2600; case " $* " in *million*) need=3200 ;; esac
    for _ in $(seq 600); do
      free=$(room)
      [ "${free:-99999}" -lt $((need + $(still_to_come one))) ] || break
      sleep 1 5>&- 6>&-
    done
  fi
  flock -s "$g.play" true 5>&- 6>&-
  turn=$(mktemp -d "$g.turn.XXXXXX")
  trap 'rm -rf "$g.who/$$" "$turn"' EXIT
  note builds
  export CARD_TURN_VIEWS=$turn BLOOD_THREADS="${BLOOD_THREADS:-6}"
  # A group of its own beside those of the other agents, so that the program alone gets most of the processors while it is measured.
  scope="" group=()
  if [ "$kind" = measure ]; then
    slice=$(sed -n 's|^0::.*/\([^/]*\.slice\)/[^/]*$|\1|p' /proc/self/cgroup)
    scope=millionfold-card-$$.scope
    group=(systemd-run --user --scope --quiet --collect --unit="$scope" ${slice:+--slice="$slice"})
    systemd-run --user --scope --quiet --collect ${slice:+--slice="$slice"} true 2> /dev/null || { scope="" group=(); }
  fi
  weigh() { [ -z "$scope" ] || systemctl --user set-property --runtime "$scope" CPUWeight="$1" 2> /dev/null; }
  # `timeout` makes a group of processes and ends all of it. An hour is for the case that this script is killed by force.
  timeout -k 5 3600 "${group[@]}" "$@" 5>&- 6>&- 7>&- 8>&- 9>&- <&0 &
  run=$! lock=""
  # shellcheck disable=SC2086 # nothing, when nobody waits
  stop() { kill $run $lock ${watcher:-} ${meter:-} 2> /dev/null; rm -f "$g.who/.$$" "$g.who/.$$.others"; wait $run 2> /dev/null; }
  trap 'stop; exit 143' TERM INT HUP
  [ -z "${REPLACE:-}" ] || trap 'stop; gone' USR1
  [ "$kind" != measure ] || watch_room
  n=1 m=1 state=builds keeps="" since=0 ready=$SECONDS code=0 looked=$SECONDS
  while kill -0 "$run" 2> /dev/null; do
    if [ $SECONDS != "$looked" ] && [ ! "$keeps" ]; then
      looked=$SECONDS
      ! playing || away "$@"
    fi
    if [ -e "$turn/weigh.$m" ]; then
      # What this program alone has of the card's memory, in megabytes.
      pids=" $(pgrep -g "$run" | tr '\n' ' ')"
      nvidia-smi pmon -c 1 -s m 2> /dev/null | awk -v p="$pids" 'index(p, " " $2 " ") {print $4}' > "$turn/memory"
      mv "$turn/memory" "$turn/memory.$m"
      m=$((m + 1))
    fi
    if [ $state = builds ] && [ -e "$turn/ask.$n" ]; then
      if [ ! "$keeps" ]; then
        note waits
        waited=$((waited - SECONDS))
        if [ "$n" = 1 ]; then
          # Loaded: the next one may begin, and the card is ours at the next change. Later views stand in line like all others.
          if [ "$place" != ready ]; then
            exec 9> "$g.ready"
            flock 9 6>&- & lock=$!
            await "$@"
            exec 5>&- 7>&-
            place=ready
          fi
          exec 3> "$g.first"
          flock 3 6>&- & lock=$!
          await "$@"
        fi
        take_card "$@"
        exec 3>&-
        waited=$((waited + SECONDS))
        keeps=yes since=$SECONDS
        weigh 10000
        note has
      fi
      state=has
      : > "$turn/go.$n"
    elif [ $state = has ] && [ -e "$turn/done.$n" ]; then
      state=builds n=$((n + 1)) ready=$SECONDS
    fi
    # It gives the card back after each view. Only if somebody is next, whose turn takes a minute or more, does it go on
    # with the next view for half a minute: then it needs fewer turns, and others get ready sooner.
    if [ "$keeps" ] && [ $state = builds ] && { [ $((SECONDS - since)) -ge 30 ] || flock -n "$g.next" true; }; then
      exec 8>&-
      keeps=""
      weigh 100
      note builds
    fi
    if [ "$keeps" ] && [ $((SECONDS - since)) -ge "$limit" ]; then
      code=124 why="ended after $limit s on the card"; break
    elif [ $state = builds ] && [ $((SECONDS - ready)) -ge 600 ]; then
      code=124 why="ended, for it has not become ready in ten minutes"; break
    fi
    sleep 0.03 6>&- 7>&- 8>&- 9>&-
  done
  if [ $code = 124 ]; then
    [ "$kind" != measure ] || was_full "$@" 2> /dev/null
    kill "$run"
    wait "$run" 2> /dev/null
    echo "card.sh: $why: $(printf '%s ' "$@" | cut -c1-200)" >&2
    exit 124
  fi
  wait "$run" 2> /dev/null; code=$?
  ended
  [ "$kind" != measure ] || ! was_full "$@" || [ $code != 0 ] || code=75
  once_more "$@"
  exit $code
fi

if [ "$again" ]; then
  : # has the card still
elif [ "$line" = urgent ]; then
  urgent_turn
elif [ "$line" = measure ]; then
  exec 9> "$(of long)" 7> "$g.long"
  flock 9 6>&-
  flock 7 6>&-
  exec 9>&-
  exec 4> "$g.next"
  flock 4 6>&- 7>&-
  take_card_after
else
  exec 9> "$(of pictures)" 7> "$g.pictures"
  flock 9 6>&-
  flock 7 6>&-
  exec 9>&-
  while :; do
    for k in 1 2 3; do exec 9> "$g.slot$k"; flock -n 9 && break 2; done
    sleep 0.3 6>&-
  done
  exec 7>&- 4> "$g.next"
  flock -s 4 6>&-
  exec 5> "$g.front"
  flock -w 10 5 6>&-
  exec 5>&-
  # Before they take the card, so that whoever is ready goes on meanwhile and gives its memory back; and once more when they have it, one
  # after the other, for another picture may have begun. After a minute the old measure has to do: three gigabytes free.
  enough() { free=$(room); [ "${free:-99999}" -ge $((SECONDS - asked < 60 ? 3200 + $(still_to_come) : 3000)) ] || [ $((SECONDS - asked)) -ge 120 ]; }
  asked=$SECONDS
  while :; do
    until enough; do sleep 1 6>&-; done
    take_card_after
    exec 5> "$g.begin"
    flock 5 6>&-
    ! enough || break
    exec 5>&- 8>&-
  done
  note has
  exec 5>&-
fi
start=$SECONDS
since=$(date +%s)
[ -z "$again" ] || read -r since guest <<< "$again"
if [ "$kind" = measure ]; then
  note has
  exec 4>&- 7>&-
  unset URGENT
  watch_room
  ONLY_SHARE=yes LIMIT=$limit "$(dirname "$0")/bench.sh" "$@" <&0 &
  run=$!
  trap 'pkill -P "$run"; kill "$run" 2> /dev/null' TERM INT HUP
  wait "$run" 2> /dev/null; code=$?
  while kill -0 "$run" 2> /dev/null; do wait "$run" 2> /dev/null; code=$?; done
  ended
  ! was_full "$@" || [ $code != 0 ] || code=75
  once_more "$@"
  # Whoever was let in himself leaves that to the one who did.
  # Without `||` before it, for that would leave a shell in the background which keeps the output open, and who reads it waits for the whole turn.
  if [ "$line" = urgent ] && [ -z "${guest:-}" ]; then
    CARD_SCRIPT=$0 setsid "$0" more "$(session $$)" "$since" < /dev/null > /dev/null 2>&1 6>&- &
  fi
  exit $code
fi
exec 4>&-
# `timeout` holds the locks and the program does not, so the card is free as soon as either ends, whatever is left behind.
# It makes a group of processes of its own and ends all of it; a signal for this script goes there too.
trap 'kill "$run" 2> /dev/null' TERM INT HUP
# Too late to be replaced, and `wait` must not hear of it.
trap '' USR1
note has
# shellcheck disable=SC2016 # for the inner shell
timeout -k 5 "$limit" bash -c 'exec 6>&- 7>&- 8>&-; exec "$@"' card.sh "$@" <&0 &
run=$!
exec 8>&- 9>&-
wait "$run" 2> /dev/null; code=$?
# A signal interrupts the waiting, not the program.
while kill -0 "$run" 2> /dev/null; do wait "$run" 2> /dev/null; code=$?; done
ended
# 137: it did not listen, and was ended by force.
if [ $((SECONDS - start)) -ge "$limit" ] && { [ $code -eq 124 ] || [ $code -eq 137 ]; }; then
  echo "card.sh: ended after $((SECONDS - start)) s on the card, LIMIT=$limit: $(printf '%s ' "$@" | cut -c1-200)" >&2
  exit 124
fi
exit $code

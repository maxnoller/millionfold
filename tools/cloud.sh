#!/bin/sh
# tools/runs.py does the same as `run` and `test` here on GitHub's machines, which cost nothing: take that first.
# Tests, long runs and builds on rented machines (boat.dev), so that they do not wait for this one. Needs `boat login` once.
# usage: tools/cloud.sh test [MACHINES] [FILE...]  runs the test files spread over so many machines; without files: all
#        tools/cloud.sh run 'COMMAND' ...          each command in a checkout on a machine of its own, side by side, for
#                                                  long simulations: 'blood build millionfold.stress.main -o s --release && ./s soak 1 4 400 60000'
#        tools/cloud.sh join RUN                   follows a run again whose command here was ended or lost its machines. The
#                                                  programs go on there meanwhile, and nothing of their output is missing
#        tools/cloud.sh build ENTRY PROGRAM        builds the committed state there and brings the program here, in about a minute
#        tools/cloud.sh base                       makes the machine image for this version of Blood, if there is none.
#                                                  Every other command does that too, and whoever comes meanwhile waits
#        tools/cloud.sh pool | tidy                shows the machines and what is left of the plan, or gives back those machines that
#                                                  nobody has used for twenty minutes
# Sends the committed state of this checkout, nothing else; only this address may connect to the machines. They have no
# graphics card, and share their processors: pictures and timings stay here.
# Only 60 machines may start in an hour and 200 in a day, so all checkouts share them: a free one is taken over with an
# empty work folder, a new one starts when none is free. Twenty minutes without work, or three hours, end a machine.
# A machine is free when nothing of a run works on it any more, and the machine itself is asked. Ctrl-C and the end of a
# command end its programs there. Only those of `run` go on when the command here is killed or the connection is gone.
# In every checkout the cloud.sh of origin/main runs, as last fetched, unless the branch changes it: what it may cost is the same for all.
cd "${CLOUD_ROOT:-$(dirname "$0")/..}" || exit 1
if [ -z "${CLOUD_ROOT:-}" ] && newest=$(git rev-parse -q --verify origin/main:tools/cloud.sh 2> /dev/null) &&
  [ "$newest" != "$(git hash-object tools/cloud.sh)" ] && git diff --quiet "$(git merge-base HEAD origin/main)" -- tools/cloud.sh 2> /dev/null; then
  to=${POOL:-/tmp/millionfold-pool}.$newest
  [ -s "$to" ] || { git show "$newest" > "$to.$$" && mv "$to.$$" "$to"; }
  CLOUD_ROOT=$PWD exec sh "$to" "$@"
fi
boat=${BOAT:-$HOME/.ascii/bin/boat}
export BOAT_NO_UPDATE=1
version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' package.blood)
base="mf-base-$(echo "$version" | tr . -)"
pool=${POOL:-/tmp/millionfold-pool}
mkdir -p "$pool"
out=$(mktemp -d /tmp/millionfold-cloud.XXXXXX)
# /tmp is memory: the logs of earlier runs go after a day, and after an hour the packed program of a run that could not tidy up.
find /tmp -maxdepth 2 -user "$(id -un)" -path '/tmp/millionfold-cloud.??????/packed' -mmin +60 -delete 2> /dev/null
find /tmp -maxdepth 1 -user "$(id -un)" -name 'millionfold-cloud.??????' -mmin +1440 -exec rm -r {} + 2> /dev/null
find "$pool" -maxdepth 1 -name 'r*.run' -mmin +1440 -delete
mine="" jobs="" keep="" cut=""
now() { date +%s; }

# A machine is a folder in the pool: when it was born, which image it has, who works on it, and when it was last used.
# Who works on it is a process here. If that is gone, its programs may still run there; "end" means that they should not.
owned() { [ -s "$pool/$1/busy" ] && kill -0 "$(cat "$pool/$1/busy")" 2> /dev/null; }
# Ends a machine. Its folder stays, marked as gone.
drop() { "$boat" delete "$1" --yes > "$out/gone" 2>&1; mv "$pool/$1/born" "$pool/$1/was"; }
# quiet MACHINE [end]: does nothing of any run work there? With `end`, whatever does is ended first. 0 yes, 1 no, 2 no answer.
# A run's programs stand in its folder or carry its name, also those that left their group or their parent.
quiet() {
  timeout 60 "$boat" exec "$1" --timeout 40 -- sh -c 'left() { for p in /proc/[0-9]*; do
      case "$(readlink "$p/cwd" 2> /dev/null)" in /home/user/r[0-9]*) ;; *) tr "\0" "\n" < "$p/environ" 2> /dev/null | grep -q "^MF_RUN=" || continue ;; esac
      echo "${p#/proc/}"; done; }
    n=0; while [ "$1" = end ] && [ $n -lt 10 ] && [ -n "$(left)" ]; do kill -9 $(left) 2> /dev/null; n=$((n + 1)); sleep 0.2; done
    echo "left=$(left | wc -l)"' quiet "${2:-}" > "$out/quiet.$1" 2>&1
  case "$(cat "$out/quiet.$1")" in *left=0*) return 0 ;; *left=*) return 1 ;; *) return 2 ;; esac
}
tidy() {
  exec 8> "$pool.lock"; flock 8
  for d in "$pool"/*/; do
    [ -f "$d/born" ] || continue
    id=$(basename "$d")
    owned "$id" && continue
    # It has ended by itself by now.
    [ $(($(now) - $(cat "$d/born"))) -lt 10800 ] || { drop "$id"; continue; }
    if [ $(($(now) - $(cat "$d/used"))) -ge 1200 ] || [ $(($(now) - $(cat "$d/born"))) -gt 9000 ]; then
      [ "$(cat "$d/busy")" != end ] || quiet "$id" end
      quiet "$id"
      case $? in 0) drop "$id" ;; 1) now > "$d/used" ;; esac
    fi
  done
  exec 8>&-
}
give_back() {
  for j in $jobs; do kids=$(pgrep -P "$j"); kill "$j" $kids; done 2> /dev/null
  for id in $mine; do
    (
      now > "$pool/$id/used"
      # Its programs go on, and nobody takes the machine over before they end.
      if [ "$keep" ] && [ "$cut" ] && [ -f "$out/$id.begun" ] && [ ! -f "$out/$id.ended" ]; then echo left > "$pool/$id/busy"; exit; fi
      if quiet "$id" end; then : > "$pool/$id/busy"; else echo end > "$pool/$id/busy"; fi
    ) &
  done
  wait
  [ -z "$keep" ] || [ -z "$cut" ] || [ ! -s "$pool/$run.run" ] || echo "the programs go on there; to follow them again: tools/cloud.sh join $run"
  # The logs stay for a day; the copies of the sources and of a built program do not.
  rm -rf "$out/src" "$out/down" "$out/text" "$out/packed"
  if [ -n "$mine" ]; then (trap '' HUP; sleep 1220; tidy) > /dev/null 2>&1 < /dev/null & fi
}
trap give_back EXIT
trap 'exit 130' INT
trap 'cut=yes; exit 143' TERM HUP

ids() { grep -oE '"(id|sandboxId|sandbox_id)" *: *"[^"]+"' "$1" | sed 's/.*"\([^"]*\)"$/\1/' | sort -u; }
ready() { n=0; until "$boat" exec "$1" --timeout 20 -- true > /dev/null 2>&1; do n=$((n + 1)); [ $n -gt "${2:-60}" ] && return 1; sleep 2; done; }

# Is there an image for this version? Only a clear "not found" is a no; anything else shows in the next command.
has_image() { "$boat" snapshot shares "$base" --json > "$out/image" 2>&1 || ! grep -q '"not_found"' "$out/image"; }
# Makes the image if there is none. One does it, the others wait and find it.
image() {
  has_image && return
  (
    exec 7> "$pool.image"
    flock -n 7 || { echo "somebody is making the image $base: waiting"; flock -w 1800 7 || exit 1; }
    has_image && exit
    [ "$(room)" -gt 0 ] || { echo "NO RENTED MACHINES: not enough hours are left for the image of this version of Blood" >&2; exit 75; }
    echo "making the image $base, once for everybody"
    "$boat" new --no-env --inbound boat-only --ttl 2400 --json > "$out/first" || { cat "$out/first"; exit 1; }
    id=$(ids "$out/first" | head -1)
    trap '"$boat" delete "$id" --yes > /dev/null 2>&1' EXIT
    ready "$id" || { echo "the machine does not answer"; exit 1; }
    "$boat" exec "$id" --timeout 600 -- sh -c "sudo apt-get update -qq && sudo apt-get install -y -qq curl gcc libgl-dev libegl-dev libx11-dev libasound2-dev >/dev/null && curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version $version && ~/.blood/bin/blood --version" || exit 1
    "$boat" snapshot "$id" "$base"
  )
}

# What is left of the plan: counted hours, starts of this day, until when, when the next start is free, and the counted hours of the last
# day. A large machine counts two hours each hour.
plan() {
  "$boat" limits > "$out/limits" 2>&1
  python3 -c '
import datetime, json, sys
d = json.load(open(sys.argv[1]))
end = datetime.datetime.fromisoformat(d["planIncluded"]["periodEnd"].replace("Z", "+00:00")).astimezone()
when = (d.get("startWindowFull") or {}).get("freesAt")
when = datetime.datetime.fromisoformat(when.replace("Z", "+00:00")).astimezone().strftime("%d.%m.,%H:%M") if when else "-"
print(int(d["planIncluded"]["vmHoursRemaining"]), d["starts"]["day"]["remaining"], end.strftime("%d.%m."), when, -(-int(d["last24hUsageSeconds"]) // 3600))' "$out/limits" 2> /dev/null
}
# Beyond the included hours each one costs the owner money. So no machine is taken then, unless the owner has agreed to pay: the lead
# notes that in this file, and nobody else does.
pays="$pool/owner-pays"
# A thirtieth of the plan's hours is for one day, for all of us, unless the lead has put another number into this file.
day=$(cat "$pool/hours-a-day" 2> /dev/null || echo 18)
# How many more machines may start: what is left has to cover each that runs or is asked for to its full three hours.
room() {
  left=$(plan) || { echo 0; return; }
  # shellcheck disable=SC2086 # its five words
  set -- $left
  hours=$((day - $5))
  [ -e "$pays" ] || [ "$1" -ge "$hours" ] || hours=$1
  for d in "$pool"/*/; do [ ! -f "$d/born" ] || hours=$((hours - (2 * (10800 + $(cat "$d/born") - $(now)) + 3599) / 3600)); done
  [ "$hours" -ge 6 ] && echo $((hours / 6)) || echo 0
}
included() {
  left=$(plan) || { echo "the plan of the rented machines cannot be read, so none is taken: $(head -c 300 "$out/limits")" >&2; exit 75; }
  # shellcheck disable=SC2086 # its five words
  set -- $left
  [ "$1" -gt 0 ] || [ -e "$pays" ] || {
    echo "NO RENTED MACHINES: the included hours are used up until $3, and more would cost the owner money. Use tools/runs.py, which is free, or run it here." >&2; exit 75; }
}

# Takes free machines until there are `$1` of them, and starts the missing ones. Paid extra starts stay off, so with the
# hour used up it goes on once it has `$2`, or else waits for whatever becomes free first.
acquire() {
  included
  image || exit
  tries=0 taken=""
  while :; do
    exec 8> "$pool.lock"; flock 8
    fresh=""
    # The youngest first, for they last longest.
    for id in $(for d in "$pool"/*/; do [ -f "$d/born" ] && echo "$(cat "$d/born") $(basename "$d")"; done | sort -rn | cut -d" " -f2); do
      d="$pool/$id"
      [ "$(echo $mine $fresh | wc -w)" -lt "$1" ] || break
      case " $taken " in *" $id "*) continue ;; esac
      if owned "$id" || [ "$(cat "$d/base")" != "$base" ] || [ $(($(now) - $(cat "$d/born"))) -gt 7800 ]; then continue; fi
      cp "$d/busy" "$d/before"
      echo $$ > "$d/busy"
      fresh="$fresh $id"
    done
    exec 8>&-
    for id in $fresh; do
      if [ "$(cat "$pool/$id/before")" = end ]; then quiet "$id" end; else quiet "$id"; fi
      case $? in
      0) mine="$mine $id" ;;
      # Somebody's programs still run there. Not asked again by this command, for that may last.
      1) taken="$taken $id"; echo "$id still works for an earlier run"; [ -s "$pool/$id/before" ] || echo left > "$pool/$id/before"; cp "$pool/$id/before" "$pool/$id/busy" ;;
      *) if [ -s "$pool/$id/before" ]; then taken="$taken $id"; cp "$pool/$id/before" "$pool/$id/busy"; elif ready "$id" 3; then mine="$mine $id"; else drop "$id"; fi ;;
      esac
    done
    short=$(($1 - $(echo $mine | wc -w)))
    tries=$((tries + 1))
    # One after the other, so that two do not both count on the same hours.
    exec 9> "$pool.starts"; flock 9
    may=0 refused=""
    [ "$short" -le 0 ] || may=$(room)
    # All the missing ones at once, or, when the hour has not enough left, one after the other.
    for count in $short 1; do
      [ "$short" -gt 0 ] && [ "$count" -le "$may" ] || continue
      if "$boat" new --from "$base" --type large --no-env --allow-from me --ttl 10800 --count "$count" --label run=millionfold --json > "$out/new" 9>&-; then
        for id in $(ids "$out/new"); do
          mkdir -p "$pool/$id"; echo $$ > "$pool/$id/busy"; echo "$base" > "$pool/$id/base"; now > "$pool/$id/used"; now > "$pool/$id/born"
          mine="$mine $id"
        done
        break
      elif grep -q rate_limited "$out/new"; then refused=yes; else cat "$out/new"; exit 1; fi
    done
    exec 9>&-
    have=$(echo $mine | wc -w)
    [ "$have" -ge "$2" ] && return
    others=$(($(find "$pool" -mindepth 2 -maxdepth 2 -name born | wc -l) - have))
    left=$(plan)
    # shellcheck disable=SC2086
    set -- "$1" "$2" $left
    [ "$refused" ] && why="no start is left, the next is free at ${6:-?}" ||
      why="the hours are not enough for $2 more, three hours each and counted double: ${7:-?} of $day for this day are used, and ${3:-?} are left until ${5:-?}"
    # With too few machines to wait for, half an hour changes nothing.
    if [ $((have + others)) -lt "$2" ] && { [ -z "$refused" ] || [ "${4:-1}" = 0 ]; }; then
      echo "NO RENTED MACHINES: $why. Use tools/runs.py, which is free, or run it here." >&2; exit 75
    fi
    [ $tries != 1 ] || echo "no machine is free ($others at work), and $why: waiting for up to half an hour" >&2
    [ $tries -gt 180 ] && { cat "$out/new"; exit 1; }
    sleep 10
  done
}

# The pictures of the documents are large and no test reads them.
pack() { [ -z "$(git status --porcelain)" ] || echo "note: only what is committed is sent"; mkdir "$out/src"; git archive --format=tar HEAD | tar -x -C "$out/src" --exclude="docs/*.png" --exclude="docs/*.jpg"; }
# Every run has a folder of its own on the machine, so nothing of the run before it is seen: neither files nor what the
# compiler remembers, whose memory is emptied first.
run="r$$-$(now)"
work=/home/user/$run
send() {
  ready "$1" && "$boat" exec "$1" --timeout 60 -- sh -c 'find /dev/shm -mindepth 1 -delete' > "$2" 2>&1 &&
    "$boat" push "$1" "$out/src" --to "$work" >> "$2" 2>&1 || { cat "$2"; return 1; }
}
# On some fresh machines the first call of the compiler gives up ("the compiler store could not be read", or "source is
# corrupt" after some twenty seconds), with its store on the disk or in memory, and the next one works: `blood` tries again
# when it could not even start. A test that failed is never repeated.
warm='export PATH=$HOME/.blood/bin:$PATH; mkdir -p /dev/shm/blood; blood() { t=0; while :; do
  BLOOD_DB=${BLOOD_DB:-/dev/shm/blood/db} command blood "$@" > /dev/shm/said.$$ 2>&1; c=$?; t=$((t + 1))
  if [ $c != 0 ] && [ $t -lt 4 ] && grep -qE "compiler store could not be read|source is corrupt" /dev/shm/said.$$ && ! grep -q "executed=[1-9]" /dev/shm/said.$$; then echo "the compiler could not start, once more"; sleep 3; continue; fi
  cat /dev/shm/said.$$; return $c; done; }'
# begin MACHINE SECONDS COMMAND: starts a program there that needs no connection, and says its number in $there.
begin() {
  for _ in 1 2 3; do
    there=$(timeout 60 "$boat" exec "$1" --detach --json --cwd "$work" -- env MF_RUN="$run" timeout -k 10 "$2" sh -c "$3" 2>&1 | sed -n 's/.*"pid":\([0-9]*\).*/\1/p')
    [ -z "$there" ] || return 0
    # The answer may be lost and the program not.
    sleep 3
  done
  echo "nothing could be started on $1"; return 1
}
# follow MACHINE NUMBER LOG: brings its whole output and its exit code, through any number of lost connections: each time it
# reads from the start. 125: the machine knows nothing of it any more. 126: no answer for a quarter of an hour.
follow() {
  heard=$(now)
  while :; do
    "$boat" exec "$1" --attach "$2" --json > "$3.new" 2> "$3.err"
    said=$(grep '"type":"exit"' "$3.new" | tail -n 1)
    [ "$(wc -c < "$3.new")" -lt "$(cat "$3" 2> /dev/null | wc -c)" ] && [ -z "$said" ] || mv "$3.new" "$3"
    case "$said" in
    *'"status":"lost"'*) return 125 ;;
    *'"exitCode":'[0-9]*) return "$(echo "$said" | sed 's/.*"exitCode":\([0-9]*\).*/\1/')" ;;
    ?*) return 137 ;;
    esac
    if "$boat" exec "$1" --timeout 20 -- true > /dev/null 2>&1; then heard=$(now); fi
    [ $(($(now) - heard)) -lt "${PATIENCE:-900}" ] || return 126
    sleep 5
  done
}
# The answers come as JSON, with the text in "data" while they stream, or in "stdout" and "stderr" at the end.
plain() {
  python3 -c 'import json,sys
for l in open(sys.argv[1], errors="replace"):
    try:
        d = json.loads(l)
        sys.stdout.write(d.get("data", "") + d.get("stdout", "") + d.get("stderr", ""))
    except Exception: sys.stdout.write(l)' "$1"
}

case "$1" in
base) image && echo "the image $base is there" ;;
pool)
  # shellcheck disable=SC2046 # its five words
  set -- $(plan)
  echo "left: ${1:-?} counted hours until ${3:-?} (a large machine counts two each hour)$([ ! -e "$pays" ] || echo ", and the owner pays for more"), ${2:-?} starts today, the next one: ${4:-?}"
  echo "used in the last day: ${5:-?} of $day counted hours; so many more machines may start now: $(room)"
  for d in "$pool"/*/; do
    [ -f "$d/born" ] || continue
    id=$(basename "$d")
    echo "$id: $((($(now) - $(cat "$d/born")) / 60)) minutes old, $(if owned "$id"; then echo "at work"; else echo "free for $(($(now) - $(cat "$d/used"))) s"; fi)"
  done
  ;;
tidy) tidy ;;
test)
  shift
  want=${1:-6}
  [ $# -gt 0 ] && shift
  pack
  files=${*:-$(grep -rlE '^[[:space:]]*test ' src --include='*.blood' | xargs ls -S)}
  acquire "$want" $(((want + 1) / 2))
  parts=$(($(echo $mine | wc -w) * 2))
  i=0
  for f in $files; do echo "$f" >> "$out/part$((i % parts))"; i=$((i + 1)); done
  k=0
  jobs=""
  for id in $mine; do
    a="$out/part$k"; b="$out/part$((k + 1))"; k=$((k + 2))
    [ -f "$a" ] || continue
    (
      s=$(now)
      send "$id" "$a.push" || exit 1
      # Two groups of tests on each machine, with four of its eight cores each.
      for p in "$a" "$b"; do
        [ -f "$p" ] || continue
        (
          begin "$id" 1500 "$warm; BLOOD_DB=/dev/shm/blood/$(basename "$p") BLOOD_THREADS=4 BLOOD_JOBS=4; export BLOOD_DB BLOOD_THREADS BLOOD_JOBS; blood test --release --timeout 300 --slowest 3 $(tr '\n' ' ' < "$p")" > "$p.log" && follow "$id" "$there" "$p.log"
          echo $? > "$p.code"
          echo "$(basename "$p") on $id: exit $(cat "$p.code") after $(($(now) - s)) s, $(grep -aoE 'listed=[^\\]*' "$p.log" | tail -1)"
        ) &
      done
      wait
    ) &
    jobs="$jobs $!"
  done
  for j in $jobs; do wait "$j"; done
  bad=0
  for p in "$out"/part*; do
    case "$p" in *.log | *.code | *.push | *.err | *.new) continue ;; esac
    [ "$(cat "$p.code" 2>/dev/null)" = 0 ] || { bad=1; echo "== $(basename "$p")"; [ -f "$p.log" ] && plain "$p.log" | grep -vE 'pass cases|^ *pass' | head -60; }
  done
  # The sum of all groups, so that nobody has to add them up.
  cat "$out"/part*.log 2>/dev/null | grep -aoE 'executed=[0-9]+ passed=[0-9]+ failed=[0-9]+' | awk -F'[= ]' '{e += $2; p += $4; f += $6} END {print "in all: " e " tests, " p " passed, " f " failed"}'
  echo "logs in $out"
  exit $bad
  ;;
build)
  [ $# = 3 ] || { sed -n 2,13p "$0"; exit 2; }
  pack
  acquire 1 1
  id=$(echo $mine)
  send "$id" "$out/push" || exit 1
  begin "$id" 1500 "$warm; blood build $2 -o /dev/shm/program --release" || exit 1
  follow "$id" "$there" "$out/log"
  code=$?
  plain "$out/log"
  [ $code = 0 ] || exit $code
  # The machine opens nothing to the outside, so the program comes as text through the same channel as every answer.
  # An answer is cut off after some megabytes, so a big program comes in pieces of three.
  "$boat" exec "$id" --timeout 300 -- sh -c "sha256sum < /dev/shm/program | cut -c1-64; gzip -9c /dev/shm/program > /dev/shm/packed; wc -c < /dev/shm/packed" > "$out/down" 2>&1
  plain "$out/down" > "$out/text"
  sum=$(sed -n 1p "$out/text") size=$(sed -n 2p "$out/text" | tr -cd 0-9)
  at=0
  : > "$out/packed"
  while [ "$at" -lt "${size:-0}" ]; do
    "$boat" exec "$id" --timeout 300 -- sh -c "tail -c +$((at + 1)) /dev/shm/packed | head -c 3000000 | base64 -w 0" > "$out/down" 2>&1
    plain "$out/down" | base64 -d >> "$out/packed"
    at=$((at + 3000000))
  done
  gunzip < "$out/packed" > "$3.new"
  [ "$sum" = "$(sha256sum < "$3.new" | cut -c1-64)" ] || { rm -f "$3.new"; echo "the program came damaged: $(wc -c < "$out/packed") of $size bytes"; exit 1; }
  chmod +x "$3.new" && mv "$3.new" "$3"
  ;;
run | join)
  keep=yes parts=""
  if [ "$1" = run ]; then
    shift
    [ $# -gt 0 ] || { sed -n 2,13p "$0"; exit 2; }
    pack
    acquire $# $#
    k=0
    for id in $mine; do
      k=$((k + 1)); command=$1; shift
      (
        send "$id" "$out/run$k.push" && begin "$id" 6600 "$warm; $command" || exit 1
        touch "$out/$id.begun"
        # For `join`: which machine and which program, and the first line of the command.
        echo "$k $id $there $(echo "$command" | head -n 1 | cut -c1-200)" >> "$pool/$run.run"
        follow "$id" "$there" "$out/run$k.log"
      ) &
      jobs="$jobs $!" parts="$parts $k"
    done
    echo "this is $run, on machines with $(for id in $mine; do echo "$(((10800 + $(cat "$pool/$id/born") - $(now)) / 60))"; done | sort -n | head -n 1) minutes left or more"
  else
    run=${2:-}
    [ -n "$run" ] && [ -s "$pool/$run.run" ] || { echo "no such run; those of the last day:"; find "$pool" -name 'r*.run' -exec basename {} .run \;; exit 2; }
    sort -n "$pool/$run.run" > "$out/list"
    while read -r k id there command; do
      # Whoever follows a run has its machine, unless somebody else works on it by now. The output can be read all the same.
      exec 8> "$pool.lock"; flock 8
      if [ -f "$pool/$id/born" ] && ! owned "$id" && ! quiet "$id" < /dev/null; then
        echo $$ > "$pool/$id/busy"; mine="$mine $id"; touch "$out/$id.begun"
      fi
      exec 8>&-
      follow "$id" "$there" "$out/run$k.log" < /dev/null &
      jobs="$jobs $!" parts="$parts $k"
    done < "$out/list"
  fi
  bad=0
  # shellcheck disable=SC2086 # one word for each program
  set -- $jobs
  for k in $parts; do
    wait "$1"; code=$?; shift
    what=$(sed -n "s/^$k [^ ]* [0-9]* //p" "$pool/$run.run" 2> /dev/null) id=$(sed -n "s/^$k \([^ ]*\) .*/\1/p" "$pool/$run.run" 2> /dev/null)
    [ $code = 0 ] || bad=1
    case $code in
    125) echo "== $what: the machine $id knows nothing of it any more" ;;
    126) cut=yes; echo "== $what: no answer from $id" ;;
    *) touch "$out/${id:-none}.ended"; { echo "== $what: exit $code"; [ ! -f "$out/run$k.log" ] || plain "$out/run$k.log"; } > "$out/run$k.txt"; tail -n 200 "$out/run$k.txt" ;;
    esac
  done
  echo "logs in $out"
  exit $bad
  ;;
*) sed -n 2,13p "$0"; exit 2 ;;
esac

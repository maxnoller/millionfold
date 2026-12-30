#!/bin/sh
# Tests, long runs and builds on rented machines (boat.dev), so that they do not wait for this one. Needs `boat login` once.
# usage: tools/cloud.sh test [MACHINES] [FILE...]  runs the test files spread over so many machines; without files: all
#        tools/cloud.sh run 'COMMAND' ...          each command in a checkout on a machine of its own, side by side, for
#                                                  long simulations: 'blood build millionfold.stress.main -o s --release && ./s soak 1 4 400 60000'
#        tools/cloud.sh build ENTRY PROGRAM        builds the committed state there and brings the program here, in about a minute
#        tools/cloud.sh base                       makes the machine image for this version of Blood, if there is none.
#                                                  Every other command does that too, and whoever comes meanwhile waits
#        tools/cloud.sh pool | tidy                shows the machines, or gives back those that nobody has used for twenty minutes
# Sends the committed state of this checkout, nothing else; only this address may connect to the machines. They have no
# graphics card, and share their processors: pictures and timings stay here.
# Only 60 machines may start in an hour and 200 in a day, so all checkouts share them: a free one is taken over with an
# empty work folder, a new one starts when none is free. Twenty minutes without work, or three hours, end a machine.
cd "$(dirname "$0")/.." || exit 1
boat=${BOAT:-$HOME/.ascii/bin/boat}
export BOAT_NO_UPDATE=1
version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' package.blood)
base="mf-base-$(echo "$version" | tr . -)"
pool=${POOL:-/tmp/millionfold-pool}
mkdir -p "$pool"
out=$(mktemp -d /tmp/millionfold-cloud.XXXXXX)
# /tmp is memory: the logs of earlier runs go after a day.
find /tmp -maxdepth 1 -user "$(id -un)" -name 'millionfold-cloud.??????' -mmin +1440 -exec rm -r {} + 2> /dev/null
mine=""
now() { date +%s; }

# A machine is a folder in the pool: when it was born, which image it has, who works on it, and when it was last used.
owned() { [ -s "$pool/$1/busy" ] && kill -0 "$(cat "$pool/$1/busy")" 2> /dev/null; }
# Ends a machine. Its folder stays, marked as gone.
drop() { "$boat" delete "$1" --yes > "$out/gone" 2>&1; mv "$pool/$1/born" "$pool/$1/was"; }
tidy() {
  exec 8> "$pool.lock"; flock 8
  for d in "$pool"/*/; do
    [ -f "$d/born" ] || continue
    id=$(basename "$d")
    owned "$id" && continue
    if [ $(($(now) - $(cat "$d/used"))) -ge 1200 ] || [ $(($(now) - $(cat "$d/born"))) -gt 9000 ]; then drop "$id"; fi
  done
  exec 8>&-
}
give_back() {
  for id in $mine; do now > "$pool/$id/used"; : > "$pool/$id/busy"; done
  # The logs stay for a day; the copies of the sources and of a built program do not.
  rm -rf "$out/src" "$out/down" "$out/text"
  if [ -n "$mine" ]; then (trap '' HUP; sleep 1220; tidy) > /dev/null 2>&1 < /dev/null & fi
}
trap give_back EXIT
trap 'exit 130' INT TERM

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
    echo "making the image $base, once for everybody"
    "$boat" new --no-env --inbound boat-only --ttl 2400 --json > "$out/first" || { cat "$out/first"; exit 1; }
    id=$(ids "$out/first" | head -1)
    trap '"$boat" delete "$id" --yes > /dev/null 2>&1' EXIT
    ready "$id" || { echo "the machine does not answer"; exit 1; }
    "$boat" exec "$id" --timeout 600 -- sh -c "sudo apt-get update -qq && sudo apt-get install -y -qq curl gcc libgl-dev libegl-dev libx11-dev libasound2-dev >/dev/null && curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version $version && ~/.blood/bin/blood --version" || exit 1
    "$boat" snapshot "$id" "$base"
  )
}

# Takes free machines until there are `$1` of them, and starts the missing ones. Paid extra starts stay off, so with the
# hour used up it goes on once it has `$2`, or else waits for whatever becomes free first.
acquire() {
  image || exit 1
  tries=0
  while :; do
    exec 8> "$pool.lock"; flock 8
    fresh=""
    for d in "$pool"/*/; do
      [ -f "$d/born" ] || continue
      [ "$(echo $mine $fresh | wc -w)" -lt "$1" ] || break
      id=$(basename "$d")
      if owned "$id" || [ "$(cat "$d/base")" != "$base" ] || [ $(($(now) - $(cat "$d/born"))) -gt 7800 ]; then continue; fi
      echo $$ > "$d/busy"
      fresh="$fresh $id"
    done
    exec 8>&-
    for id in $fresh; do
      if ready "$id" 3; then mine="$mine $id"; else drop "$id"; fi
    done
    short=$(($1 - $(echo $mine | wc -w)))
    # All the missing ones at once, or, when the hour has not enough left, one after the other.
    for count in $short 1; do
      [ "$short" -gt 0 ] || break
      if "$boat" new --from "$base" --type large --no-env --allow-from me --ttl 10800 --count "$count" --label run=millionfold --json > "$out/new"; then
        for id in $(ids "$out/new"); do
          mkdir -p "$pool/$id"; echo $$ > "$pool/$id/busy"; echo "$base" > "$pool/$id/base"; now > "$pool/$id/used"; now > "$pool/$id/born"
          mine="$mine $id"
        done
        break
      elif ! grep -q rate_limited "$out/new"; then cat "$out/new"; exit 1; fi
    done
    [ "$(echo $mine | wc -w)" -ge "$2" ] && return
    tries=$((tries + 1))
    [ $tries = 13 ] && echo "no machine is free, and the starts of this hour are used up: waiting for up to half an hour"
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
# On some fresh machines the compiler gives up at once ("the compiler store could not be read"), with its store on the disk
# or in memory, and starts well a moment later: `blood` tries again when it could not even start. A test that failed is
# never repeated.
warm='export PATH=$HOME/.blood/bin:$PATH; mkdir -p /dev/shm/blood; blood() { t=0; while :; do
  BLOOD_DB=${BLOOD_DB:-/dev/shm/blood/db} command blood "$@" > /dev/shm/said.$$ 2>&1; c=$?; t=$((t + 1))
  if [ $c != 0 ] && [ $t -lt 4 ] && grep -q "compiler store could not be read" /dev/shm/said.$$ && ! grep -q "executed=[1-9]" /dev/shm/said.$$; then echo "the compiler could not start, once more"; sleep 3; continue; fi
  cat /dev/shm/said.$$; return $c; done; }'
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
          "$boat" exec "$id" --cwd "$work" --timeout 1500 -- sh -c "$warm; BLOOD_DB=/dev/shm/blood/$(basename "$p") BLOOD_THREADS=4 BLOOD_JOBS=4; export BLOOD_DB BLOOD_THREADS BLOOD_JOBS; blood test --release --timeout 300 --slowest 3 $(tr '\n' ' ' < "$p")" > "$p.log" 2>&1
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
    case "$p" in *.log | *.code | *.push) continue ;; esac
    [ "$(cat "$p.code" 2>/dev/null)" = 0 ] || { bad=1; echo "== $(basename "$p")"; [ -f "$p.log" ] && plain "$p.log" | grep -vE 'pass cases|^ *pass' | head -60; }
  done
  # The sum of all groups, so that nobody has to add them up.
  cat "$out"/part*.log 2>/dev/null | grep -aoE 'executed=[0-9]+ passed=[0-9]+ failed=[0-9]+' | awk -F'[= ]' '{e += $2; p += $4; f += $6} END {print "in all: " e " tests, " p " passed, " f " failed"}'
  echo "logs in $out"
  exit $bad
  ;;
build)
  [ $# = 3 ] || { sed -n 2,9p "$0"; exit 2; }
  pack
  acquire 1 1
  id=$(echo $mine)
  send "$id" "$out/push" || exit 1
  "$boat" exec "$id" --cwd "$work" --timeout 1500 -- sh -c "$warm; blood build $2 -o /dev/shm/program --release" > "$out/log" 2>&1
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
run)
  shift
  [ $# -gt 0 ] || { sed -n 2,9p "$0"; exit 2; }
  pack
  acquire $# $#
  bad=0; k=0; all=""
  for id in $mine; do
    k=$((k + 1)); command=$1; shift
    (
      send "$id" "$out/run$k.push" || exit 1
      "$boat" exec "$id" --cwd "$work" --timeout 6600 -- sh -c "$warm; $command" > "$out/run$k.log" 2>&1
      code=$?
      { echo "== $command: exit $code"; plain "$out/run$k.log"; } > "$out/run$k.txt"
      exit $code
    ) &
    all="$all $!"
  done
  k=0
  for p in $all; do k=$((k + 1)); wait "$p" || bad=1; tail -n 200 "$out/run$k.txt"; done
  echo "logs in $out"
  exit $bad
  ;;
*) sed -n 2,9p "$0"; exit 2 ;;
esac

#!/bin/sh
# Tests on rented machines (boat.dev), so that they do not wait for this one. Needs `boat login` once.
# Twelve machines at most start in a minute, 60 in an hour and 200 in a day.
# usage: tools/cloud.sh base                       makes the machine image, once for each version of Blood
#        tools/cloud.sh test [MACHINES] [FILE...]  runs the test files spread over so many machines; without files: all
#        tools/cloud.sh run 'COMMAND' ...          each command in a checkout on a machine of its own, side by side, for
#                                                  long simulations: 'blood build millionfold.stress.main -o s --release && ./s soak 1 4 400 60000'
#        tools/cloud.sh build ENTRY PROGRAM        builds the committed state there and brings the program here, in about a minute
# Sends the committed state of this checkout, nothing else; only this address may connect to them. The machines are erased at the end, also after Ctrl-C,
# and by themselves after 40 minutes. They have no graphics card: pictures and timings stay here.
cd "$(dirname "$0")/.." || exit 1
boat=${BOAT:-$HOME/.ascii/bin/boat}
export BOAT_NO_UPDATE=1
version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' package.blood)
base="mf-base-$(echo "$version" | tr . -)"
label="run=mf-$$-$(date +%s)"
out=$(mktemp -d)
trap '"$boat" delete --label "$label" --yes > "$out/gone" 2>&1' EXIT
trap 'exit 130' INT TERM

# The pictures of the documents are large and no test reads them.
pack() { [ -z "$(git status --porcelain)" ] || echo "note: only what is committed is sent"; mkdir "$out/src"; git archive --format=tar HEAD | tar -x -C "$out/src" --exclude="docs/*.png" --exclude="docs/*.jpg"; }
# So many machines. The limits of a minute and an hour pass by themselves; paid extra starts stay off.
start() {
  n=0
  until "$boat" new --from "$base" --type large --no-env --allow-from me --ttl "$2" --count "$1" --label "$label" --json > "$out/new"; do
    n=$((n + 1))
    if [ $n -gt 90 ] || ! grep -q rate_limited "$out/new"; then cat "$out/new"; exit 1; fi
    [ $n = 13 ] && echo "the 60 starts of this hour are used up, waiting for up to a quarter of an hour"
    sleep 10
  done
}
# On some fresh machines the compiler gives up at once ("the compiler store could not be read"), with its store on the disk
# or in memory, and starts well a moment later: `blood` tries again when it could not even start. A test that failed is never repeated.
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
ids() { grep -oE '"(id|sandboxId|sandbox_id)" *: *"[^"]+"' "$1" | sed 's/.*"\([^"]*\)"$/\1/' | sort -u; }
ready() { tries=0; until "$boat" exec "$1" --timeout 20 -- true > /dev/null 2>&1; do tries=$((tries + 1)); [ $tries -gt 60 ] && return 1; sleep 2; done; }

case "$1" in
base)
  "$boat" new --no-env --inbound boat-only --ttl 2400 --label "$label" --json > "$out/new" || { cat "$out/new"; exit 1; }
  id=$(ids "$out/new" | head -1)
  ready "$id" || { echo "the machine does not answer"; exit 1; }
  "$boat" exec "$id" --timeout 600 -- sh -c "sudo apt-get update -qq && sudo apt-get install -y -qq curl gcc libgl-dev libegl-dev libx11-dev libasound2-dev >/dev/null && curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version $version && ~/.blood/bin/blood --version" || exit 1
  "$boat" snapshot "$id" "$base"
  ;;
test)
  shift
  machines=${1:-6}
  [ $# -gt 0 ] && shift
  pack
  files=${*:-$(grep -rlE '^[[:space:]]*test ' src --include='*.blood' | xargs ls -S)}
  parts=$((machines * 2))
  i=0
  for f in $files; do echo "$f" >> "$out/part$((i % parts))"; i=$((i + 1)); done
  start "$machines" 2400
  n=0
  for id in $(ids "$out/new"); do
    a="$out/part$n"; b="$out/part$((n + 1))"; n=$((n + 2))
    [ -f "$a" ] || continue
    (
      s=$(date +%s)
      ready "$id" && "$boat" push "$id" "$out/src" --to /home/user/work > "$a.push" 2>&1 || cat "$a.push"
      cp "$a.push" "$b.push"
      # Two groups of tests on each machine, with four of its eight cores each.
      for p in "$a" "$b"; do
        [ -f "$p" ] || continue
        (
          "$boat" exec "$id" --cwd /home/user/work --timeout 1500 -- sh -c "$warm; BLOOD_DB=/dev/shm/blood/$(basename "$p") BLOOD_THREADS=4 BLOOD_JOBS=4; export BLOOD_DB BLOOD_THREADS BLOOD_JOBS; blood test --release --timeout 300 --slowest 3 $(tr '\n' ' ' < "$p")" > "$p.log" 2>&1
          echo $? > "$p.code"
          echo "$(basename "$p") on $id: exit $(cat "$p.code") after $(($(date +%s) - s)) s, $(grep -aoE 'listed=[^\\]*' "$p.log" | head -1)"
        ) &
      done
      wait
    ) &
  done
  wait
  bad=0
  for p in "$out"/part*; do
    case "$p" in *.log | *.code | *.push) continue ;; esac
    [ "$(cat "$p.code" 2>/dev/null)" = 0 ] || { bad=1; echo "== $(basename "$p")"; grep -vE 'pass cases|^ *pass' "$p.log" | head -60; }
  done
  echo "logs in $out"
  exit $bad
  ;;
build)
  [ $# = 3 ] || { sed -n 2,9p "$0"; exit 2; }
  pack
  start 1 2400
  id=$(ids "$out/new" | head -1)
  ready "$id" && "$boat" push "$id" "$out/src" --to /home/user/work > "$out/push" 2>&1 || { cat "$out/push"; exit 1; }
  "$boat" exec "$id" --cwd /home/user/work --timeout 1500 -- sh -c "$warm; blood build $2 -o /home/user/program --release" > "$out/log" 2>&1
  code=$?
  plain "$out/log"
  [ $code = 0 ] || exit $code
  # The machine opens nothing to the outside, so the program comes as text through the same channel as every answer.
  "$boat" exec "$id" --timeout 300 -- sh -c "sha256sum < /home/user/program | cut -c1-64 > /home/user/sum; cat /home/user/sum; gzip -9c /home/user/program | base64 -w 0" > "$out/down" 2>&1
  plain "$out/down" > "$out/text"
  tail -n +2 "$out/text" | base64 -d | gunzip > "$3.new"
  [ "$(head -1 "$out/text")" = "$(sha256sum < "$3.new" | cut -c1-64)" ] || { echo "the program came damaged"; exit 1; }
  chmod +x "$3.new" && mv "$3.new" "$3"
  ;;
run)
  shift
  [ $# -gt 0 ] || { sed -n 2,9p "$0"; exit 2; }
  pack
  start $# 7200
  bad=0; n=0; all=""
  for id in $(ids "$out/new"); do
    n=$((n + 1)); command=$1; shift
    (
      ready "$id" && "$boat" push "$id" "$out/src" --to /home/user/work > "$out/run$n.push" 2>&1 || cat "$out/run$n.push"
      "$boat" exec "$id" --cwd /home/user/work --timeout 6600 -- sh -c "$warm; $command" > "$out/run$n.log" 2>&1
      code=$?
      { echo "== $command: exit $code"; plain "$out/run$n.log"; } > "$out/run$n.txt"
      exit $code
    ) &
    all="$all $!"
  done
  n=0
  for p in $all; do n=$((n + 1)); wait "$p" || bad=1; tail -n 200 "$out/run$n.txt"; done
  echo "logs in $out"
  exit $bad
  ;;
*) sed -n 2,9p "$0" ; exit 2 ;;
esac

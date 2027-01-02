#!/bin/bash
# REPLACE=NAME tools/card.sh … or REPLACE=NAME tools/ab.py …: the run takes the place of the one that this checkout started with the same
# name before, if that still waits or loads. Those two call this, with their process: tools/replace.sh PID
# The one that goes says so, and ends with the exit code 76. One that has the card already finishes, for that takes seconds. Runs that one
# script has started (one session) never replace each other, so the halves of a comparison are safe. Nothing is replaced without the name.
set -u
g=${CARD:-/tmp/millionfold-gpu}
name=${REPLACE:?a name} new=$1
case "$name" in *[!A-Za-z0-9._-]*) echo "REPLACE=$name: letters, digits, dots and dashes only" >&2; exit 2 ;; esac
session() { ps -o sid= -p "$1" 2> /dev/null | tr -d ' '; }
mkdir -p "$g.as"
list=$g.as/$(git rev-parse --show-toplevel 2> /dev/null | tr -c 'A-Za-z0-9.\n' -)+$name
exec 9> "$list.lock"
flock 9
mine=$(session "$new") kept=()
while read -r old; do
  # Its environment tells that the number has not gone to another program since.
  tr '\0' '\n' < "/proc/$old/environ" 2> /dev/null | grep -qxF "REPLACE=$name" || continue
  if [ "$(session "$old")" = "$mine" ]; then kept+=("$old"); continue; fi
  read -r what _ doing 2> /dev/null < "$g.who/$old" || what=waits doing="a comparison"
  [ "$what" != has ] || continue
  # What waits at a lock hears of it only when that ends.
  kill -USR1 "$old" 2> /dev/null && echo "card.sh: this takes the place of an older run: $doing" >&2
  pkill -TERM -P "$old" -x flock
done < <(cat "$list" 2> /dev/null)
printf '%s\n' "${kept[@]}" "$new" | sed '/^$/d' > "$list"

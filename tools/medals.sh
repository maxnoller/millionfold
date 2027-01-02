#!/bin/sh
# The days on which the scripted mayor wins each scenario, beside the days for its medals, on four machines of GitHub; to be looked
# at before a release, for the economy moves them. In Inheritance and Bright minds "better plan" is the one that shows that
# gold can be won. Right is: gold won by some games but few of "hands 1", or by the better plan, and silver by most others.
# Bright minds is the exception: there a plain plan wins bronze.
# usage: tools/medals.sh, which takes about five minutes
cd "$(dirname "$0")/.." || exit 1
all() { echo "blood build millionfold.scenario_bench.main -o s --release > /tmp/b 2>&1 || { tail -30 /tmp/b; exit 1; }; printf '%s\n' $1 | tr , ' ' | BLOOD_THREADS=1 xargs -P 4 -L 1 ./s medals 2>&1 | grep -a 'DAYS' | sort"; }
tools/runs.py run "$(all '0,16,1 1,16,1 2,16,1 3,16,1')" "$(all '4,16,1 5,16,1 6,16,1 7,16,1')" "$(all '7,16,0 8,8,0')" "$(all '8,8,1 9,4,1')" |
    sed 's/Scenario\.//' | grep -a '^DAYS\|rejected\|error\|^this is\|waiting\|^GitHub'

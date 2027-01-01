#!/usr/bin/env python3
"""budget.py BEFORE AFTER [VIEW...]   Does a picture keep to the time that docs/realism.md gives each level?

Takes million, night, towers and pavement (or the views named) at Best, High and Middle with two programs, and prints the table for
docs/views.md. `-` as BEFORE measures AFTER alone. Exit code 1: a line of AFTER is not 3 % under its limit in every round. Both programs
must know `millionfold views`; what each pass takes is told by those from January 2027 on.
  PAIRS=2             how often each is measured
  LEVELS="high low"   other levels; Low has no limit
  URGENT=1            `million` goes before others at the card
  KEEP=DIR            keeps all that was measured
What others used of the card meanwhile comes from tools/card.sh. From 10 % on a start is made once more, and the quieter one counts.
Without a card the figures say nothing.
"""
import os
import statistics
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LIMITS = {"best": 16.0, "high": 11.0, "middle": 7.0, "low": float("inf")}
MARGIN = 0.03  # a line fits when it is so much under its limit, not just at it
VIEWS = ["million", "night", "towers", "pavement"]
NAMED = 4  # so many passes, the dearest first
FULL = 75  # from card.sh: the card's memory was nearly full, the times do not count
DISTURBED = 10  # percent of the card that others used, from which on card.sh does not trust the times
TRIES = 2


def take(program, out, level, views):
    """One program at one level, called directly, so that it asks for the card by itself if it can. Answers the folder of the start
    that was disturbed least, what others used of the card then, and the load of the computer."""
    env = {k: v for k, v in os.environ.items() if k != "URGENT" or "million" in views}
    best = None
    for k in range(TRIES):
        to = out / str(k)
        to.mkdir(parents=True, exist_ok=True)
        told = subprocess.run(["tools/card.sh", "measure", program, "views", to, *views, "--level", level, "--hidden"],
                              capture_output=True, text=True, env=env)
        if told.returncode == 0:
            share = disturbance(to)
            if best is None or share < best[1]:
                best = (to, share)
            if share < DISTURBED:
                break
        elif told.returncode != FULL:
            # Told at once, for the others may wait at the card for a long time yet.
            print(f"{program} {' '.join(views)} {level}: exit code {told.returncode}\n{told.stderr.strip()}", file=sys.stderr, flush=True)
            sys.exit("a measurement failed, see above")
    if best is None:
        sys.exit(f"the card's memory was full {TRIES} times, {level}")
    return *best, float(Path("/proc/loadavg").read_text().split()[0])


def disturbance(folder):
    """Percent of the card that others used at most during the last start that wrote to `folder`; card.sh tells it in others.txt.
    Times of which nobody knows that do not count, as if somebody else had had all of it."""
    told = folder / "others.txt"
    return int(told.read_text().splitlines()[-1].split("%")[0].split()[-1]) if told.exists() else 100


def read(text, view):
    """Milliseconds of a view, and of each of its passes if they are known, out of a times.txt."""
    for line in text.splitlines():
        field = line.split("\t")
        if field[0] == view:
            passes = [p.rsplit("=", 1) for p in field[9].split(", ") if "=" in p] if len(field) > 9 else []
            return float(field[2]), {name: int(us) / 1000 for name, us in passes}
    raise KeyError(view)


def row(view, level, before, after):
    """A line of the table, and whether AFTER is far enough under the limit in every round."""
    limit = LIMITS[level]
    mean = {name: statistics.mean(p.get(name, 0) for _, p in after) for name in after[0][1]}
    dear = sorted(mean.items(), key=lambda p: -p[1])[:NAMED]
    worst = max(t for t, _ in after)
    fits = worst <= limit * (1 - MARGIN)
    answer = "yes" if fits else f"**no, +{worst - limit:.1f}**" if worst > limit else "**no margin**"
    cells = [view, level.capitalize(), f"{limit:.0f}" if limit < 1000 else "–", " ".join(f"{t:.2f}" for t, _ in before) or "–", " ".join(f"{t:.2f}" for t, _ in after),
             answer, ", ".join(f"{name} {t:.2f}" for name, t in dear) or "–"]
    return "| " + " | ".join(cells) + " |", fits


def main(args):
    if len(args) < 2 or args[0].startswith("-") and args[0] != "-":
        sys.exit(__doc__)
    programs = {which: str(Path(p).resolve()) for which, p in zip(("before", "after"), args) if p != "-"}
    levels = os.environ.get("LEVELS", "best high middle").split()
    os.chdir(Path(__file__).resolve().parent.parent)
    views = args[2:] or VIEWS
    rounds = int(os.environ.get("PAIRS", "2"))
    for name in ("DISPLAY", "WAYLAND_DISPLAY"):
        os.environ.pop(name, None)
    subprocess.run([programs["after"], "views", "--grow", *views], check=True)
    # One start for each town: loading it takes longer than the pictures.
    towns = [part for part in ([v for v in views if v == "million"], [v for v in views if v != "million"]) if part]
    with tempfile.TemporaryDirectory() as work, ThreadPoolExecutor(64) as line:
        work = Path(os.environ.get("KEEP") or work)
        asked = {}
        for r in range(rounds):
            for town in towns:
                for level in levels:
                    for which, program in programs.items():
                        asked[r, which, level, town[0]] = line.submit(take, program, work / str(r) / which / level / town[0], level, town)
                        time.sleep(0.05)  # they stand in line in this order
        got_all = {k: a.result() for k, a in asked.items()}
        loads = [load for _, _, load in got_all.values()]
        shares = [share for _, share, _ in got_all.values()]

        def found(r, which, level, view):
            first = next(t[0] for t in towns if view in t)
            return read((got_all[r, which, level, first][0] / "times.txt").read_text(), view)

        print("| View | Level | Limit, ms | Before | After | Fits | Dearest passes after |\n|---|---|---|---|---|---|---|")
        good = True
        for v in views:
            for level in levels:
                got = [[found(r, w, level, v) for r in range(rounds)] if w in programs else [] for w in ("before", "after")]
                line, fits = row(v, level, *got)
                good = good and fits
                print(line)
        print(f"\nLoad {min(loads):.0f} to {max(loads):.0f}, {rounds} rounds, others used at most {max(shares)} % of the card.")
        if max(shares) >= DISTURBED:
            loud = [f"{' '.join(map(str, k))} {share} %" for k, (_, share, _) in got_all.items() if share >= DISTURBED]
            print(f"Disturbed, so too long perhaps: {', '.join(loud)}")
            good = False
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

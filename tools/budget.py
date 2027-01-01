#!/usr/bin/env python3
"""budget.py BEFORE AFTER [VIEW...]   Does a picture keep to the time that docs/realism.md gives each level?

Takes million, night, towers and pavement (or the views named) at Best, High and Middle with two programs, PAIRS=2 times, and prints the
table for docs/views.md. Exit code 1: a line of AFTER is not 3 % under its limit in every round. Both programs must know `millionfold views`; what each pass takes is told
by those from January 2027 on. A last line, which has no limit, is `million` at High with all points of the picture drawn in each frame
(AFTER alone, `--sharp 100`): High and Middle draw fewer, and the passes themselves shall go on getting cheaper. URGENT=1 lets `million` go before others at the card.
Without a card, or beside another program on it, the figures say nothing.
"""
import os
import statistics
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LIMITS = {"best": 16.0, "high": 11.0, "middle": 7.0}
MARGIN = 0.03  # a line fits when it is so much under its limit, not just at it
VIEWS = ["million", "night", "towers", "pavement"]
NAMED = 4  # so many passes, the dearest first
FULL = 75  # from card.sh: the card's memory was nearly full, the times do not count


def take(program, out, level, views, *more):
    """One program at one level, called directly, so that it asks for the card by itself if it can. Answers the load of the computer."""
    out.mkdir(parents=True, exist_ok=True)
    env = {k: v for k, v in os.environ.items() if k != "URGENT" or "million" in views}
    for _ in range(3):
        told = subprocess.run(["tools/card.sh", "measure", program, "views", out, *views, "--level", level, *more, "--hidden"],
                              capture_output=True, text=True, env=env)
        if told.returncode == 0:
            return float(Path("/proc/loadavg").read_text().split()[0])
        if told.returncode != FULL:
            break
    # Told at once, for the others may wait at the card for a long time yet.
    print(f"{program} {' '.join(views)} {level}: exit code {told.returncode}\n{told.stderr.strip()}", file=sys.stderr, flush=True)
    sys.exit("a measurement failed, see above")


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
    cells = [view, level.capitalize(), f"{limit:.0f}", " ".join(f"{t:.2f}" for t, _ in before), " ".join(f"{t:.2f}" for t, _ in after),
             answer, ", ".join(f"{name} {t:.2f}" for name, t in dear) or "–"]
    return "| " + " | ".join(cells) + " |", fits


def main(args):
    if len(args) < 2 or args[0].startswith("-"):
        sys.exit(__doc__)
    programs = {"before": str(Path(args[0]).resolve()), "after": str(Path(args[1]).resolve())}
    os.chdir(Path(__file__).resolve().parent.parent)
    views = args[2:] or VIEWS
    rounds = int(os.environ.get("PAIRS", "2"))
    for name in ("DISPLAY", "WAYLAND_DISPLAY"):
        os.environ.pop(name, None)
    subprocess.run([programs["after"], "views", "--grow", *views], check=True)
    # One start for each town: loading it takes longer than the pictures.
    towns = [part for part in ([v for v in views if v == "million"], [v for v in views if v != "million"]) if part]
    with tempfile.TemporaryDirectory() as work, ThreadPoolExecutor(64) as line:
        asked = []
        for r in range(rounds):
            for town in towns:
                for level in LIMITS:
                    for which, program in programs.items():
                        asked.append(line.submit(take, program, Path(work, str(r), which, level, town[0]), level, town))
                        time.sleep(0.05)  # they stand in line in this order
            if "million" in views:
                asked.append(line.submit(take, programs["after"], Path(work, str(r), "all", "high", "million"), "high", ["million"], "--sharp", "100"))
                time.sleep(0.05)
        loads = [a.result() for a in asked]

        def found(r, which, level, view):
            first = next(t[0] for t in towns if view in t)
            return read(Path(work, str(r), which, level, first, "times.txt").read_text(), view)

        print("| View | Level | Limit, ms | Before | After | Fits | Dearest passes after |\n|---|---|---|---|---|---|---|")
        good = True
        for v in views:
            for level in LIMITS:
                got = [[found(r, w, level, v) for r in range(rounds)] for w in programs]
                line, fits = row(v, level, *got)
                good = good and fits
                print(line)
        if "million" in views:
            whole = [read(Path(work, str(r), "all", "high", "million", "times.txt").read_text(), "million") for r in range(rounds)]
            dear = sorted(((n, statistics.mean(p.get(n, 0) for _, p in whole)) for n in whole[0][1]), key=lambda p: -p[1])[:NAMED]
            print(f"| million | High, 100 % | – | | {' '.join(f'{t:.2f}' for t, _ in whole)} | | {', '.join(f'{n} {t:.2f}' for n, t in dear) or '–'} |")
        print(f"\nLoad {min(loads):.0f} to {max(loads):.0f}, {rounds} rounds.")
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

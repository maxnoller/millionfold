#!/usr/bin/env python3
"""budget.py BEFORE AFTER [VIEW...]   Does a picture keep to the time that docs/realism.md gives each level?

Takes million, night, towers and avenue (or the views named) at Best, High and Middle with two programs in turns, PAIRS=2 times, and
prints the table for docs/views.md. Exit code 1: AFTER is over a limit. Each view of each round is one turn at the card of about a
minute and a half. Both programs must know `millionfold views`; what each pass takes is told by those from January 2027 on.
URGENT=1 lets `million` go before others at the card.
Without a card, or beside another program on it, the figures say nothing.
"""
import os
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

LIMITS = {"best": 16.0, "high": 11.0, "middle": 7.0}
VIEWS = ["million", "night", "towers", "avenue"]
NAMED = 4  # so many passes, the dearest first
FULL = 75  # from card.sh: the card's memory was nearly full, the times do not count


def turn(before, after, view, out):
    """One turn at the card: all levels, both programs one right after the other."""
    for level in LIMITS:
        for which, program in (("before", before), ("after", after)):
            to = Path(out, which, level)
            to.mkdir(parents=True, exist_ok=True)
            load = Path("/proc/loadavg").read_text().split()[0]
            told = subprocess.run([program, "views", to, view, "--level", level, "--hidden"], capture_output=True, text=True)
            if told.returncode:
                sys.exit(f"{program} {view} {level}: {told.stderr.strip()}")
            with Path(out, "load").open("a") as f:
                f.write(load + "\n")


def ask(before, after, view, out):
    """Stands in line at the card for one turn."""
    env = {k: v for k, v in os.environ.items() if k != "URGENT" or view == "million"}
    return subprocess.Popen(["tools/card.sh", "measure", sys.executable, "tools/budget.py", "--turn", before, after, view, out], env=env)


def read(text, view):
    """Milliseconds of a view, and of each of its passes if they are known, out of a times.txt."""
    for line in text.splitlines():
        field = line.split("\t")
        if field[0] == view:
            passes = [p.rsplit("=", 1) for p in field[9].split(", ") if "=" in p] if len(field) > 9 else []
            return float(field[2]), {name: int(us) / 1000 for name, us in passes}
    raise KeyError(view)


def row(view, level, before, after):
    """A line of the table, and whether AFTER keeps to the limit in every round."""
    limit = LIMITS[level]
    mean = {name: statistics.mean(p.get(name, 0) for _, p in after) for name in after[0][1]}
    dear = sorted(mean.items(), key=lambda p: -p[1])[:NAMED]
    worst = max(t for t, _ in after)
    fits = worst <= limit
    cells = [view, level.capitalize(), f"{limit:.0f}", " ".join(f"{t:.2f}" for t, _ in before), " ".join(f"{t:.2f}" for t, _ in after),
             "yes" if fits else f"**no, +{worst - limit:.1f}**", ", ".join(f"{name} {t:.2f}" for name, t in dear) or "–"]
    return "| " + " | ".join(cells) + " |", fits


def main(args):
    if args[:1] == ["--turn"]:
        return turn(*args[1:])
    if len(args) < 2 or args[0].startswith("-"):
        sys.exit(__doc__)
    before, after = (str(Path(p).resolve()) for p in args[:2])
    os.chdir(Path(__file__).resolve().parent.parent)
    views = args[2:] or VIEWS
    rounds = int(os.environ.get("PAIRS", "2"))
    for name in ("DISPLAY", "WAYLAND_DISPLAY"):
        os.environ.pop(name, None)
    subprocess.run([after, "views", "--grow", *views], check=True)
    with tempfile.TemporaryDirectory() as work:
        # All ask at once, in the order of the rounds: others get their turn between two views.
        turns = [(v, f"{work}/{r}/{v}") for r in range(rounds) for v in views]
        for _ in range(3):
            waiting = [(t, ask(before, after, *t)) for t in turns]
            codes = [(t, w.wait()) for t, w in waiting]
            if any(code not in (0, FULL) for _, code in codes):
                sys.exit("a measurement failed, see above")
            turns = [t for t, code in codes if code == FULL]
        if turns:
            sys.exit("the card's memory was full three times, see above")
        loads = [float(x) for p in Path(work).glob("*/*/load") for x in p.read_text().split()]
        print("| View | Level | Limit, ms | Before | After | Fits | Dearest passes after |\n|---|---|---|---|---|---|---|")
        good = True
        for v in views:
            for level in LIMITS:
                got = [[read(Path(work, str(r), v, w, level, "times.txt").read_text(), v) for r in range(rounds)] for w in ("before", "after")]
                line, fits = row(v, level, *got)
                good = good and fits
                print(line)
        print(f"\nLoad {min(loads):.0f} to {max(loads):.0f}, {rounds} rounds.")
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

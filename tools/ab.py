#!/usr/bin/env python3
"""tools/ab.py VIEW[,VIEW...] PROGRAM PROGRAM... [--rounds 2] [--level best[,high...]] [--film] [--out DIR]
Compares programs by the reference views of docs/views.md: all of them in turn, round after round, alone on the card. Prints a table
for the text of a pull request: what each round took, and which passes differ between the first program and each other one.
Use it instead of a script of your own. A script has the card from its start to its end; here each program loads and builds while
others draw, and has the card for a second or two for each view. Programs built before January 2027 cannot do that, but work too.
What the desktop or another program disturbed, or what had too little of the card's memory, never counts and is measured again, five times at
most. If that did not help, the round is left out and the rest goes on. Several views in one call cost little more than one, for a program
loads its town only once. --film counts the restless points too. --out DIR keeps the pictures of the last round. Each measurement is told when
it is there, and if this is ended before the last one, the table of the rounds that are complete comes out all the same.
REPLACE=NAME ends the comparison that this checkout started with that name before, with its table so far and the exit code 76."""
import argparse
import os
import shutil
import signal
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from threading import Event
from typing import NamedTuple

from budget import LIMITS, MARGIN, Held, Lost, Reading, asks, behind, other_towns, read, take

HERE = Path(__file__).resolve().parent


def starts(views, beside, large):
    """The views that go into one start each: the large town alone, for after another town a few small things are different."""
    if not beside:
        return [[v] for v in views]
    small = [v for v in views if v not in large]
    return ([small] if small else []) + [[v] for v in views if v in large]


def difference(a, b):
    """What may be said about two programs. The same one varies from round to round, and a smaller difference than that says nothing."""
    if len(a) < 2:
        return "one round shows none"
    more, varies = min(b) - min(a), max(max(a) - min(a), max(b) - min(b))
    if abs(more) <= varies:
        return f"no difference shown (varies by {varies:.2f})"
    return f"{more:+.2f} ({more / min(a) * 100:+.1f} %)"


class Round(NamedTuple):
    """A reading, and the percent of the card that others used beside it."""
    reading: Reading
    others: str


def table(view, level, names, rounds):
    """The lines for one view. `rounds` has the readings of each program. Whatever goes wrong makes times longer, so the fastest round counts."""
    others, rounds = {n: [r.others for r in rounds[n]] for n in names}, {n: [r.reading for r in rounds[n]] for n in names}
    limit = LIMITS.get(level)
    under = f"Under {limit:.0f} ms by {MARGIN:.0%}" if limit else "Limit"
    out = [f"**{view}**, {level.capitalize()}", "", f"| Program | Card, ms, each round | Fastest | Against the first | {under} | Worst frame | Memory, MB | Restless | Others on the card, % |",
           "|---|---|---|---|---|---|---|---|---|"]
    fastest = {n: min(r.ms for r in rounds[n]) for n in names}
    first = names[0]
    for n in names:
        got = rounds[n]
        against = "–" if n == first else difference([r.ms for r in rounds[first]], [r.ms for r in got])
        fits = "–" if not limit else "yes" if max(r.ms for r in got) <= limit * (1 - MARGIN) else "**no**"
        out.append(f"| {n} | {' '.join(f'{r.ms:.2f}' for r in got)} | {fastest[n]:.2f} | {against} | {fits} | {max(r.worst for r in got):.2f} | {got[-1].memory} | {got[-1].restless} | {' '.join(others[n])} |")
    spread = max(max(r.ms for r in rounds[n]) - min(r.ms for r in rounds[n]) for n in names)
    out += ["", f"The same program differs by up to {spread:.2f} ms between rounds." if len(rounds[first]) > 1 else "One round only."]
    passes = {n: min(rounds[n], key=lambda r: r.ms).passes for n in names}
    for n in names[1:]:
        if passes[n] and passes[first]:
            both = {k: (passes[first].get(k, 0), passes[n].get(k, 0)) for k in [*passes[first], *passes[n]]}
            moved = [f"{k} {a:.2f} → {b:.2f}" for k, (a, b) in both.items() if abs(a - b) >= 0.05]
            out.append(f"Passes of {n}, ms: " + (", ".join(moved) or "none differs by 0.05 or more") + ".")
    return out


def names_of(programs):
    """A short name for each program: the file, or the folder too if the files are called the same."""
    short = [Path(p).name for p in programs]
    if len(set(short)) < len(short):
        short = ["/".join(Path(p).resolve().parts[-2:]) for p in programs]
    return [f"{n} ({i + 1})" if short.count(n) > 1 else n for i, n in enumerate(short)]


def main():
    ask = argparse.ArgumentParser(usage=__doc__)
    ask.add_argument("views")
    ask.add_argument("programs", nargs="+")
    ask.add_argument("--rounds", type=int, default=2)
    ask.add_argument("--level", default="best")
    ask.add_argument("--film", action="store_true")
    ask.add_argument("--out")
    a = ask.parse_args()
    os.chdir(HERE.parent)
    known = {line.split()[0]: line.split()[1] for line in Path("assets/views.txt").read_text().splitlines() if line.strip() and not line.startswith("#")}
    views = a.views.split(",")
    for v in views:
        if v not in known:
            sys.exit(f"there is no view {v}; there are {' '.join(known)}")
    large = [v for v in views if known[v] == "million"]
    for states in other_towns({n: p for n, p in zip(names_of(a.programs), a.programs)}, [known[v] for v in views]).values():
        sys.exit(f"These programs show different towns ({states}), so their times cannot be compared. Merge origin/main into the older one and "
                 "build it again, or take both sides from before the change: see docs/views.md, \"Reading the numbers\".")
    # A copy, for it may be built anew while this waits, and then the rounds would be of two different programs.
    work = Path(tempfile.mkdtemp(prefix="ab.", dir="/var/tmp"))
    try:
        names = names_of(a.programs)
        programs = [str(shutil.copy2(p, work / f"program{i}")) for i, p in enumerate(a.programs)]
        for p in programs:
            if asks(p):
                subprocess.run([p, "views", "--grow", *views], check=True)
                break
        # By view and level, program and round.
        got = {(v, level): {n: {} for n in names} for v in views for level in a.level.split(",")}
        lost = []

        def tables():
            """A table of each view, with the rounds that every program has."""
            for (v, level), rounds in got.items():
                whole = sorted(set.intersection(*(set(r) for r in rounds.values())))
                if whole:
                    print("\n".join(table(v, level, names, {n: [r[i] for i in whole] for n, r in rounds.items()})) + "\n", flush=True)

        def measured(standing, r, level, n, p, some):
            to = work / str(r) / n.replace("/", "-") / level / some[0]
            try:
                went = take(p, to, level, some, ["--film"] if a.film else [], standing, together)
            except Lost as why:
                lost.append(f"round {r + 1}, {n}: {why}")
                print(lost[-1], file=sys.stderr, flush=True)
                return
            for v in some:
                one = got[v, level][n][r] = Round(read((to / "times.txt").read_text(), v), went.others)
                print(f"round {r + 1} of {a.rounds}, {v} {level}, {n}: {one.reading.ms:.2f} ms, others used {one.others} % of the card", file=sys.stderr, flush=True)

        def ended(code, *_):
            """What is there counts. Whatever still waits or runs for this goes with it."""
            tables()
            print("This ended before all rounds were done.", flush=True)
            subprocess.run(["tools/card.sh", "drop", str(work)], capture_output=True, check=False)
            subprocess.run(["pkill", "-TERM", "-P", str(os.getpid())], check=False)
            shutil.rmtree(work, ignore_errors=True)
            os._exit(code)

        for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            signal.signal(s, lambda which, _: ended(128 + which))
        if "REPLACE" in os.environ:
            signal.signal(signal.SIGUSR1, lambda *_: (print(f"ab.py: REPLACED by a newer comparison with REPLACE={name}", flush=True), ended(76)))
            subprocess.run(["tools/replace.sh", str(os.getpid())], check=True)
            # It is for all of this, not for one of its programs.
            name = os.environ.pop("REPLACE")
        # One place in the line for all programs, so that they come within seconds of each other. After two minutes others get their turn,
        # but not between two programs. An older program would hold up everybody from there, and who is urgent goes by another line. So
        # in both cases all starts stand in line at once: one after the other, each would wait for a whole round of the queue.
        beside = all(asks(p) for p in programs)
        together = beside and not ("URGENT" in os.environ and views == large)
        turns = [[(r, level, n, p, some) for n, p in zip(names, programs)] for r in range(a.rounds) for level in a.level.split(",") for some in starts(views, beside, large)]
        held = Held()
        with ThreadPoolExecutor(len(turns) * len(names)) as waiting:
            try:
                asked = []
                for turn in turns:
                    if together:
                        held.keep()
                    for start in turn:
                        standing = Event()
                        asked.append(waiting.submit(measured, standing, *start))
                        standing.wait(60)  # they stand in line in this order
                    if together:
                        held.may_go()
                    for one in asked:
                        if one.done():
                            one.result()  # what has failed ends the rest as well
                for one in asked:
                    one.result()
            except SystemExit as why:
                print(why, file=sys.stderr, flush=True)
                ended(1)
            finally:
                held.may_go(0)
        tables()
        behind(dict(zip(names, programs)))
        for one in lost:
            print(f"Left out: {one}.\n")
        if a.out:
            for to in work.glob(f"{a.rounds - 1}/*/*/*"):
                shutil.copytree(to, Path(a.out, *to.parts[-3:-1]), dirs_exist_ok=True)
    finally:
        shutil.rmtree(work)
    return 1 if lost else 0


if __name__ == "__main__":
    sys.exit(main())

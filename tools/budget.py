#!/usr/bin/env python3
"""budget.py BEFORE AFTER [VIEW...]   Does a picture keep to the time that docs/realism.md gives each level?

Takes million, night, towers and pavement (or the views named) at Best, High and Middle with two programs, PAIRS=2 times, and prints the
table for docs/views.md. Exit code 1: a line of AFTER is not 3 % under its limit in every round, or a measurement was disturbed each time. Both programs must know `millionfold views`; what each pass takes is told
by those from January 2027 on. A last line, which has no limit, is `million` at High with all points of the picture drawn in each frame
(AFTER alone, `--sharp 100`): High and Middle draw fewer, and the passes themselves shall go on getting cheaper. URGENT=1 lets `million` go before others at the card.
`-` as BEFORE measures AFTER alone. KEEP=DIR keeps all that was measured.
Without a card, or beside another program on it, the figures say nothing.
"""
import os
import re
import statistics
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from threading import Event
from typing import NamedTuple

LIMITS = {"best": 16.0, "high": 11.0, "middle": 7.0}
MARGIN = 0.03  # a line fits when it is so much under its limit, not just at it
VIEWS = ["million", "night", "towers", "pavement"]
NAMED = 4  # so many passes, the dearest first
GATE = os.environ.get("CARD", "/tmp/millionfold-gpu")  # where the locks of card.sh are
FULL = 75  # from card.sh: the card's memory was nearly full, the times do not count
TRIES = 5  # so often a measurement is made until nothing disturbed it


class Reading(NamedTuple):
    """A line of a times.txt: milliseconds of the middle frame and the worst, megabytes, restless points, and milliseconds of each pass if known."""
    ms: float
    worst: float
    memory: int
    restless: str
    passes: dict


class Taken(NamedTuple):
    """How a measurement went: the load of the computer, and the percent of the card that others used meanwhile, mostly the desktop ("?" if the driver did not say)."""
    load: float
    others: str


class Held:
    """The line of those that get ready beside others, kept for a comparison, so that its programs come one right after the other: the
    next one loads while the one before waits for the card. Others get their turn when two minutes are over, at the next moment in which
    that separates nothing."""
    run, since = None, 0.0

    def keep(self):
        if not self.run:
            self.run = subprocess.Popen(["tools/card.sh", "hold"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
            if self.run.stdout.readline() != "yours\n":
                sys.exit("card.sh did not give us the line")
            self.since = time.monotonic()

    def may_go(self, after=120.0):
        """Waits until all programs that stand in this line have loaded, for then the next ones may."""
        if self.run:
            subprocess.run(["flock", GATE + ".held", "true"], check=True)
        if self.run and time.monotonic() - self.since >= after:
            self.run.stdin.close()
            self.run.wait()
            self.run = None


def asks(program):
    """Whether a program asks for the card by itself, and so gets ready beside others."""
    return b"CARD_TURN_VIEWS" in Path(program).read_bytes()


def other_towns(programs, towns):
    """Of these towns, those of which the programs, by name and path, do not all show the same state; each with the state in every program."""
    found = {}
    for town in sorted(set(towns)):
        states = {n: b" ".join(sorted(set(re.findall(rb"\b%s-\d+\b" % town.encode(), Path(p).read_bytes())))).decode() for n, p in programs.items()}
        # A program from before the towns had numbers says nothing.
        if len({s for s in states.values() if s}) > 1:
            found[town] = ", ".join(f"{n} {s or '?'}" for n, s in states.items())
    return found


def behind(programs):
    """Says of which of these, by name and path, the branch has gone on since, for a pull request is judged by its newest state."""
    told = subprocess.run(["tools/built.sh", *programs.values()], capture_output=True, text=True, check=False).stdout
    for line in told.splitlines():
        since, commit, branch, path = line.split(" ", 3)
        for name in (n for n, p in programs.items() if p == path):
            print(f"{name} is not the newest: {commit} of {branch}, which has {since} more of its own commits that change the game.\n")


def start(*command, env):
    """Starts card.sh, and waits until it stands in line: whoever starts two at once, or after a short while, does not know which is first."""
    run = subprocess.Popen(["tools/card.sh", *command], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env)
    note = Path(GATE + f".who/{run.pid}")
    while run.poll() is None and not (note.exists() and note.stat().st_size):
        time.sleep(0.02)
    time.sleep(0.1)  # from the note to the lock
    return run


class Lost(Exception):
    """A measurement that could not be made undisturbed."""


def take(program, out, level, views, more=(), standing=None, held=False):
    """One program at one level, called directly, so that it asks for the card by itself if it can. What was disturbed, or had too little of the
    card's memory, never counts: it is measured again, and after TRIES this raises Lost. `standing` is an event for the moment when it stands
    in line."""
    out.mkdir(parents=True, exist_ok=True)
    env = {k: v for k, v in os.environ.items() if k != "URGENT" or "million" in views}
    if held:
        env["CARD_LINE"] = "held"
    for left in range(TRIES, 0, -1):
        run = start("measure", program, "views", out, *views, "--level", level, "--hidden", *more, env=env)
        if standing:
            standing.set()
        _, wrong = run.communicate()
        said = re.findall(r"card.sh: (DISTURBED, )?others used up to (\d+) %", wrong) or [("", "?")]
        disturbed = bool(said[-1][0])
        if run.returncode == 0 and not disturbed:
            return Taken(float(Path("/proc/loadavg").read_text().split()[0]), said[-1][1])
        if run.returncode not in (0, FULL):
            break
        why = "others used the card" if disturbed else "the card's memory was nearly full"
        name = f"{Path(program).name} {' '.join(views)} {level}"
        if left == 1:
            raise Lost(f"{name}: {why} each of {TRIES} times, so there is no time of it")
        print(f"{name}: {why}, so it is measured again", file=sys.stderr, flush=True)
        # Its times are added to the file, and the last ones would be read anyway.
        (out / "times.txt").unlink(missing_ok=True)
    # Told at once, for the others may wait at the card for a long time yet.
    print(f"{program} {' '.join(views)} {level}: exit code {run.returncode}\n{wrong.strip()}", file=sys.stderr, flush=True)
    sys.exit("a measurement failed, see above")


def read(text, view):
    """The reading of a view out of a times.txt."""
    for line in text.splitlines():
        field = line.split("\t")
        if field[0] == view:
            passes = [p.rsplit("=", 1) for p in field[9].split(", ") if "=" in p] if len(field) > 9 else []
            return Reading(float(field[2]), float(field[3]), int(field[5]), field[7] if len(field) > 7 else "–", {name: int(us) / 1000 for name, us in passes})
    raise KeyError(view)


def row(view, level, before, after):
    """A line of the table, and whether AFTER is far enough under the limit in every round."""
    limit = LIMITS[level]
    mean = {name: statistics.mean(r.passes.get(name, 0) for r in after) for name in after[0].passes}
    dear = sorted(mean.items(), key=lambda p: -p[1])[:NAMED]
    worst = max(r.ms for r in after)
    fits = worst <= limit * (1 - MARGIN)
    answer = "yes" if fits else f"**no, +{worst - limit:.1f}**" if worst > limit else "**no margin**"
    cells = [view, level.capitalize(), f"{limit:.0f}", " ".join(f"{r.ms:.2f}" for r in before) or "–", " ".join(f"{r.ms:.2f}" for r in after),
             answer, ", ".join(f"{name} {t:.2f}" for name, t in dear) or "–"]
    return "| " + " | ".join(cells) + " |", fits


def main(args):
    if len(args) < 2 or args[0].startswith("-") and args[0] != "-":
        sys.exit(__doc__)
    programs = {which: str(Path(p).resolve()) for which, p in zip(("before", "after"), args) if p != "-"}
    os.chdir(Path(__file__).resolve().parent.parent)
    views = args[2:] or VIEWS
    rounds = int(os.environ.get("PAIRS", "2"))
    for name in ("DISPLAY", "WAYLAND_DISPLAY"):
        os.environ.pop(name, None)
    subprocess.run([programs["after"], "views", "--grow", *views], check=True)
    # One start for each town: loading it takes longer than the pictures.
    towns = [part for part in ([v for v in views if v == "million"], [v for v in views if v != "million"]) if part]
    pairs = [(r, town, level) for r in range(rounds) for town in towns for level in LIMITS]
    beside = all(asks(p) for p in programs.values())
    with tempfile.TemporaryDirectory() as work, ThreadPoolExecutor(64) as line:
        work = os.environ.get("KEEP") or work

        def one(pair, which, **how):
            r, town, level = pair
            return take(programs[which], Path(work, str(r), which, level, town[0]), level, town, **how)

        def stand(pair, **how):
            """Both programs stand in line, in this order."""
            asked = []
            for which in programs:
                standing = Event()
                asked.append(line.submit(one, pair, which, standing=standing, **how))
                standing.wait(60)
            return asked

        def in_one_line(those):
            held, asked = Held(), []
            try:
                for pair in those:
                    held.keep()
                    asked += stand(pair, held=True)
                    held.may_go()
            finally:
                held.may_go(0)
            return asked

        # Who is urgent, or has the card from its start to its end, has other lines: all stand there at once, in this order.
        alone = [p for p in pairs if not beside or ("URGENT" in os.environ and p[1] == ["million"])]
        asked = [a for pair in alone for a in stand(pair)]
        rest = line.submit(in_one_line, [p for p in pairs if p not in alone])
        # High and Middle draw fewer points than are shown. This shows whether the passes themselves get cheaper.
        full = [Path(work, str(r), "all") for r in range(rounds if "million" in views else 0)]
        loads, lost = [], []
        for run in asked + rest.result() + [line.submit(take, programs["after"], out, "high", ["million"], ("--sharp", "100")) for out in full]:
            try:
                loads.append(run.result().load)
            except Lost as why:
                lost.append(str(why))

        def found(out, view):
            """What was measured; nothing, if it was disturbed each time."""
            return read((out / "times.txt").read_text(), view) if (out / "times.txt").exists() else None

        print("| View | Level | Limit, ms | Before | After | Fits | Dearest passes after |\n|---|---|---|---|---|---|---|")
        good = True
        for v in views:
            first = next(t[0] for t in towns if v in t)
            for level in LIMITS:
                got = [[g for r in range(rounds) if (g := found(Path(work, str(r), w, level, first), v))] if w in programs else [] for w in ("before", "after")]
                line, fits = row(v, level, *got) if all(got[-len(programs):]) else (f"| {v} | {level.capitalize()} | {LIMITS[level]:.0f} | | | **not measured** | |", False)
                good = good and fits
                print(line)
        if whole := [g for out in full if (g := found(out, "million"))]:
            dear = sorted(whole[-1].passes.items(), key=lambda p: -p[1])[:NAMED]
            print(f"| million | High, 100 % | – | | {' '.join(f'{r.ms:.2f}' for r in whole)} | | {', '.join(f'{n} {t:.2f}' for n, t in dear) or '–'} |")
        print(f"\nLoad {min(loads, default=0):.0f} to {max(loads, default=0):.0f}, {rounds} rounds.")
        for why in lost:
            print(f"Left out: {why}.")
        for states in other_towns(programs, ["velmouth", "million"]).values():
            print(f"The two show different towns ({states}): each says whether it keeps the limits, and their difference says nothing.")
        behind(programs)
    return 0 if good and not lost else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

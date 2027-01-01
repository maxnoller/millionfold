#!/usr/bin/env python3
"""budget.py BEFORE AFTER [VIEW...]   Does a picture keep to the time that docs/realism.md gives each level?

Takes million, night, towers and pavement (or the views named) at Best, High, Middle and Low with two programs, PAIRS=2 times, and prints
the table for docs/views.md. Exit code 1: a line of AFTER is not 3 % under its limit in every round; Low has none. Both programs must
know `millionfold views`; what each pass takes is told by those from January 2027 on. URGENT=1 lets `million` go before others at the
card. KEEP=DIR keeps all that was measured. Whatever else uses the card meanwhile, the desktop above all, makes the times longer: a view
beside more than 10 % is measured again, three times at most, and the quietest counts. Without a card the figures say nothing.
"""
import os
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LIMITS = {"best": 16.0, "high": 11.0, "middle": 7.0, "low": float("inf")}
MARGIN = 0.03  # a line fits when it is so much under its limit, not just at it
VIEWS = ["million", "night", "towers", "pavement"]
NAMED = 4  # so many passes, the dearest first
FULL = 75  # from card.sh: the card's memory was nearly full, the times do not count
QUIET = 10  # percent of the card that others may use meanwhile
TRIES = 3


class Others:
    """What every program uses of the card, once a second."""

    def __init__(self):
        self.seen = []
        threading.Thread(target=self.watch, daemon=True).start()

    def watch(self):
        told = subprocess.Popen(["nvidia-smi", "pmon", "-d", "1", "-s", "u"], stdout=subprocess.PIPE, text=True)
        for line in told.stdout:
            word = line.split()
            if word[0] == "#" or not word[3].isdigit():
                continue
            try:
                command = Path("/proc", word[1], "cmdline").read_text()
            except OSError:
                command = ""
            self.seen.append((time.time(), command, int(word[3])))

    def share(self, folder, end):
        """The most in one second while a picture was measured that was written at `end`, without the program that writes to `folder`."""
        seconds = {}
        for at, command, percent in self.seen:
            if end - 4 <= at <= end + 1 and str(folder) not in command:
                seconds[int(at)] = seconds.get(int(at), 0) + percent
        return max(seconds.values(), default=0)


def take(program, out, level, views, others):
    """One program at one level, called directly, so that it asks for the card by itself if it can. Answers for each view the folder
    of the start that was disturbed least and what others used of the card then, and the load of the computer."""
    env = {k: v for k, v in os.environ.items() if k != "URGENT" or "million" in views}
    best = {}
    for k in range(TRIES):
        to = out / str(k)
        to.mkdir(parents=True, exist_ok=True)
        told = subprocess.run(["tools/card.sh", "measure", program, "views", to, *views, "--level", level, "--hidden"],
                              capture_output=True, text=True, env=env)
        if told.returncode == 0:
            time.sleep(1.5)  # until the last second is told
            for v in views:
                share = others.share(to, (to / f"{v}.png").stat().st_mtime)
                if v not in best or share < best[v][1]:
                    best[v] = (to, share)
            if all(share <= QUIET for _, share in best.values()):
                break
        elif told.returncode != FULL:
            # Told at once, for the others may wait at the card for a long time yet.
            print(f"{program} {' '.join(views)} {level}: exit code {told.returncode}\n{told.stderr.strip()}", file=sys.stderr, flush=True)
            sys.exit("a measurement failed, see above")
    if not best:
        sys.exit(f"the card's memory was full {TRIES} times, {level}")
    return best, float(Path("/proc/loadavg").read_text().split()[0])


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
    cells = [view, level.capitalize(), f"{limit:.0f}" if limit < 1000 else "–", " ".join(f"{t:.2f}" for t, _ in before), " ".join(f"{t:.2f}" for t, _ in after),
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
    others = Others()
    with tempfile.TemporaryDirectory() as work, ThreadPoolExecutor(64) as line:
        work = Path(os.environ.get("KEEP") or work)
        asked = {}
        for r in range(rounds):
            for town in towns:
                for level in LIMITS:
                    for which, program in programs.items():
                        asked[r, which, level, town[0]] = line.submit(take, program, work / str(r) / which / level / town[0], level, town, others)
                        time.sleep(0.05)  # they stand in line in this order
        got_all = {k: a.result() for k, a in asked.items()}
        loads = [load for _, load in got_all.values()]
        shares = [share for best, _ in got_all.values() for _, share in best.values()]

        def found(r, which, level, view):
            first = next(t[0] for t in towns if view in t)
            return read((got_all[r, which, level, first][0][view][0] / "times.txt").read_text(), view)

        print("| View | Level | Limit, ms | Before | After | Fits | Dearest passes after |\n|---|---|---|---|---|---|---|")
        good = True
        for v in views:
            for level in LIMITS:
                got = [[found(r, w, level, v) for r in range(rounds)] for w in programs]
                line, fits = row(v, level, *got)
                good = good and fits
                print(line)
        print(f"\nLoad {min(loads):.0f} to {max(loads):.0f}, {rounds} rounds, others used at most {max(shares)} % of the card.")
        if max(shares) > QUIET:
            loud = [f"{' '.join(map(str, k))} {v} {share} %" for k, (best, _) in got_all.items() for v, (_, share) in best.items() if share > QUIET]
            print(f"Do not count, for the card was not quiet: {'; '.join(loud)}")
            good = False
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

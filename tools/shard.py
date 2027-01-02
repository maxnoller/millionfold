#!/usr/bin/env python3
"""Shares the tests among several machines.
usage: tools/shard.py plan [BASE]              what CI has to run, as lines for its output: parts, for example [1,2], and files
       tools/shard.py build [BASE]             whether the game is to be built, packed and started, and whether on a second
                                               system too. Needs no compiler
       tools/shard.py PART PARTS [FILE...]     runs one part of these test files, or of all
       tools/shard.py times [RUN]              writes tools/test-times.txt anew, from the last complete run on main or from this one
With BASE, a commit, the plan holds the tests which the changes since then can reach, as the compiler sees it, and those that
read the sources as text. Whatever else has changed (assets, mods, the package, CI itself) brings all tests, and so does no BASE;
texts and the tools for people bring none. `own` in the plan are the files with tests that the changes touch themselves.
The files are dealt out by the seconds in tools/test-times.txt and by how many tests they hold. Both decide how many machines there
are and who runs what, never whether a test runs: each machine counts that all of its tests were run. When the tests have become much
faster or slower, `times` brings new ones. What a machine spends its time on stands in docs/tests.md."""
import json, os, re, statistics, subprocess, sys, tempfile, time
from collections import defaultdict
from pathlib import Path

os.chdir(Path(__file__).resolve().parent.parent)
# Texts, and tools for people: neither a test nor the packed game changes with them.
APART = r"(.*\.md|docs/pictures/.*|LICENSE.*|\.gitignore|\.github/(?!workflows/ci\.|actions/).*|tools/(?!package\.sh|smoke\.sh|shard\.py).*)"
# The packing has no tests but the build itself, and the game does not hold the tests.
NO_TEST = re.compile(rf"{APART}|tools/(package|smoke)\.sh")
NO_BUILD = re.compile(rf"{APART}|tools/shard\.py|src/\w+_tests\.blood")
# What decides whether the packed game starts on another system: the packing, the package with its libraries and the version of Blood,
# CI itself, and the sources that call the system (see `calls_system`). Everything else starts there as it does here.
STARTS = re.compile(r"tools/(package|smoke)\.sh|package\.(blood|lock)|\.github/(workflows/ci\.yml|actions/.*)")

# Blood puts at most so many tests into one program, and compiles the whole game for each of these programs. In seconds on a machine
# of GitHub: that, and how many of the seconds in tools/test-times.txt pass in one, for it runs several tests at a time.
PROGRAM, COMPILING, AT_ONCE = 512, 55, 3.3
# One machine does everything when it answers in this time; it is about what building, packing and starting the game takes beside it.
PATIENCE = 240
# The limit for one test, in seconds alone on one thread. Beside others a test takes up to 2.3 times as long, so whoever takes more than
# ASKED there is run again alone, and only that counts. The machines of GitHub differ by half, so 5 s on a slow one are 3.3 s on a fast
# one: a test of 3 s never fails by chance. Only the files in $OWN are looked at, those that a pull request changes itself, or the test
# of somebody else stops it on a slow machine. The exceptions stand in LONG with their reasons.
LIMIT, ASKED, LONG = 5, 8, Path("tools/long-tests.txt")


# Each copy of a city is more than 75 megabytes of fresh pages. Large pages, and freed memory that is kept for the next copy, save a sixth
# of all tests, but only together (docs/tests.md). The tests run as well without it.
MEMORY = "glibc.malloc.hugetlb=1:glibc.malloc.mmap_threshold=1073741824:glibc.malloc.trim_threshold=4294967296:glibc.malloc.top_pad=67108864"

# A line of the compiler's list of the slowest tests.
SLOW = r"^\s*(\d+) ms\s+(.*?)\s*$"


def out(*command):
    return subprocess.run(command, check=True, capture_output=True, text=True).stdout


def blood(*options):
    """The answer of the compiler, once more if its cold store could not be read. A test that has run is never repeated."""
    for _ in range(4):
        with tempfile.TemporaryFile("w+") as log:
            code = subprocess.run(["blood", "test", *options], stdout=log, stderr=subprocess.STDOUT, env={"GLIBC_TUNABLES": MEMORY} | os.environ).returncode
            log.seek(0)
            text = log.read()
        if code == 0 or "compiler store could not be read" not in text or re.search(r"executed=[1-9]", text):
            break
        time.sleep(3)
    return code, text


def listed(files):
    code, text = blood("--all-reaching", *files, "--list", "--json")
    for line in text.splitlines():
        if line.startswith("{") and '"choices"' in line:
            return {c["name"]: c["path"] for c in json.loads(line)["choices"]}
    sys.exit(f"the compiler does not list the tests (exit {code}):\n{text[-4000:]}")


def reached(changes, every):
    """The test files that these changes can reach, or all of them where that is not certain."""
    sources = []
    for state, path in changes:
        if NO_TEST.fullmatch(path):
            continue
        if not re.fullmatch(r"src/\w+\.blood", path) or state == "D":
            print(f"all tests, because of {path}", file=sys.stderr)
            return every
        sources.append(path)
    if not sources:
        return []
    readers = [f for f in every if '"src/' in Path(f).read_text(encoding="utf-8")]
    found = set(listed(sources).values()) | set(readers)
    print(f"{len(sources)} changed sources reach {len(found)} of {len(every)} test files", file=sys.stderr)
    return [f for f in every if f in found]


def times(run):
    """Reads what each test file took from the logs of a complete run."""
    def jobs(number):
        return json.loads(out("gh", "api", f"repos/{{owner}}/{{repo}}/actions/runs/{number}/jobs?per_page=100"))["jobs"]
    if not run:
        # Most runs of hourly.yml only looked whether one was due.
        runs = json.loads(out("gh", "run", "list", "--workflow", "hourly.yml", "--branch", "main", "--limit", "60", "--json", "databaseId"))
        run = next((r["databaseId"] for r in runs if any(j["name"] == "all / CI passed" and j["conclusion"] == "success" for j in jobs(r["databaseId"]))), None)
        if not run:
            sys.exit("no complete run that was green among the last ones")
    took = {}
    for job in jobs(run):
        if re.search(r"Tests \d+$", job["name"]):
            if job["conclusion"] != "success":
                sys.exit(f"{job['name']} of run {run} was not green, so its times are missing")
            log = out("gh", "api", "--allow-escape-sequences", f"repos/{{owner}}/{{repo}}/actions/jobs/{job['id']}/logs")
            took |= {path: float(s) for s, path in re.findall(r"took ([\d.]+) s (src/\S+)", log)}
    if not took:
        sys.exit(f"run {run} has no times")
    path = Path("tools/test-times.txt")
    before = sum(float(line.split()[0]) for line in open(path))
    path.write_text("".join(f"{s} {f}\n" for f, s in sorted(took.items())))
    print(f"run {run}: {sum(took.values()):.0f} s in {len(took)} files, {before:.0f} s before. Only from a run of all tests!")


def changed(base):
    return [line.split("\t") for line in out("git", "diff", "--name-status", "--no-renames", base, "HEAD").splitlines()]


def calls_system(state, path):
    """Whether this source binds functions of the system: the window, OpenGL, sound, gamepads. Of one that is gone nobody can say."""
    return path.startswith("src/") and path.endswith(".blood") and (state == "D" or "extern service" in Path(path).read_text(encoding="utf-8"))


def long_ones():
    """The tests that may take longer, by name."""
    return [line.split("  # ")[0].strip() for line in LONG.read_text(encoding="utf-8").splitlines() if line and not line.startswith("#")]


def too_long(each):
    """Which of these tests, given with their milliseconds beside others, take longer than one test may."""
    allowed = set(long_ones())
    asked = [name for ms, name in each if int(ms) > ASKED * 1000 and name not in allowed]
    if not asked:
        return []
    print(f"alone once more, for they took more than {ASKED} s beside others:", *asked, sep="\n  ", flush=True)
    os.environ |= {"BLOOD_JOBS": "1", "BLOOD_THREADS": "1", "BLOOD_NO_VERDICT_CACHE": "1"}
    code, text = blood("--release", "--timeout", "600", "--slowest", "100000", *asked)
    alone = {name: int(ms) / 1000 for ms, name in re.findall(SLOW, text, re.M)}
    if code or any(name not in alone for name in asked):
        sys.exit(f"they passed beside others and not alone (exit {code}):\n{text[-4000:]}")
    for name in asked:
        print(f"{alone[name]:7.1f} s  {name}")
    return [name for name in asked if alone[name] > LIMIT]


def cost(own, took, listed):
    """What the files with tests that a pull request changes itself cost here and on main, for whoever writes and reads it. It stops nobody.
    Both count the seconds of each test beside the others; those on main stand in tools/test-times.txt and come from another machine, so
    they are set right by how long the other files take here."""
    mine = [f for f in took if f in own]
    if not mine:
        return
    others = [took[f] / listed[f] for f in took if f not in own and listed.get(f, 0) >= 2]
    pace = statistics.median(others) if len(others) >= 10 else 1
    was = {f: listed.get(f, 0) * pace for f in mine}
    say = f"these tests: {sum(took[f] for f in mine):.1f} s, on main {sum(was.values()):.1f} s"
    each = [f"{f}: {took[f]:.1f} s, " + (f"on main {was[f]:.1f} s" if f in listed else "new") for f in sorted(mine, key=lambda f: was[f] - took[f])]
    rough = "" if len(others) >= 10 else " (too few others run here to tell how fast this machine is)"
    print(say + rough, *each, sep="\n  ")
    if "GITHUB_ACTIONS" in os.environ:
        print(f"::notice title=What the changed tests cost::{say}{rough}")


def duration(seconds, tests):
    return seconds / AT_ONCE + COMPILING * -(-tests // PROGRAM)


def dealt(files, seconds, tests, parts):
    """The files of each machine. The longest first, each to whoever has least, but no program more than all of them need together."""
    most = PROGRAM * max(1, -(-sum(tests[f] for f in files) // (parts * PROGRAM)))
    piles = [[1, 0, []] for _ in range(parts)]
    # One second for a file that is new.
    for f in sorted(files, key=lambda f: (-seconds.get(f, 1), f)):
        room = [p for p in piles if p[1] + tests[f] <= most] or piles
        pile = min(room, key=lambda p: p[0])
        pile[0] += seconds.get(f, 1)
        pile[1] += tests[f]
        pile[2].append(f)
    return [sorted(p[2]) for p in piles]


def main():
    if sys.argv[1:2] == ["times"]:
        return times(sys.argv[2] if len(sys.argv) > 2 else None)
    if sys.argv[1:2] == ["build"]:
        # A text that is gone may be missing in the package.
        everything, changes = len(sys.argv) < 3, changed(sys.argv[2]) if len(sys.argv) > 2 else []
        build = everything or any(state == "D" or not NO_BUILD.fullmatch(path) for state, path in changes)
        elsewhere = everything or build and any(STARTS.fullmatch(path) or calls_system(state, path) for state, path in changes)
        print(f"build={str(build).lower()}", f"elsewhere={str(elsewhere).lower()}", sep="\n")
        return 0
    if len(sys.argv) < 2 or sys.argv[1] != "plan" and len(sys.argv) < 3:
        sys.exit(__doc__)
    tests = {str(p): len(re.findall(r"^\s*test ", p.read_text(encoding="utf-8"), re.M)) for p in Path("src").glob("*.blood")}
    every = sorted(f for f, n in tests.items() if n)
    listed_times = {path: float(s) for s, path in (line.split() for line in open("tools/test-times.txt"))}
    # One second at least, for each file must be built.
    seconds = {path: max(s, 1) for path, s in listed_times.items()}
    if sys.argv[1] == "plan":
        titles = {t for f in every for t in re.findall(r'^\s*test "(.*)" \{', Path(f).read_text(encoding="utf-8"), re.M)}
        if gone := [n for n in long_ones() if not any(n.endswith("." + t) for t in titles)]:
            sys.exit(f"{LONG} names tests that are gone: " + ", ".join(gone))
        changes = changed(sys.argv[2]) if len(sys.argv) == 3 else []
        files = reached(changes, every) if len(sys.argv) == 3 else every
        work = round(sum(seconds.get(f, 1) for f in files)), sum(tests[f] for f in files)
        parts = 0 if not files else 1 if duration(*work) <= PATIENCE else 2
        print(f"{work[1]} tests in {len(files)} files, {work[0]} s: {parts} machines", file=sys.stderr)
        print(f"parts={json.dumps(list(range(1, parts + 1)))}")
        print(f"files={' '.join(files) if len(files) < len(every) else ''}")
        print(f"own={' '.join(path for _, path in changes if path in every)}")
        return 0
    part, parts, files = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3:] or every
    mine = dealt(files, seconds, tests, parts)[part - 1]
    if not mine:
        print("nothing for this part")
        return 0
    print(*mine, sep="\n", flush=True)
    code, text = blood("--release", "--timeout", "600", "--slowest", "100000", *mine)
    head, _, slow = text.partition("slowest tests")
    print(head)
    each = re.findall(SLOW, slow, re.M)
    print("slowest tests:", *(f"{int(ms) / 1000:7.1f} s  {name}" for ms, name in each[:5]), sep="\n")
    if code == 0:
        paths, sums = listed(mine), defaultdict(int)
        missing = {name for name, path in paths.items() if path in mine}
        for ms, name in each:
            name = name if name in paths else re.sub(r" \[.*\]$| \(.*\)$", "", name)
            sums[paths.get(name, "")] += int(ms)
            missing.discard(name)
        if missing or not each:
            sys.exit("not run: " + ", ".join(sorted(missing) or ["anything"]))
        print(f"{len(each)} tests run, none of {len(mine)} files left out")
        for f, ms in sorted(sums.items()):
            if f:
                print(f"took {ms / 1000:.1f} s {f}")
        own = os.environ.get("OWN", "").split()
        cost(own, {f: ms / 1000 for f, ms in sums.items() if f}, listed_times)
        if slow := too_long([(ms, name) for ms, name in each if paths.get(name) in own]):
            sys.exit(f"longer than {LIMIT} s alone on one thread (docs/tests.md says how to write a quick test, {LONG} holds the exceptions): " + ", ".join(slow))
    return code


sys.exit(main())

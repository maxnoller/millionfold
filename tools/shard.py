#!/usr/bin/env python3
"""Shares the tests among several machines.
usage: tools/shard.py plan [BASE]              what CI has to run, as lines for its output: parts, for example [1,2,3], and files
       tools/shard.py PART PARTS [FILE...]     runs one part of these test files, or of all
With BASE, a commit, the plan holds the tests which the changes since then can reach, as the compiler sees it, and those that
read the sources as text. Whatever else has changed (assets, mods, tools, the package) brings all tests, and so does no BASE.
The files are dealt out by the seconds in tools/test-times.txt, which may be old: they only decide who runs what. New ones:
    gh run view RUN --log | grep -oE 'took [0-9]+ s src/.*' | sort -k4 | awk '{print $2, $4}' > tools/test-times.txt"""
import json, os, re, subprocess, sys, tempfile, time
from collections import defaultdict
from pathlib import Path

os.chdir(Path(__file__).resolve().parent.parent)
TEXT = re.compile(r"(\.md|^docs/pictures/.*|^\.github/(?!workflows/ci|actions).*|^LICENSE.*)$")


def out(*command):
    return subprocess.run(command, check=True, capture_output=True, text=True).stdout


def blood(*options):
    """The answer of the compiler, once more if its cold store could not be read. A test that has run is never repeated."""
    for _ in range(4):
        with tempfile.TemporaryFile("w+") as log:
            code = subprocess.run(["blood", "test", *options], stdout=log, stderr=subprocess.STDOUT).returncode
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


def reached(base, every):
    """The test files that the changes since `base` can reach, or all of them where that is not certain."""
    changes = [line.split("\t") for line in out("git", "diff", "--name-status", "--no-renames", base, "HEAD").splitlines()]
    sources = []
    for state, path in changes:
        if TEXT.search(path):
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


def main():
    if len(sys.argv) < 2 or sys.argv[1] != "plan" and len(sys.argv) < 3:
        sys.exit(__doc__)
    every = sorted(str(p) for p in Path("src").glob("*.blood") if re.search(r"^\s*test ", p.read_text(encoding="utf-8"), re.M))
    seconds = {path: int(s) for s, path in (line.split() for line in open("tools/test-times.txt"))}
    if sys.argv[1] == "plan":
        files = reached(sys.argv[2], every) if len(sys.argv) == 3 else every
        # A machine works through about 300 of these seconds in two minutes, for it runs several tests at a time.
        parts = min(8, -(-sum(seconds.get(f, 1) for f in files) // 300))
        print(f"parts={json.dumps(list(range(1, parts + 1)))}")
        print(f"files={' '.join(files) if len(files) < len(every) else ''}")
        return 0
    part, parts, files = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3:] or every
    piles = [[1, []] for _ in range(parts)]
    # The longest first, each to whoever has least. One second for a file that is short or new, for it must be built.
    for f in sorted(files, key=lambda f: (-seconds.get(f, 1), f)):
        pile = min(piles, key=lambda p: p[0])
        pile[0] += seconds.get(f, 1)
        pile[1].append(f)
    mine = sorted(piles[part - 1][1])
    if not mine:
        print("nothing for this part")
        return 0
    print(*mine, sep="\n", flush=True)
    code, text = blood("--release", "--timeout", "600", "--slowest", "100000", *mine)
    head, _, slow = text.partition("slowest tests")
    print(head)
    times = re.findall(r"^\s*(\d+) ms\s+(.*?)\s*$", slow, re.M)
    print("slowest tests:", *(f"{int(ms) / 1000:7.1f} s  {name}" for ms, name in times[:5]), sep="\n")
    if code == 0:
        paths, sums = listed(mine), defaultdict(int)
        for ms, name in times:
            name = name if name in paths else re.sub(r" \[.*\]$| \(.*\)$", "", name)
            sums[paths.get(name, "")] += int(ms)
        for f, ms in sorted(sums.items()):
            if f and ms >= 1500:
                print(f"took {round(ms / 1000)} s {f}")
    return code


sys.exit(main())

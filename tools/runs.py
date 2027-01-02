#!/usr/bin/env python3
"""Long runs on GitHub's machines, which cost nothing (.github/workflows/runs.yml). Used like tools/cloud.sh:

  tools/runs.py run 'COMMAND' ...         each command in a checkout on a machine of its own (4 cores, 16 GB, no graphics card, three hours
                                          at most), side by side: 'blood build millionfold.stress.main -o s --release && ./s soak 1 4 400 60000'
  tools/runs.py test [MACHINES] [FILE...] runs the test files spread over so many machines (4, at most 6); without files: all
  tools/runs.py join RUN                  waits again for a run whose command here was ended, or brings its output again for three days
  tools/runs.py end RUN                   ends a run
  tools/runs.py list                      shows the runs of today

It sends the committed state of this checkout. The repository is public: that state, the commands and what they print can be read by all.
No more than six machines work for all of us at a time, in the order of asking. A start takes about a minute and a half. If the command here
is ended, the run goes on. The machines share their processors, so times from there say nothing."""
import fcntl
import json
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

MOST = 6
WORKFLOW = "repos/{owner}/{repo}/actions/workflows/runs.yml"
RUNS = WORKFLOW + "/runs?per_page=40"
LOCK = Path("/tmp/millionfold-runs.lock")


def git(*args: str):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout.strip()


def api(path: str, *args: str, patience=900):
    """Asks GitHub; a lost connection is no reason to give up a run of hours."""
    until = time.monotonic() + patience
    while True:
        asked = subprocess.run(["gh", "api", path, *args], capture_output=True, text=True, check=False)
        if asked.returncode == 0:
            return json.loads(asked.stdout) if asked.stdout.strip() else {}
        if time.monotonic() > until or re.search(r"HTTP 4(0[0134]|22)", asked.stderr):
            sys.exit(f"GitHub says: {asked.stderr.strip()}")
        time.sleep(20)


def machines(run):
    """How many machines a run still needs: those of its commands that have not ended. Before it has any, its name says how many come."""
    found = re.search(r"\((\d+)\)$", run["display_title"])
    jobs = api(f"repos/{{owner}}/{{repo}}/actions/runs/{run['id']}/jobs?per_page=100")["jobs"]
    left = sum(j["status"] != "completed" for j in jobs) if jobs else int(found[1]) if found else 1
    return min(left, MOST)


def start(commands: list[str]):
    """Sends this state and starts the commands, when there is room. Answers the name of the run."""
    private = subprocess.run(["tools/private.sh", "text"], input="\n".join(commands), text=True, check=False)
    if private.returncode:
        sys.exit(2)
    if git("status", "--porcelain"):
        print("note: only what is committed is sent")
    commit = git("rev-parse", "HEAD")
    subprocess.run(["tools/private.sh", commit, "--not", "--remotes=origin"], check=True)
    name = f"r{int(time.time())}-{commit[:8]}"
    with LOCK.open("w") as line:
        # Whoever has the lock looks for room, and the others stand behind it in the order they came.
        try:
            fcntl.flock(line, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            print("others stand before this: waiting", flush=True)
            fcntl.flock(line, fcntl.LOCK_EX)
        said = False
        while sum(machines(r) for r in api(RUNS)["workflow_runs"] if r["status"] != "completed") + min(len(commands), MOST) > MOST:
            if not said:
                print("six machines at a time are for all of us: waiting for room", flush=True)
                said = True
            time.sleep(30)
        # A place of its own and no branch. Those of earlier days go.
        old = [ref for ref in re.findall(r"refs/runs/r\d+\S*", git("ls-remote", "origin", "refs/runs/*")) if time.time() - int(ref[11:].split("-")[0]) > 86400]
        subprocess.run(["git", "push", "-q", "origin", f"{commit}:refs/runs/{name}", *(f":{ref}" for ref in old)], check=True, capture_output=True)
        api(WORKFLOW + "/dispatches", "-X", "POST", "-f", "ref=main", "-f", f"inputs[name]={name} ({len(commands)})", "-f", f"inputs[commit]={commit}",
            "-f", "inputs[commands]=" + json.dumps(commands), "-f", "inputs[parts]=" + json.dumps(list(range(len(commands)))), patience=60)
        find(name, 90)
    return name


def find(name: str, patience=0):
    until = time.monotonic() + patience
    while True:
        for run in api(RUNS)["workflow_runs"]:
            if run["display_title"].startswith(name + " "):
                return run
        if time.monotonic() >= until:
            sys.exit(f"there is no run {name}: tools/runs.py list")
        time.sleep(4)


def bring(name: str):
    """Waits for the end of a run. Answers the folder with its output and, for each command, its exit code or None."""
    run = find(name)
    count = int(re.search(r"\((\d+)\)$", run["display_title"])[1])
    print(f"this is {name}: {run['html_url']}", flush=True)
    while run["status"] != "completed":
        time.sleep(30)
        run = api(f"repos/{{owner}}/{{repo}}/actions/runs/{run['id']}")
    for old in Path("/var/tmp").glob("millionfold-run.*"):
        if old.owner() == Path.home().owner() and time.time() - old.stat().st_mtime > 3 * 86400:
            shutil.rmtree(old, ignore_errors=True)
    to = Path(tempfile.mkdtemp(prefix="millionfold-run.", dir="/var/tmp"))
    subprocess.run(["gh", "run", "download", str(run["id"]), "-D", str(to)], capture_output=True, check=False)
    codes = []
    for k in range(count):
        code = to / f"output-{k}" / "code.txt"
        codes.append(int(code.read_text()) if code.exists() else None)
    return to, codes


def output(to: Path, k: int):
    file = to / f"output-{k}" / "output.txt"
    return file.read_text(errors="replace") if file.exists() else ""


def show(to: Path, codes: list, names: list[str]):
    for k, code in enumerate(codes):
        print(f"== {names[k]}: {'no answer: it was ended, or had more than three hours' if code is None else f'exit {code}'}")
        print("\n".join(output(to, k).splitlines()[-200:]))
    print(f"all of it: {to}")
    return 0 if all(c == 0 for c in codes) else 1


def test(count: int, files: list[str]):
    """Each machine gets a large file, then each a smaller one, and so on."""
    if not files:
        files = git("grep", "-lE", "^[[:space:]]*test ", "--", "src/*.blood").split()
    files.sort(key=lambda f: -Path(f).stat().st_size)
    groups = [g for g in (files[i::count] for i in range(count)) if g]
    to, codes = bring(start([f"blood test --release --timeout 300 --slowest 3 {' '.join(g)}" for g in groups]))
    total = [0, 0, 0]
    for k, code in enumerate(codes):
        text = output(to, k)
        sums = re.findall(r"executed=(\d+) passed=(\d+) failed=(\d+)", text)
        total = [a + int(b) for a, b in zip(total, sums[-1], strict=True)] if sums else total
        print(f"group {k}, {len(groups[k])} files: {'no answer' if code is None else f'exit {code}'}")
        if code != 0:
            print("\n".join([line for line in text.splitlines() if not re.search(r"pass cases|^ *pass", line)][:60]))
    print(f"in all: {total[0]} tests, {total[1]} passed, {total[2]} failed\nall of it: {to}")
    return 0 if all(c == 0 for c in codes) else 1


def main(args: list[str]):
    match args:
        case ["run", *commands] if commands:
            return show(*bring(start(commands)), [c.splitlines()[0][:200] for c in commands])
        case ["test", *rest]:
            count = int(rest.pop(0)) if rest and rest[0].isdigit() else 4
            return test(max(1, min(count, MOST)), rest)
        case ["join", name]:
            to, codes = bring(name)
            return show(to, codes, [f"command {k}" for k in range(len(codes))])
        case ["end", name]:
            api(f"repos/{{owner}}/{{repo}}/actions/runs/{find(name)['id']}/cancel", "-X", "POST")
            print(f"{name} ends")
        case ["list"]:
            for run in api(RUNS)["workflow_runs"]:
                if time.time() - time.mktime(time.strptime(run["created_at"], "%Y-%m-%dT%H:%M:%SZ")) + time.timezone < 86400:
                    print(f"{run['display_title']}: {run['conclusion'] or run['status']}, {run['html_url']}")
        case _:
            print(__doc__)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

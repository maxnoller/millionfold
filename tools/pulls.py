#!/usr/bin/env python3
"""The open pull requests at one glance, for whoever merges, and the checks of your own.
usage: tools/pulls.py                    lists them: size, checks, conflicts with main or whatever they go onto, and with which others they collide
       tools/pulls.py NUMBER...          only these, in a second: state, checks, and where to read why one failed
       tools/pulls.py merge [NUMBER...]  lets GitHub squash the ready ones as soon as their checks are green: small ones with
                                         few collisions first, and of those that collide only one; --dry only says so
       tools/pulls.py again NUMBER...    stops the checks of these and starts them anew, on today's main with today's workflow
Ready is what is no draft, goes into main, has no failed check and no conflict. Run it again after a merge for the rest.
GitHub counts two kinds of questions, 5000 an hour each for all of us together: `gh pr` and `gh pr checks` use up the one that merging
needs (GraphQL), so everything here that only reads asks the other (REST)."""
import json, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

API = "repos/{owner}/{repo}"


def out(*command, ok=(0,)):
    run = subprocess.run(command, capture_output=True, text=True)
    if run.returncode not in ok:
        sys.exit(f"{' '.join(command[:4])}: {run.stderr.strip()}")
    return run.stdout


def collide(a, b):
    """The files in which two commits cannot be merged without a hand."""
    lines = out("git", "merge-tree", "--write-tree", "--name-only", "--no-messages", a, b, ok=(0, 1)).strip().split("\n")
    return [line for line in lines[1:] if line]


def ask(path):
    return json.loads(out("gh", "api", f"{API}/{path}"))


def checks(pull):
    """State, words and the run of the newest CI on the last commit; an older one that was stopped does not count."""
    runs = ask(f"actions/workflows/ci.yml/runs?head_sha={pull['head']['sha']}&per_page=100")["workflow_runs"]
    pull["run"] = max((r["id"] for r in runs), default=None)
    jobs = ask(f"actions/runs/{pull['run']}/jobs?per_page=100")["jobs"] if runs else []
    pull["jobs"] = jobs
    last = {j["name"]: (j["conclusion"] or "").upper() for j in jobs}
    if not set(last.values()) - {"SKIPPED"}:
        return "running", "not checked yet"
    if "CANCELLED" in last.values() and "FAILURE" not in {c for n, c in last.items() if n != "CI passed"}:
        return "failed", "stopped, start it with again"
    bad = [n for n, c in last.items() if c in ("FAILURE", "CANCELLED", "TIMED_OUT", "ERROR", "ACTION_REQUIRED")]
    if bad:
        return "failed", "failed: " + ", ".join(bad[:2]) + (f" and {len(bad) - 2} more" if len(bad) > 2 else "")
    left = sum(not c for c in last.values())
    if left:
        return "running", f"{left} checks left"
    return "green", "green"


def newest(number, seconds):
    """Whether GitHub has the merge of this pull request with the newest state of its base, on which the checks run."""
    for left in range(seconds // 3, -1, -1):
        pull = ask(f"pulls/{number}")
        if pull["mergeable"] is False:
            print(f"#{number} conflicts with {pull['base']['ref']}: its author merges that first")
        if pull["mergeable"]:
            tip = ask(f"commits/{pull['base']['ref']}")["sha"]
            if ask(f"commits/{pull['merge_commit_sha']}")["parents"][0]["sha"] == tip:
                return True
        if left:
            time.sleep(3)
    return False


def stop(branch):
    """Ends the checks of a branch at once. An ordinary stop still waits for a machine, for the job "CI passed" always runs.
    Stopped like this it counts as cancelled, so nothing can merge on it."""
    for run in json.loads(out("gh", "run", "list", "--branch", branch, "--limit", "10", "--json", "databaseId,status,event")):
        if run["status"] != "completed" and run["event"] == "pull_request":
            # It may have ended by itself in the meantime.
            for way in ("cancel", "force-cancel"):
                subprocess.run(["gh", "api", "-X", "POST", f"{API}/actions/runs/{run['databaseId']}/{way}"], capture_output=True)


def again(number):
    """Closing and opening starts the checks anew without a commit; the branch stays. They run on the merge that GitHub has at
    that moment, and it only makes a new one after opening: if that was old, a second time brings the newest state."""
    pull = ask(f"pulls/{number}")
    if pull["state"] != "open":
        return print(f"#{number} is {'merged' if pull['merged'] else 'closed'}")
    turn = ("gh", "api", "-X", "PATCH", f"{API}/pulls/{number}", "-f")
    for last in (False, True):
        good = newest(number, 0)
        stop(pull["head"]["ref"])
        out(*turn, "state=closed")
        for _ in range(4):
            if subprocess.run([*turn, "state=open"], capture_output=True).returncode == 0:
                break
            time.sleep(3)
        else:
            sys.exit(f"#{number} IS CLOSED and does not open again: {' '.join(turn)} state=open")
        if good or last or not newest(number, 30):
            break
    # GitHub forgets this when a pull request is closed.
    merges = pull["auto_merge"] and merge(pull | {"state": "running"})
    print(f"#{number} starts anew{'' if good else ', perhaps not on the newest state'}" + (", and merges by itself as before" if merges else ""))


def all_tests():
    """Says so if the last complete run of all tests on main has failed. Most runs of hourly.yml only looked whether one was due,
    and the next merge cancelled them."""
    for run in ask("actions/workflows/hourly.yml/runs?status=completed&per_page=100")["workflow_runs"]:
        if run["conclusion"] == "cancelled":
            continue
        jobs = ask(f"actions/runs/{run['id']}/jobs?per_page=100")["jobs"]
        end = next((j["conclusion"] for j in jobs if j["name"] == "all / CI passed"), None)
        if end == "failure":
            print(f"ALL TESTS ON MAIN FAILED at {run['head_sha'][:8]}: {run['html_url']}")
        if end in ("success", "failure"):
            return


def merge(pull):
    """Lets GitHub squash it as soon as it is green. Only GraphQL can do that, so without it this says how else, and ends with False."""
    n, sha = pull["number"], pull["head"]["sha"]
    run = subprocess.run(["gh", "pr", "merge", str(n), "--squash", "--auto", "--match-head-commit", sha], capture_output=True, text=True)
    if run.returncode == 0:
        return True
    if "rate limit" not in run.stderr.lower():
        sys.exit(f"#{n} does not merge: {run.stderr.strip()}")
    until = time.strftime("%H:%M", time.localtime(ask_limit()))
    print(f"#{n} DOES NOT MERGE: the questions of this hour that `gh pr` needs are used up, until about {until}.")
    if pull["state"] == "green":
        print(f"    It is green, so this merges it at once: gh api -X PUT {API}/pulls/{n}/merge -f merge_method=squash -f sha={sha}")
    return False


def ask_limit():
    """When GitHub counts the questions of `gh pr` from nothing again. This one is free."""
    return json.loads(out("gh", "api", "rate_limit"))["resources"]["graphql"]["reset"]


def one(number):
    """A pull request by itself. GitHub says whether it conflicts; `null` means that it is still finding out."""
    p = ask(f"pulls/{number}")
    if p["state"] != "open":
        return f"#{number} is {'merged' if p['merged'] else 'closed'}: {p['title']}"
    state, say = checks(p)
    marks = ["draft"] * p["draft"] + ["merges by itself"] * bool(p["auto_merge"]) + [f"CONFLICTS with {p['base']['ref']}"] * (p["mergeable"] is False)
    why = f"\n    gh run view {p['run']} --log-failed" if say.startswith("failed") else ""
    # What its changed tests cost, which tools/shard.py notes at the jobs that run tests.
    for job in p["jobs"]:
        if job["conclusion"] and "ests" in job["name"]:
            why += "".join(f"\n    {a['message']}" for a in ask(f"check-runs/{job['id']}/annotations") if a["title"] == "What the changed tests cost")
    return f"#{number} {p['title']}  ({', '.join([p['head']['sha'][:8], say, *marks])}){why}"


def main():
    words = sys.argv[1:]
    if words and all(w.isdigit() for w in words):
        with ThreadPoolExecutor(8) as pool:
            return print("\n".join(pool.map(one, words)))
    if words and words[0] == "again" and len(words) > 1 and all(w.isdigit() for w in words[1:]):
        return [again(w) for w in words[1:]]
    dry = "--dry" in words
    words = [w for w in words if w != "--dry"]
    if words and words[0] != "merge" or not all(w.isdigit() for w in words[1:]):
        sys.exit(__doc__)
    # All worktrees share one store, so somebody else may be fetching at the same moment.
    for left in (3, 2, 1, 0):
        if subprocess.run(["git", "fetch", "-q", "origin"], capture_output=left > 0).returncode == 0:
            break
        time.sleep(2)
    pulls = ask("pulls?state=open&per_page=100")
    known = out("git", "for-each-ref", "--format=%(objectname)", "refs/remotes/origin").split()
    missing = [str(p["number"]) for p in pulls if p["head"]["sha"] not in known]
    if missing:
        print(f"moved or from elsewhere, ask again: #{' #'.join(missing)}")
        pulls = [p for p in pulls if str(p["number"]) not in missing]
    with ThreadPoolExecutor(8) as pool:
        said = list(pool.map(checks, pulls))
    for p, (state, say) in zip(pulls, said):
        # The list comes without sizes, and git has the commits here.
        lines = out("git", "diff", "--numstat", f"origin/{p['base']['ref']}...{p['head']['sha']}").split("\n")
        p["size"] = sum(int(n) for line in lines for n in line.split("\t")[:2] if n.isdigit())
        p["state"], p["say"] = state, say
        p["main"] = collide(f"origin/{p['base']['ref']}", p["head"]["sha"])
        p["with"] = {}
    for i, p in enumerate(pulls):
        for q in pulls[:i]:
            files = collide(p["head"]["sha"], q["head"]["sha"])
            if files:
                p["with"][q["number"]] = q["with"][p["number"]] = files
    pulls.sort(key=lambda p: (len(p["with"]), p["size"]))
    if not words:
        all_tests()
        for p in pulls:
            marks = ["draft"] * p["draft"] + ["merges by itself"] * bool(p["auto_merge"]) + [f"onto {p['base']['ref']}"] * (p["base"]["ref"] != "main")
            print(f"#{p['number']} {p['title']}  ({', '.join([p['head']['ref'], str(p['size']) + ' lines', p['say'], *marks])})")
            if p["main"]:
                print(f"    conflicts with {p['base']['ref']}: {', '.join(p['main'])}")
            # Whoever conflicts with its base must merge that first, and is no news for the others until then.
            stuck = {q["number"] for q in pulls if q["main"]}
            others = [f"#{n}: {', '.join(f)}" for n, f in sorted(p["with"].items()) if n not in stuck]
            if others and not p["main"]:
                print("    collides with " + "; ".join(others))
        return
    asked, taken = {int(w) for w in words[1:]}, []
    # Whatever merges by itself already comes first, for it cannot be held back here.
    for p in sorted(pulls, key=lambda p: not p["auto_merge"]):
        n = p["number"]
        if asked and n not in asked and not p["auto_merge"]:
            continue
        before = next((t for t in taken if t in p["with"]), None)
        if p["auto_merge"]:
            taken.append(n)
            print(f"#{n} merges by itself ({p['say']})" + (f", but conflicts with main: {', '.join(p['main'])}" if p["main"] else ""))
        elif p["draft"] or p["base"]["ref"] != "main":
            print(f"#{n} waits: " + ("a draft" if p["draft"] else f"goes onto {p['base']['ref']}"))
        elif p["state"] == "failed":
            print(f"#{n} waits: {p['say']}")
        elif p["main"]:
            print(f"#{n} waits: its author merges origin/main, for it conflicts in {', '.join(p['main'])}")
        elif before:
            print(f"#{n} waits for #{before}, then its author merges origin/main: {', '.join(p['with'][before])}")
        else:
            taken.append(n)
            if not dry and not merge(p):
                continue
            print(f"#{n} {'would merge' if dry else 'merges'} as soon as its checks are green ({p['say']}): {p['title']}")


main()

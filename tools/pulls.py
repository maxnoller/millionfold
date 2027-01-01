#!/usr/bin/env python3
"""The open pull requests at one glance, for whoever merges.
usage: tools/pulls.py                    lists them: size, checks, conflicts with main or whatever they go onto, and with which others they collide
       tools/pulls.py merge [NUMBER...]  lets GitHub squash the ready ones as soon as their checks are green: small ones with
                                         few collisions first, and of those that collide only one; --dry only says so
       tools/pulls.py again NUMBER...    stops the checks of these and starts them anew, on today's main with today's workflow
Ready is what is no draft, goes into main, has no failed check and no conflict. Run it again after a merge for the rest."""
import json, subprocess, sys, time
from collections import defaultdict

FIELDS = "number,title,headRefName,headRefOid,baseRefName,isDraft,additions,deletions,autoMergeRequest,statusCheckRollup"


def out(*command, ok=(0,)):
    run = subprocess.run(command, capture_output=True, text=True)
    if run.returncode not in ok:
        sys.exit(f"{' '.join(command[:4])}: {run.stderr.strip()}")
    return run.stdout


def collide(a, b):
    """The files in which two commits cannot be merged without a hand."""
    lines = out("git", "merge-tree", "--write-tree", "--name-only", "--no-messages", a, b, ok=(0, 1)).strip().split("\n")
    return [line for line in lines[1:] if line]


def checks(pull):
    # Only the newest run of CI counts: an older one that was stopped stays in the list with its failures.
    runs = defaultdict(dict)
    for c in pull["statusCheckRollup"]:
        if c.get("workflowName") == "CI":
            runs[int(c["detailsUrl"].split("/runs/")[1].split("/")[0])][c["name"]] = c.get("conclusion") or ""
    last = runs[max(runs)] if runs else {}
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
    api = "repos/{owner}/{repo}"
    for left in range(seconds // 3, -1, -1):
        pull = json.loads(out("gh", "api", f"{api}/pulls/{number}"))
        if pull["mergeable"] is False:
            print(f"#{number} conflicts with {pull['base']['ref']}: its author merges that first")
        if pull["mergeable"]:
            tip = out("gh", "api", f"{api}/commits/{pull['base']['ref']}", "--jq", ".sha").strip()
            if out("gh", "api", f"{api}/commits/{pull['merge_commit_sha']}", "--jq", ".parents[0].sha").strip() == tip:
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
                subprocess.run(["gh", "api", "-X", "POST", f"repos/{{owner}}/{{repo}}/actions/runs/{run['databaseId']}/{way}"], capture_output=True)


def again(number):
    """Closing and opening starts the checks anew without a commit; the branch stays. They run on the merge that GitHub has at
    that moment, and it only makes a new one after opening: if that was old, a second time brings the newest state."""
    pull = json.loads(out("gh", "pr", "view", number, "--json", "state,headRefName,autoMergeRequest"))
    if pull["state"] != "OPEN":
        return print(f"#{number} is {pull['state'].lower()}")
    for last in (False, True):
        good = newest(number, 0)
        stop(pull["headRefName"])
        out("gh", "pr", "close", number)
        for _ in range(4):
            if subprocess.run(["gh", "pr", "reopen", number], capture_output=True).returncode == 0:
                break
            time.sleep(3)
        else:
            sys.exit(f"#{number} IS CLOSED and does not open again: gh pr reopen {number}")
        if good or last or not newest(number, 30):
            break
    # GitHub forgets this when a pull request is closed.
    if pull["autoMergeRequest"]:
        out("gh", "pr", "merge", number, "--squash", "--auto")
    print(f"#{number} starts anew{'' if good else ', perhaps not on the newest state'}" + (", and merges by itself as before" if pull["autoMergeRequest"] else ""))


def all_tests():
    """Says so if the last complete run of all tests on main has failed. Most runs of hourly.yml only looked whether one was due."""
    for run in json.loads(out("gh", "run", "list", "--workflow", "hourly.yml", "--status", "completed", "--limit", "30", "--json", "databaseId,headSha,url")):
        jobs = json.loads(out("gh", "api", f"repos/{{owner}}/{{repo}}/actions/runs/{run['databaseId']}/jobs?per_page=100"))["jobs"]
        end = next((j["conclusion"] for j in jobs if j["name"] == "all / CI passed"), None)
        if end == "failure":
            print(f"ALL TESTS ON MAIN FAILED at {run['headSha'][:8]}: {run['url']}")
        if end in ("success", "failure"):
            return


def main():
    words = sys.argv[1:]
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
    pulls = json.loads(out("gh", "pr", "list", "--limit", "100", "--json", FIELDS))
    known = out("git", "for-each-ref", "--format=%(objectname)", "refs/remotes/origin").split()
    missing = [str(p["number"]) for p in pulls if p["headRefOid"] not in known]
    if missing:
        print(f"moved or from elsewhere, ask again: #{' #'.join(missing)}")
        pulls = [p for p in pulls if str(p["number"]) not in missing]
    for p in pulls:
        p["size"] = p["additions"] + p["deletions"]
        p["state"], p["say"] = checks(p)
        p["main"] = collide(f"origin/{p['baseRefName']}", p["headRefOid"])
        p["with"] = {}
    for i, p in enumerate(pulls):
        for q in pulls[:i]:
            files = collide(p["headRefOid"], q["headRefOid"])
            if files:
                p["with"][q["number"]] = q["with"][p["number"]] = files
    pulls.sort(key=lambda p: (len(p["with"]), p["size"]))
    if not words:
        all_tests()
        for p in pulls:
            marks = ["draft"] * p["isDraft"] + ["merges by itself"] * bool(p["autoMergeRequest"]) + [f"onto {p['baseRefName']}"] * (p["baseRefName"] != "main")
            print(f"#{p['number']} {p['title']}  ({', '.join([p['headRefName'], str(p['size']) + ' lines', p['say'], *marks])})")
            if p["main"]:
                print(f"    conflicts with {p['baseRefName']}: {', '.join(p['main'])}")
            # Whoever conflicts with its base must merge that first, and is no news for the others until then.
            stuck = {q["number"] for q in pulls if q["main"]}
            others = [f"#{n}: {', '.join(f)}" for n, f in sorted(p["with"].items()) if n not in stuck]
            if others and not p["main"]:
                print("    collides with " + "; ".join(others))
        return
    asked, taken = {int(w) for w in words[1:]}, []
    # Whatever merges by itself already comes first, for it cannot be held back here.
    for p in sorted(pulls, key=lambda p: not p["autoMergeRequest"]):
        n = p["number"]
        if asked and n not in asked and not p["autoMergeRequest"]:
            continue
        before = next((t for t in taken if t in p["with"]), None)
        if p["autoMergeRequest"]:
            taken.append(n)
            print(f"#{n} merges by itself ({p['say']})" + (f", but conflicts with main: {', '.join(p['main'])}" if p["main"] else ""))
        elif p["isDraft"] or p["baseRefName"] != "main":
            print(f"#{n} waits: " + ("a draft" if p["isDraft"] else f"goes onto {p['baseRefName']}"))
        elif p["state"] == "failed":
            print(f"#{n} waits: {p['say']}")
        elif p["main"]:
            print(f"#{n} waits: its author merges origin/main, for it conflicts in {', '.join(p['main'])}")
        elif before:
            print(f"#{n} waits for #{before}, then its author merges origin/main: {', '.join(p['with'][before])}")
        else:
            taken.append(n)
            if not dry:
                out("gh", "pr", "merge", str(n), "--squash", "--auto", "--match-head-commit", p["headRefOid"])
            print(f"#{n} {'would merge' if dry else 'merges'} as soon as its checks are green ({p['say']}): {p['title']}")


main()

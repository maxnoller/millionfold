#!/usr/bin/env python3
"""The open pull requests at one glance, for whoever merges.
usage: tools/pulls.py                    lists them: size, checks, conflicts with main, and with which others they collide
       tools/pulls.py merge [NUMBER...]  lets GitHub squash the ready ones as soon as their checks are green: small ones with
                                         few collisions first, and of those that collide only one; --dry only says so
Ready is what is no draft, goes into main, has no failed check and no conflict. Run it again after a merge for the rest."""
import json, subprocess, sys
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
    # A check that ran again counts by its last run.
    last = {}
    for c in sorted(pull["statusCheckRollup"], key=lambda c: c.get("startedAt") or ""):
        last[c.get("name") or c.get("context")] = c.get("conclusion") or c.get("state") or ""
    bad = [n for n, c in last.items() if c in ("FAILURE", "CANCELLED", "TIMED_OUT", "ERROR", "ACTION_REQUIRED")]
    if bad:
        return "failed", "failed: " + ", ".join(bad[:2]) + (f" and {len(bad) - 2} more" if len(bad) > 2 else "")
    left = sum(c in ("", "PENDING", "EXPECTED") for c in last.values())
    if left or not last:
        return "running", f"{left} checks left" if last else "no checks yet"
    return "green", "green"


def main():
    words = sys.argv[1:]
    dry = "--dry" in words
    words = [w for w in words if w != "--dry"]
    if words and words[0] != "merge" or not all(w.isdigit() for w in words[1:]):
        sys.exit(__doc__)
    out("git", "fetch", "-q", "origin")
    pulls = json.loads(out("gh", "pr", "list", "--limit", "100", "--json", FIELDS))
    known = out("git", "for-each-ref", "--format=%(objectname)", "refs/remotes/origin").split()
    missing = [str(p["number"]) for p in pulls if p["headRefOid"] not in known]
    if missing:
        print(f"moved or from elsewhere, ask again: #{' #'.join(missing)}")
        pulls = [p for p in pulls if str(p["number"]) not in missing]
    for p in pulls:
        p["size"] = p["additions"] + p["deletions"]
        p["state"], p["say"] = checks(p)
        p["main"] = collide("origin/main", p["headRefOid"])
        p["with"] = {}
    for i, p in enumerate(pulls):
        for q in pulls[:i]:
            files = collide(p["headRefOid"], q["headRefOid"])
            if files:
                p["with"][q["number"]] = q["with"][p["number"]] = files
    pulls.sort(key=lambda p: (len(p["with"]), p["size"]))
    if not words:
        for p in pulls:
            marks = ["draft"] * p["isDraft"] + ["merges by itself"] * bool(p["autoMergeRequest"]) + [f"onto {p['baseRefName']}"] * (p["baseRefName"] != "main")
            print(f"#{p['number']} {p['title']}  ({', '.join([p['headRefName'], str(p['size']) + ' lines', p['say'], *marks])})")
            if p["main"]:
                print(f"    conflicts with main: {', '.join(p['main'])}")
            if p["with"]:
                print("    collides with " + "; ".join(f"#{n}: {', '.join(f)}" for n, f in sorted(p["with"].items())))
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

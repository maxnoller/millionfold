#!/usr/bin/env python3
"""Checks docs/features.md and counts its entries: the totals, the entries with short proofs, and the ranked gaps. Nothing of
this is kept in the file, so that two branches which change different entries do not collide."""
import re

path = "docs/features.md"
text = open(path, encoding="utf-8").read()
entry = re.compile(r"\| ([☑☐]) ([FG]\d+) \|.*?\| \*\*([^*]+)\*\*.*\| (core|important|extra) \|")
gap = re.compile(r"\| ([FG]\d+) \| (?:core|important|extra) \|")
entries, gaps = [], []
for number, line in enumerate(text.split("\n"), 1):
    # Whatever begins with the number of an entry is one, or a line of the ranked gaps.
    name = re.match(r"\|[^|\w]*([FG]\d+)\b", line)
    if not name:
        continue
    if found := entry.match(line):
        entries.append(found.groups())
    elif found := gap.match(line):
        gaps.append(found.group(1))
    else:
        raise SystemExit(f"{path}:{number}: {name.group(1)} cannot be read: it needs a box, a state in ** ** and its weight")
kinds = [
    ("☑ Built and proven", "Proven."),
    ("☐ Partly built: something is missing", "Partly, gap."),
    ("☐ Partly built: there, but the Test is not fully shown", "Partly, proof short."),
    ("☐ Comes with the switch to curved roads", "With the switch."),
    ("☐ Missing", "Missing."),
]
ranks = ["core", "important", "extra"]
for box, name, state, _ in entries:
    assert state in [k[1] for k in kinds], f"{name}: unknown state {state}"
    assert (box == "☑") == (state == "Proven."), f"{name}: the box and the state differ"
assert len({e[1] for e in entries}) == len(entries), "an entry stands twice"
print(f"{'':56}{'core':>6}{'important':>11}{'extra':>7}{'all':>5}")
for label, state in kinds + [("All", None)]:
    row = [sum(1 for e in entries if e[3] == r and state in (None, e[2])) for r in ranks]
    print(f"{label:56}{row[0]:6}{row[1]:11}{row[2]:7}{sum(row):5}")
print("proof short:", ", ".join(e[1] for e in entries if e[2] == "Partly, proof short."))
proven = {e[1] for e in entries if e[2] == "Proven."}
print("ranked gaps:", ", ".join(gaps) or "none")
for name in gaps:
    assert name not in proven, f"{name} is proven, so take it out of the ranked gaps"

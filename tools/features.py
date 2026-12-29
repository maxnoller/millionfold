#!/usr/bin/env python3
"""Counts the entries of docs/features.md: the totals at the top, the list of short proofs, and the ranked gaps, from which
proven entries drop out. Run it after changing the State of an entry, and after every merge; never edit those parts by hand.
With conflicts in these parts, take either side and run it."""
import re

path = "docs/features.md"
text = open(path, encoding="utf-8").read()
entries = re.findall(r"^\| ([☑☐]) ([FG]\d+) \|.*?\| \*\*([^*]+)\*\*.*\| (core|important|extra) \|", text, re.M)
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
for label, state in kinds + [("All", None)]:
    row = [sum(1 for e in entries if e[3] == r and state in (None, e[2])) for r in ranks]
    line = "| " + " | ".join([label, *map(str, row), str(sum(row))]) + " |"
    text, n = re.subn(r"^\| " + re.escape(label) + r" \| \d+ .*$", line, text, flags=re.M)
    assert n == 1, f"{n} lines for {label}"
short = {r: ", ".join(e[1] for e in entries if e[2] == "Partly, proof short." and e[3] == r) for r in ranks}
count = sum(1 for e in entries if e[2] == "Partly, proof short.")
text, n = re.subn(
    r"^\d+ entries work as far as I can read.*$",
    f"{count} entries work as far as I can read, but no test asserts their whole Test; the column State says which sentence is open. "
    f"Core: {short['core']}. Important: {short['important']}. Extra: {short['extra']}.",
    text, flags=re.M)
assert n == 1
proven = {e[1] for e in entries if e[2] == "Proven."}
rank = 0
lines = []
for line in text.split("\n"):
    gap = re.match(r"\| \d+ \| ([FG]\d+) (\|.*)", line)
    if gap:
        if gap[1] in proven:
            continue
        rank += 1
        line = f"| {rank} | {gap[1]} {gap[2]}"
    lines.append(line)
open(path, "w", encoding="utf-8").write("\n".join(lines))
print(f"{len(entries)} entries, {len(proven)} proven, {rank} ranked gaps")

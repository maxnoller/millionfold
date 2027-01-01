#!/usr/bin/env python3
"""Reads what millionfold.swing_bench printed: how far the monthly result of a town moves, and which lines move it.

usage: tools/swings.py FILE... [--months]
"""
import re
import sys

NAMES = {0: "income tax", 1: "shop tax", 2: "works tax", 3: "office tax", 4: "power fees", 5: "water fees", 6: "fares",
         7: "parking", 8: "duty", 11: "health", 12: "fire", 13: "police", 14: "schools", 15: "colleges", 16: "parks",
         17: "transit", 18: "waste", 19: "post", 20: "phones", 21: "funerals", 22: "shelters", 23: "power", 24: "water",
         25: "roads", 26: "hall", 27: "policies", 28: "interest", 32: "neighbours", 34: "journeys", 35: "carriage",
         36: "crossings", 37: "mods"}
# Grants, loans, building, landmarks and land are no part of what a day brings.
APART = {9, 10, 29, 30, 31, 33}


def towns(path):
    out = []
    for line in open(path, errors="replace"):
        if line.startswith("founded:"):
            out.append((line.split()[2], []))
        elif line.startswith("month ") and out:
            body, says = line.split(" says")
            words = body.split()
            row = {words[i]: float(words[i + 1]) for i in range(0, len(words) - 1, 2)}
            row["says"] = says.strip()
            row["net"] = sum(v for k, v in row.items() if re.fullmatch(r"L\d+", k) and int(k[1:]) not in APART) / 30
            out[-1][1].append(row)
    return out


def steps(values):
    return [abs(b - a) / max(abs(a), 1) * 100 for a, b in zip(values, values[1:])]


def middle(v):
    return sorted(v)[len(v) // 2] if v else 0.0


def main():
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    total = [0, 0, 0]
    for path in files:
        for seed, rows in towns(path):
            net = [r["net"] for r in rows]
            by_month, by_ten = steps(net), steps([r["ten"] for r in rows])
            total[0] += sum(x < 5 for x in by_month)
            total[1] += sum(x < 5 for x in by_ten)
            total[2] += len(by_month)
            print(f"{path.split('/')[-1]} seed {seed}: people {rows[0]['people']:.0f} to {rows[-1]['people']:.0f}, months under 5 %: "
                  f"{sum(x < 5 for x in by_month)} of {len(by_month)} (ten days: {sum(x < 5 for x in by_ten)}), middle {middle(by_month):.1f} %, "
                  f"largest {max(by_month):.0f} %, result {min(net):.0f} to {max(net):.0f}, last year {sum(net[-12:]) / 12:.0f}")
            # How much of all movement each line has, and how often it is the one that moves most.
            share, first = {}, {}
            for a, b in zip(rows, rows[1:]):
                moved = {k: (b.get(f"L{k}", 0) - a.get(f"L{k}", 0)) / 30 for k in NAMES}
                for k, v in moved.items():
                    share[k] = share.get(k, 0) + abs(v)
                k = max(moved, key=lambda k: abs(moved[k]))
                first[k] = first.get(k, 0) + 1
            whole = sum(share.values())
            print("   lines:", ", ".join(f"{NAMES[k]} {v / whole * 100:.0f} % (first {first.get(k, 0)})" for k, v in sorted(share.items(), key=lambda t: -t[1])[:8]))
            big = [r for r, x in zip(rows[1:], by_month) if x >= 5]
            print("   larger changes without a reason:", sum(r["says"].endswith(":-") or r["says"] == "-" for r in big))
            if "--months" in sys.argv:
                for i, r in enumerate(rows):
                    print(f"   {i:2} net {r['net']:8.0f} {by_month[i - 1] if i else 0:5.1f}% people {r['people']:.0f} work {r['workers'] / r['people'] * 100:.1f}% old {r['seniors'] / r['people'] * 100:.1f}% "
                          f"kids {r['kids'] / r['people'] * 100:.1f}% jobless {(1 - r['employed'] / max(r['workers'], 1)) * 100:.1f}% wage {r['wages'] / max(r['employed'], 1) / 100:.1f} pay {r['pay']:.3f} level {r['level']:.3f} warm {r['warm']:.0f} "
                          f"home {r.get('L0', 0) / 30:.0f} shop {r.get('L1', 0) / 30:.0f} works {r.get('L2', 0) / 30:.0f} office {r.get('L3', 0) / 30:.0f} "
                          f"fees {(r.get('L4', 0) + r.get('L5', 0)) / 30:.0f} transit {(r.get('L6', 0) + r.get('L17', 0)) / 30:.0f} neighbours {r.get('L32', 0) / 30:.0f} | {r['says']}")
    if len(files) > 0:
        print(f"in all: {total[0]} of {total[2]} months under 5 % ({total[1]} by the last ten days)")


main()

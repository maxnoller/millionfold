#!/usr/bin/env python3
"""Enters the town that a release leaves in assets/old_saves/README.md and src/old_saves_tests.blood; tools/release.sh calls it.

usage: tools/release_town.py old9 0.4.0 COMMIT FILE     FILE holds what src/oldtown.blood said when it wrote the town
"""
import re
import sys
from pathlib import Path


def after_last(path: str, start: str, line: str):
    """Puts a line behind the last one that begins like that."""
    lines = Path(path).read_text().split("\n")
    last = max(i for i, old in enumerate(lines) if old.startswith(start))
    Path(path).write_text("\n".join([*lines[:last + 1], *line.split("\n"), *lines[last + 1:]]))


def main(town: str, number: str, commit: str, said: str):
    found = re.search(rf"^{town}: day (\d+), people (\d+), money (\d+), houses (\d+), road (\d+),", Path(said).read_text(), re.M)
    moves = re.search(rf"^{town}: on the next day prices move by ([\d.]+) percent", Path(said).read_text(), re.M)
    if not found or not moves:
        sys.exit(f"{said} does not say what {town} is like")
    day, people, money, houses, road = map(int, found.groups())
    after_last("assets/old_saves/README.md", "| `old",
               f"| `{town}.city` | {commit} | release `v{number}` | {people:,} | {money:,} | {houses} |")
    after_last("src/old_saves_tests.blood", "        Old { file:",
               f"        // Release {number}.\n"
               f'        Old {{ file: "{town}", people: {people}, money: {money:_}, buildings: {houses}, road: {road}, day: {day}, '
               'lacks: ["quiet_streets", "tidewater", "town_steward"], left: true, knows: true, '
               f'moves: {float(moves[1]):.1f} }}')


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])

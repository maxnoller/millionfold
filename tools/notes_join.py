#!/usr/bin/env python3
"""Sorts the notes of `changes/` for the section of a release: by area, the largest first, and repairs in short at the end.

usage: tools/notes_join.py FILE...     prints the section; `tools/notes.sh join 0.4.0` writes it into CHANGELOG.md
A repair is what begins with "- Repaired: ". Of the older notes, those that only tell what "no longer" happens count as one, too.
A person shortens the text afterwards.
"""
import re
import sys
import textwrap
from pathlib import Path

# The areas of the file names (changes/AREA-TOPIC.md) that a player would look for in one place. Others stand under their own name.
TITLES = {
    "Buildings": ["buildings", "surfaces"],
    "Streets and traffic": ["roads", "streets", "traffic"],
    "Economy": ["economy"],
    "People and services": ["city", "civic"],
    "Advice, scenarios and interface": ["guidance", "interface", "language"],
    "Land, plants and weather": ["land", "plants", "sky"],
    "Light and picture": ["light", "studio"],
    "Railways, ports and airports": ["region"],
    "Saved cities and mods": ["saves", "mods"],
    "Large cities": ["scale", "simulation"],
}
TITLE = {area: title for title, areas in TITLES.items() for area in areas}
REPAIR = re.compile(r"(?<!that )(?<!where it )no longer|no more |no crash|no leftovers|\bbefore, ", re.I)


def points(file: Path):
    """The points of a file, each in one line."""
    found = []
    for line in file.read_text().splitlines():
        if line.startswith("- "):
            found.append(line[2:].strip())
        elif found and line.strip():
            found[-1] += " " + line.strip()
    return found


def sentence(text: str):
    """The first sentence, with its bold beginning."""
    return re.split(r"(?<=[a-z0-9*)])[.:;] +(?=[A-Z])", text, maxsplit=1)[0].rstrip(".")


def is_repair(text: str):
    return text.startswith("Repaired: ") or bool(REPAIR.search(sentence(text)))


def wrapped(text: str):
    return textwrap.fill(text, 120, initial_indent="- ", subsequent_indent="  ", break_long_words=False, break_on_hyphens=False)


def main(files: list[str]):
    areas: dict[str, list[str]] = {}
    repairs = []
    for file in map(Path, files):
        area = file.stem.split("-")[0]
        for text in points(file):
            if is_repair(text):
                repairs.append(sentence(text.removeprefix("Repaired: ")))
            else:
                areas.setdefault(TITLE.get(area, area.capitalize()), []).append(text)
    for title, texts in sorted(areas.items(), key=lambda a: -len(a[1])):
        print(f"### {title}\n")
        print("\n".join(map(wrapped, texts)) + "\n")
    if repairs:
        print("### Repaired\n")
        print("\n".join(map(wrapped, repairs)) + "\n")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])

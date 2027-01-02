#!/usr/bin/env python3
"""The numbers of the README that the repository can count by itself: tests, maps of the city, kinds of land, the version of Blood.

usage: tools/readme_numbers.py [--write]     says which are wrong and ends with 1, or puts them right
"""
import re
import subprocess
import sys
from pathlib import Path

ONES = ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen",
        "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
TENS = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]


def words(n: int):
    """27 is "twenty-seven"."""
    return ONES[n] if n < 20 else TENS[n // 10] + ("-" + ONES[n % 10] if n % 10 else "")


def cases(file: str, name: str):
    """How many cases an enum has."""
    found = re.search(rf"^pub enum {name} \{{(.*?)\}}", Path(file).read_text(), re.S | re.M)
    if not found:
        sys.exit(f"{file} has no enum {name} any more")
    return len([c for c in re.sub(r"//.*", "", found[1]).split(",") if c.strip()])


def main(write: bool):
    sources = subprocess.run(["git", "ls-files", "src/*.blood"], capture_output=True, text=True, check=True).stdout.split()
    tests = sum(len(re.findall(r'^test "', Path(f).read_text(), re.M)) for f in sources)
    blood = re.search(r'toolchain: "(.*?)"', Path("package.blood").read_text())[1]
    right = {
        r"more than [\d,]+(?=\. CI runs)": f"more than {tests // 100 * 100:,}",
        r"[A-Z][a-z]+(-[a-z]+)?(?= maps show)": words(cases("src/scene.blood", "Overlay") - 1).capitalize(),
        r"[A-Z][a-z]+(-[a-z]+)?(?= kinds of land)": words(cases("src/maps.blood", "Map")).capitalize(),
        r"(?<=Install Blood )[\d.]+\d": blood,
    }
    readme = Path("README.md")
    text = readme.read_text()
    wrong = []
    for pattern, number in right.items():
        found = re.search(pattern, text)
        if not found:
            sys.exit(f"README.md has no place for {number} any more ({pattern}): change tools/readme_numbers.py with it")
        if found[0] != number:
            wrong.append(f"{found[0]} -> {number}")
            text = text[:found.start()] + number + text[found.end():]
    if write:
        readme.write_text(text)
    print("\n".join(wrong) if wrong else ", ".join(right.values()))
    return 1 if wrong and not write else 0


if __name__ == "__main__":
    sys.exit(main("--write" in sys.argv[1:]))

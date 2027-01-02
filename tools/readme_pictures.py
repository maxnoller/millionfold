#!/usr/bin/env python3
"""Takes all pictures of the README again with one program, when it is its turn on the card (tools/card.sh), and writes them to docs/pictures.
usage: tools/readme_pictures.py PROGRAM [NAME...]        NAME: only these, and the README's table of pictures stays as it is
       tools/readme_pictures.py check                    do the table below, the README and docs/pictures agree?
The towns are grown by PROGRAM itself (TOWNS=DIR keeps them between runs), so the pictures show the game as it is. Nothing is replaced
unless every picture was taken. Then look at the sheet whose path is printed: no command sees that a picture is ugly or its sentence untrue."""
import io, os, re, shlex, subprocess, sys, tempfile

from PIL import Image, ImageDraw, ImageFont

LEVEL = "best"  # the level of quality of all pictures, as the README says
WIDE, HIGH = 1600, 900
EACH, ALL = 520_000, 6_000_000  # bytes at most
FOLDER = "docs/pictures"

# One line for each picture, NAME and then a view as in assets/views.txt: where, hour, season (0 winter, 0.5 summer) and weather.
VIEWS = """
evening   velmouth over 530 590 26 turn=40 tilt=11 hour=18.8 season=0.5 cloud=0.45
market    velmouth eye 473.5 595 2.4 turn=80 tilt=-4 fov=50 hour=10.5 season=0.45 cloud=0.35
street    velmouth eye 610.4 560.62 1.7 turn=86 tilt=-1 fov=55 hour=14.5 season=0.5 cloud=0.35
bay       velmouth over 520 600 60 turn=10 tilt=14 hour=17.5 season=0.5 cloud=0.55
harbour   velmouth over 592 724 9 turn=300 tilt=12 hour=17.5 season=0.5 cloud=0.4
farmland  velmouth over 460 280 16 turn=170 tilt=14 hour=17 season=0.6 cloud=0.55
museum    velmouth over 460 588 4.5 turn=20 tilt=18 hour=13 season=0.5 cloud=0.35
snow      velmouth over 742 434.5 5 turn=252 tilt=16 hour=10 season=0 cover=1 cloud=0.3
night     velmouth over 610 560 6 turn=86 tilt=14 hour=20.9 season=0.5 cloud=0.3
million   million over 512 512 25 turn=40 tilt=13 hour=17.8 season=0.5 cloud=0.45
"""

# Pictures of the interface in use in Velmouth: NAME and the state of `millionfold ui-shot`.
PANELS = {"bend": "saved-bend", "resident": "saved-person", "land-value": "saved-value"}

# One place at four hours and in four seasons, side by side: NAME, and what all eight have in common.
ROUND = "hours-and-seasons"
PLACE = "velmouth over 616 560 5 turn=300 tilt=18 cloud=0.35"
TIMES = ["hour=6.3 season=0.5", "hour=13 season=0.5", "hour=20 season=0.5", "hour=0 season=0.5",
         "hour=13 season=0.25", "hour=13 season=0.5", "hour=13 season=0.75", "hour=13 season=0 cover=1"]

# Kept as it is: the proof of F67 in docs/features.md, taken once.
KEPT = {"midnight"}

# The picture that links to the game show elsewhere: GitHub takes less than a megabyte.
SOCIAL, BEHIND, MOTTO = "social-preview", "evening", "A city-builder for a million residents, written in Blood"


def views():
    """NAME and its line for `millionfold views`."""
    all = {}
    for line in VIEWS.strip().splitlines():
        if line and not line.startswith("#"):
            all[line.split()[0]] = line
    return all


def jpg(picture, name):
    """As good as fits into EACH bytes."""
    for quality in (90, 86, 82, 78, 74, 70, 64, 58):
        out = io.BytesIO()
        picture.save(out, "JPEG", quality=quality, optimize=True, progressive=True)
        if out.tell() <= EACH:
            return out.getvalue()
    sys.exit(f"{name} does not fit into {EACH} bytes")


def social(picture):
    """The header with the icon of assets/icon.svg, the name and the motto."""
    w, h = 1280, 640
    tall = round(picture.height * w / picture.width)
    p = picture.resize((w, tall), Image.Resampling.LANCZOS).crop((0, 0, w, h)).convert("RGB")
    shade = Image.new("L", (1, h))
    for y in range(h):
        shade.putpixel((0, y), max(0, round(150 * (1 - y / 260))))
    p.paste((18, 40, 44), (0, 0), shade.resize((w, h)))
    k = 7
    icon = Image.new("RGBA", (64 * k, 64 * k))
    d = ImageDraw.Draw(icon)
    d.rounded_rectangle((0, 0, 64 * k - 1, 64 * k - 1), 14 * k, fill="#126062")
    for shape, fill in ([(12, 14), (22, 14), (22, 51), (12, 51)], "#f4efe2"), ([(42, 14), (52, 14), (52, 51), (42, 51)], "#f4efe2"), \
            ([(22, 14), (32, 27), (32, 42), (22, 29)], "#e2a13c"), ([(42, 14), (32, 27), (32, 42), (42, 29)], "#c9782b"):
        d.polygon([(x * k, y * k) for x, y in shape], fill=fill)
    for x in (15, 45):
        for y in (19, 26, 33, 40):
            d.rectangle((x * k, y * k, (x + 4) * k, (y + 3) * k), fill="#126062")
    icon = icon.resize((112, 112), Image.Resampling.LANCZOS)
    p.paste(icon, (64, 52), icon)
    d = ImageDraw.Draw(p)
    d.text((206, 46), "Millionfold", fill="white", font=ImageFont.truetype("DejaVuSans-Bold.ttf", 76))
    d.text((206, 138), MOTTO, fill="#f0f0ea", font=ImageFont.truetype("DejaVuSans.ttf", 26))
    return p


def check():
    """Names that the table, the README and the folder do not share."""
    table = {*views(), *PANELS, ROUND}
    shown = set(re.findall(rf"{FOLDER}/([a-z0-9-]+)\.", open("README.md").read()))
    there = {f.rsplit(".", 1)[0] for f in os.listdir(FOLDER)}
    wrong = [f"the README shows {n}, which the table does not have" for n in sorted(shown - table)]
    wrong += [f"{n} is in the table and not in the README" for n in sorted(table - shown)]
    wrong += [f"{FOLDER} has {n}, which nobody makes" for n in sorted(there - table - KEPT - {SOCIAL})]
    wrong += [f"{FOLDER} lacks {n}" for n in sorted((table | {SOCIAL}) - there)]
    size = sum(os.path.getsize(os.path.join(FOLDER, f)) for f in os.listdir(FOLDER))
    if size > ALL:
        wrong.append(f"all pictures together have {size:,} bytes, more than {ALL:,}")
    print(*wrong, f"{len(there)} pictures, {size:,} bytes", sep="\n")
    return 1 if wrong else 0


def main():
    words = sys.argv[1:]
    if not words or words[0].startswith("-"):
        sys.exit(__doc__)
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    if words == ["check"]:
        return check()
    program, only = os.path.abspath(os.path.join(START, words[0])), words[1:]
    known = [*views(), *PANELS, ROUND, SOCIAL]
    for n in only:
        if n not in known:
            sys.exit(f"no picture is called {n}; there are {' '.join(known)}")

    def wanted(n):
        return not only or n in only or (n == BEHIND and SOCIAL in only)

    env = {k: v for k, v in os.environ.items() if k not in ("DISPLAY", "WAYLAND_DISPLAY")}
    env.setdefault("BLOOD_THREADS", "4")
    with tempfile.TemporaryDirectory(dir="/var/tmp") as work:
        env["XDG_CACHE_HOME"] = os.path.abspath(os.path.join(START, os.environ["TOWNS"])) if "TOWNS" in os.environ else f"{work}/towns"
        lines = [line for n, line in views().items() if wanted(n)]
        if wanted(ROUND):
            lines += [f"{ROUND}-{k} {PLACE} {t}" for k, t in enumerate(TIMES)]
        panels = {n: s for n, s in PANELS.items() if wanted(n)}
        with open(f"{work}/list.txt", "w") as f:
            f.write("\n".join(lines) + "\n")

        def run(*command):
            r = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
            if r.returncode:
                sys.exit(f"{r.stdout[-3000:]}\n{' '.join(command)}: exit {r.returncode}; no picture was replaced")

        # Without the card: the towns. Interface pictures need Velmouth, whatever else is wanted.
        grow = f"{work}/grow.txt"
        with open(grow, "w") as f:
            f.write("\n".join(lines + ["ground velmouth over 545 585 100"]) + "\n")
        run(program, "views", "--grow", "--list", grow)
        draw = []
        if lines:
            draw.append([program, "views", f"{work}/views", "--pictures", "--level", LEVEL, "--list", f"{work}/list.txt", "--hidden"])
        if panels:
            towns = os.path.join(env["XDG_CACHE_HOME"], "millionfold/views")
            town = [f for f in os.listdir(towns) if f.startswith("velmouth")]
            os.symlink(os.path.join(towns, town[0]), f"{work}/ui-city")
            draw.append([program, "ui-shot", f"{work}/ui-", str(WIDE), str(HIGH), ",".join(panels.values()), "--hidden"])
        # All in one turn of about two minutes, for a release waits for it: a program of its own would stand in line for each part.
        with open(f"{work}/readme-pictures.sh", "w") as f:
            f.write("#!/bin/sh\nset -e\n" + "".join(shlex.join(d) + "\n" for d in draw))
        os.chmod(f"{work}/readme-pictures.sh", 0o755)
        env["LIMIT"] = "600"
        run("tools/card.sh", "picture", f"{work}/readme-pictures.sh")

        made = {}
        for line in lines:
            n = line.split()[0]
            if not n.startswith(ROUND):
                made[n] = Image.open(f"{work}/views/{n}.png").convert("RGB").resize((WIDE, HIGH), Image.Resampling.LANCZOS)
        for n, state in panels.items():
            made[n] = Image.open(f"{work}/ui-{state}.ppm").convert("RGB")
        if wanted(ROUND):
            made[ROUND] = Image.new("RGB", (1920, 540))
            for k in range(8):
                p = Image.open(f"{work}/views/{ROUND}-{k}.png").convert("RGB").resize((480, 270), Image.Resampling.LANCZOS)
                made[ROUND].paste(p, (k % 4 * 480, k // 4 * 270))
        if wanted(SOCIAL) and BEHIND in made:
            made[SOCIAL] = social(made[BEHIND])
        files = {n: jpg(p, n) for n, p in made.items() if not only or n in only}
        for n, data in files.items():
            with open(f"{FOLDER}/{n}.jpg", "wb") as f:
                f.write(data)
            print(f"{n}: {len(data):,} bytes")
        sheet = Image.new("RGB", (3 * 640, (len(files) + 2) // 3 * 360))
        for k, n in enumerate(files):
            p = made[n].copy()
            p.thumbnail((640, 360), Image.Resampling.LANCZOS)
            ImageDraw.Draw(p).text((6, 4), n, fill="white", stroke_width=2, stroke_fill="black", font_size=20)
            sheet.paste(p, (k % 3 * 640, k // 3 * 360))
        where = f"/var/tmp/readme-pictures-{os.getuid()}.jpg"
        sheet.save(where, quality=88)
        print(f"look at them: {where}")
    return 0 if only else check()


START = os.getcwd()
if __name__ == "__main__":
    sys.exit(main())

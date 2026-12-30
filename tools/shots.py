#!/usr/bin/env python3
"""Takes pictures with the hidden graphics card and puts them on one sheet, when it is its turn (tools/card.sh).
usage: tools/shots.py SHEET.jpg PROGRAM[,PROGRAM] [crop=X,Y,W,H] [wide=PIXELS] COMMAND...
The place for the pictures in COMMAND is written @. Two programs, before and after, stand side by side, with the share of
the picture that differs between them:
    tools/shots.py found.jpg build/millionfold ui-shot @ 1280 720 found,road
    tools/shots.py roads.jpg /var/tmp/before,build/millionfold shot coast @ 512,512,0.7,0.35,60,16
The programs must be started from the folder of the project. Pictures for a pull request: at most 600 kB, tools/pictures.sh."""
import glob, os, subprocess, sys, tempfile

from PIL import Image, ImageChops, ImageDraw


def main():
    if len(sys.argv) < 4 or "@" not in " ".join(sys.argv[3:]):
        sys.exit(__doc__)
    sheet, programs, words = sys.argv[1], sys.argv[2].split(","), sys.argv[3:]
    options = {}
    while words[0].startswith(("crop=", "wide=")):
        key, value = words.pop(0).split("=")
        options[key] = [int(v) for v in value.split(",")]
    env = {k: v for k, v in os.environ.items() if k not in ("DISPLAY", "WAYLAND_DISPLAY")}
    env.setdefault("BLOOD_THREADS", "4")
    # The pictures are large and /tmp is memory, so they lie on the disk until the sheet is made.
    with tempfile.TemporaryDirectory(dir="/var/tmp") as place:
        columns = []
        for k, program in enumerate(programs):
            prefix = f"{place}/{k}-"
            command = [os.path.abspath(program), *(w.replace("@", prefix) for w in words), "--hidden"]
            # Three programs may take pictures side by side; whoever measures has the card alone.
            turn = [os.path.join(os.path.dirname(os.path.abspath(__file__)), "card.sh"), "measure" if "time" in words else "picture"]
            run = subprocess.run([*turn, *command], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
            files = sorted(glob.glob(glob.escape(prefix) + "*.ppm"), key=lambda f: (os.path.getmtime(f), f))
            print(f"{program}: {len(files)} pictures, exit {run.returncode}")
            # The program's own lines on time and errors of the card, not its whole report.
            lines = run.stdout.strip().split("\n")
            print(*(f"  {line[:200]}" for line in (lines[-3:] if run.returncode == 0 and files else lines[-25:])), sep="\n")
            if run.returncode != 0 or not files:
                return 1
            columns.append({f[len(prefix):-4]: Image.open(f).convert("RGB") for f in files})
        names = [n for n in columns[0] if all(n in c for c in columns)]
        if "crop" in options:
            x, y, w, h = options["crop"]
            columns = [{n: p.crop((x, y, x + w, y + h)) for n, p in c.items()} for c in columns]
        if len(columns) == 2:
            across, tiles = 2, [(f"{n} {when}", c[n]) for n in names for when, c in zip(("before", "after"), columns)]
            for n in names:
                a, b = columns[0][n], columns[1][n]
                other = 100.0 if a.size != b.size else 100 * sum(ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v > 8 else 0).histogram()[255:]) / (a.width * a.height)
                print(f"  {n}: {other:.1f} % of the picture differ")
        else:
            across, tiles = (1 if len(names) == 1 else 2 if len(names) < 7 else 3), [(n, columns[0][n]) for n in names]
        wide = options.get("wide", [1600 // across])[0]
        high = max(round(p.height * wide / p.width) for _, p in tiles)
        out = Image.new("RGB", (across * wide, (len(tiles) + across - 1) // across * high))
        draw = ImageDraw.Draw(out)
        for i, (name, p) in enumerate(tiles):
            x, y = i % across * wide, i // across * high
            out.paste(p.resize((wide, round(p.height * wide / p.width)), Image.Resampling.LANCZOS), (x, y))
            draw.text((x + 8, y + 6), name, fill="white", stroke_width=2, stroke_fill="black", font_size=18)
        for quality in (90, 80, 70, 55, 40):
            out.save(sheet, quality=quality)
            if os.path.getsize(sheet) <= 600_000:
                break
        print(f"{sheet}: {out.width} x {out.height}, {os.path.getsize(sheet) // 1000} kB")
    return 0


sys.exit(main())

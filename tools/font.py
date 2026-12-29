# /// script
# requires-python = ">=3.12"
# dependencies = ["pillow>=11", "numpy>=2", "scipy>=1.14"]
# ///
"""Bakes DejaVu Sans into the game's two glyph files: uv run tools/font.py

assets/font/atlas.bin   96 glyphs at one size, 16 columns of 40 px cells. The first interface draws with it.
assets/font/glyphs.bin  Two weights and all of German as distances to the outline, sharp at any size.
                        `src/glyphs.blood` reads it; the layout is written down there.
"""

from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import struct
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt

FONTS = Path("/usr/share/fonts/truetype/dejavu")
OUT = Path(__file__).parent.parent / "assets/font"

EM = 40  # texels to an em
REACH = 5  # texels from the outline to the ends of the scale
FINE = 8  # the outline is measured on a grid this much finer
WIDE = 1024

LETTERS = (
    "".join(map(chr, [*range(0x20, 0x7F), *range(0xA0, 0x100)]))
    + "ĀāĂăĄąĆćČčĎďĐđĒēĖėĘęĚěĞğĢģĪīĮįİıĶķĹĺĻļĽľŁłŃńŅņŇňŌōŐőŒœŔŕŘřŚśŞşŠšŢţŤťŪūŮůŰűŲųŴŵŶŷŸŹźŻżŽžȘșȚțẞ"
    + "\u2009\u202f\u2013\u2014\u2018\u2019\u201a\u201c\u201d\u201e\u2022\u2026\u2030\u2039\u203a\u20ac\u2212"
)
SYMBOLS = "←↑→↓↔↕↖↗↘↙↺↻∞≈≠≤≥■□▲△▶▷▼▽◀◁◆◇○●★☆☰♥⚑⚙⚠⚡✓✔✕✗✚"


def old_atlas() -> bytes:
    size, cell, cols = 26, 40, 16
    font = ImageFont.truetype(FONTS / "DejaVuSans.ttf", size)
    atlas = Image.new("L", (cell * cols, cell * 6), 0)
    draw = ImageDraw.Draw(atlas)
    widths = []
    for i in range(96):
        ch = chr(32 + i) if i < 95 else "\u20ac"
        draw.text((i % cols * cell + 4, i // cols * cell + 4), ch, font=font, fill=255)
        widths.append(font.getlength(ch))
    return struct.pack("<96f", *widths) + atlas.tobytes()


def covered(name: str) -> set[int]:
    """Characters a font draws itself, rather than as the box for a missing one."""
    font = ImageFont.truetype(FONTS / name, 64)
    missing = bytes(font.getmask("\U0010fffe"))
    return {ord(c) for c in LETTERS + SYMBOLS if c.isspace() or bytes(font.getmask(c)) != missing}


def field(font: ImageFont.FreeTypeFont, ch: str) -> tuple[np.ndarray, float, float] | None:
    """The distance field of one character, and where its corner lies from the pen on the baseline, in texels."""
    left, top, right, bottom = font.getbbox(ch, anchor="ls")
    if right <= left or bottom <= top:
        return None
    x0, y0 = left // FINE - REACH, top // FINE - REACH
    x1, y1 = -(-right // FINE) + REACH, -(-bottom // FINE) + REACH
    big = Image.new("L", ((x1 - x0) * FINE, (y1 - y0) * FINE), 0)
    ImageDraw.Draw(big).text((-x0 * FINE, -y0 * FINE), ch, font=font, fill=255, anchor="ls")
    ink = np.asarray(big) >= 128
    signed = distance_transform_edt(ink) - distance_transform_edt(~ink)
    h, w = y1 - y0, x1 - x0
    mean = signed.reshape(h, FINE, w, FINE).mean(axis=(1, 3)) / FINE
    return np.clip(np.round(127.5 + mean / REACH * 127.5), 0, 255).astype(np.uint8), x0, y0


def draw_face(face: int) -> list[tuple]:
    name = ["DejaVuSans.ttf", "DejaVuSans-Bold.ttf"][face]
    font = ImageFont.truetype(FONTS / name, EM * FINE)
    have = covered(name)
    glyphs = []
    for ch in sorted(set(LETTERS + (SYMBOLS if face == 0 else ""))):
        if ord(ch) in have:
            glyphs.append((face, ord(ch), font.getlength(ch) / FINE, field(font, ch)))
        else:
            print(f"{name} has no U+{ord(ch):04X} {ch}")
    return glyphs


def bake() -> bytes:
    with ProcessPoolExecutor(2) as pool:
        glyphs = [g for part in pool.map(draw_face, [0, 1]) for g in part]
    # Rows of falling height waste little.
    spots, x, y, row = {}, 0, 0, 0
    for face, code, _, f in sorted(glyphs, key=lambda g: (-(g[3][0].shape[0] if g[3] else 0), g[0], g[1])):
        if f is None:
            continue
        h, w = f[0].shape
        if x + w > WIDE:
            x, y, row = 0, y + row + 1, 0
        spots[face, code] = (x, y)
        x, row = x + w + 1, max(row, h)
    tall = (y + row + 3) // 4 * 4
    sheet = np.zeros((tall, WIDE), np.uint8)
    records = b""
    for face, code, advance, f in glyphs:
        if f is None:
            records += struct.pack("<II4H3f", face, code, 0, 0, 0, 0, 0, 0, advance / EM)
            continue
        (px, x0, y0), (sx, sy) = f, spots[face, code]
        h, w = px.shape
        sheet[sy : sy + h, sx : sx + w] = px
        records += struct.pack("<II4H3f", face, code, sx, sy, w, h, x0 / EM, y0 / EM, advance / EM)
    head = b"MFGLYPH1" + struct.pack("<6I", len(glyphs), WIDE, tall, EM, REACH, sheet.size)
    print(f"{len(glyphs)} glyphs on {WIDE} x {tall}")
    return head + records + zlib.compress(sheet.tobytes(), 9)


if __name__ == "__main__":
    for name, data in [("atlas.bin", old_atlas()), ("glyphs.bin", bake())]:
        (OUT / name).write_bytes(data)
        print(name, len(data), "bytes")

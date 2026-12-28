"""Bakes DejaVu Sans into the game's glyph atlas: python3 tools/font.py"""
from pathlib import Path
import struct
from PIL import Image, ImageDraw, ImageFont

SIZE, CELL, COLS = 26, 40, 16
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", SIZE)
atlas = Image.new("L", (CELL * COLS, CELL * 6), 0)
draw = ImageDraw.Draw(atlas)
widths = []
for i in range(96):
    ch = chr(32 + i) if i < 95 else "\u20ac"
    draw.text((i % COLS * CELL + 4, i // COLS * CELL + 4), ch, font=font, fill=255)
    widths.append(font.getlength(ch))
out = Path(__file__).parent.parent / "assets/font/atlas.bin"
out.write_bytes(struct.pack("<96f", *widths) + atlas.tobytes())
print(atlas.size, out.stat().st_size)

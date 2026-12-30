#!/usr/bin/env python3
"""Draws src/res/<platform>.png, what the pak shows when Pocket Native isn't on the card.
NextUI's show2.elf draws only one line of text itself. Needs Pillow.

  python3 scripts/message.py MPLUSRounded1c-Medium.ttf   (OFL, from Google Fonts)"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

LINES = [
    (32, "white", "Pocket Native isn't on the SD card"),
    (16, "white", ""),
    (24, "white", "This pak only opens it. Download"),
    (24, "#6cb4ff", "pocket-native-handheld-...-aarch64.zip"),
    (24, "white", "from"),
    (24, "#6cb4ff", "github.com/whovian64/pocket-native"),
    (24, "white", "(Releases) on a computer, and unzip it"),
    (24, "white", "to the root of the SD card."),
    (16, "white", ""),
    (20, "#9aa4b8", "This closes by itself after 20 seconds."),
]
# what fits every screen of the platform: 640x480, and the Brick's width with the Smart Pro's height
for name, width, height, scale in (("h700", 640, 480, 1), ("tg5040", 1024, 720, 1.6)):
    image = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(image)
    y = (height - sum(size * 1.5 * scale for size, _, _ in LINES)) / 2
    for size, colour, text in LINES:
        font, step = ImageFont.truetype(sys.argv[1], round(size * scale)), size * 1.5 * scale
        assert draw.textlength(text, font) < width * 0.97, text
        draw.text((width / 2, y + step / 2), text, colour, font, "mm")
        y += step
    image.quantize(32).save(Path(__file__).parent.parent / "src/res" / f"{name}.png", optimize=True)

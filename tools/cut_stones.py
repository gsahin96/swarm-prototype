"""Cuts the painted sheet of twenty stones (art/gemini/stones.jpeg) into one picture each with a clear background.
From the root of the repository: python tools/cut_stones.py
The order on the sheet is that of Stones.KEYS (game/data/stones.gd)."""
import os
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE = 160
DARK = 26           # what is darker than this and touches the outside is background
GLOWING = {"ruby": 95, "amethyst": 80, "obsidian": 42, "flint": 48, "garnet": 85, "moonstone": 110, "quartz": 110, "sapphire": 105, "amber": 105, "emerald": 72, "coral": 105,
    "aquamarine": 95, "starstone": 125}      # the light around these is brighter than that
RINGS = ["jade"]    # those one can look through the middle of

source = open(os.path.join(ROOT, "game/data/stones.gd"), encoding="utf-8").read()
keys = re.findall(r'&"([a-z]+)"', re.search(r"const KEYS[^\n=]*=\s*\[(.*?)\]", source, re.S).group(1))
assert len(keys) == 20, keys
sheet = Image.open(os.path.join(ROOT, "art/gemini/stones.jpeg")).convert("RGB")
wide, high = sheet.size
for n, key in enumerate(keys):
    cell = sheet.crop(((n % 5) * wide // 5, (n // 5) * high // 4, (n % 5 + 1) * wide // 5, (n // 5 + 1) * high // 4))
    rgb = np.asarray(cell, dtype=np.float32)
    solid = Image.fromarray(((rgb.max(axis=2) > GLOWING.get(key, DARK)) * 255).astype(np.uint8))
    solid = solid.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    # The background is poured in from the corners; what it does not reach is the stone, however dark it is inside.
    poured = Image.new("L", (cell.width + 2, cell.height + 2), 0)
    poured.paste(solid, (1, 1))
    ImageDraw.floodfill(poured, (0, 0), 128)
    if key in RINGS:
        ImageDraw.floodfill(poured, (poured.width // 2, poured.height // 2), 128)
    body = np.asarray(poured)[1:-1, 1:-1] != 128
    rows, columns = np.nonzero(body)
    half = int(max(np.ptp(rows), np.ptp(columns)) * 0.5 * 1.14)
    cx, cy = int(columns.min() + columns.max()) // 2, int(rows.min() + rows.max()) // 2
    box = (cx - half, cy - half, cx + half, cy + half)
    own = np.asarray(cell.crop(box), dtype=np.float32)
    mask = Image.fromarray((body * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(5)).crop(box).filter(ImageFilter.GaussianBlur(1.5))
    inside = np.asarray(mask, dtype=np.float32) / 255.0
    glow = np.clip((own.max(axis=2) - 12.0) / 243.0, 0.0, 1.0)       # its light on the black around it
    far = np.hypot(*(np.indices(glow.shape) - half)) / half
    glow *= np.clip((1.0 - far) * 5.0, 0.0, 1.0)
    alpha = np.maximum(inside, glow)
    lit = np.clip(own / np.maximum(alpha, 0.05)[..., None], 0.0, 255.0)
    colour = own * inside[..., None] + lit * (1.0 - inside[..., None])
    out = np.dstack([colour, alpha * 255.0]).clip(0, 255).astype(np.uint8)
    Image.fromarray(out).resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(ROOT, "game/assets/art/stones/%s.webp" % key), quality=92, method=6)
print(len(keys), "stones from", sheet.size)

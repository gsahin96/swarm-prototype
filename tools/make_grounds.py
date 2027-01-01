"""Turns the painted squares in art/gemini into seamless ground textures in game/assets/ground.

  python tools/make_grounds.py [map ...]

<name>.png     colour, with the height in the alpha channel (gaps between stones are low)
Needs numpy and Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE = 1024
# name: (brightness, saturation, contrast); the ground must stay calmer than the figures on it
LOOKS = {
    "court_slabs": (0.76, 0.95, 0.95), "court_grass": (0.74, 0.8, 0.85),
    "desert_slabs": (0.76, 0.8, 0.95), "desert_sand": (0.72, 0.68, 0.65),
    "vault_slabs": (0.9, 0.75, 1.05), "vault_snow": (0.84, 0.9, 1.1),
    "keep_slabs": (0.95, 1.0, 1.0), "keep_lava": (1.0, 1.05, 1.0),
    "isles_slabs": (0.66, 0.9, 1.0), "isles_grass": (0.62, 0.85, 0.9),
    "harbour_slabs": (0.95, 0.9, 0.95), "harbour_weed": (0.95, 0.8, 0.75),
    "wood_slabs": (0.86, 0.85, 0.9), "wood_moss": (0.95, 0.85, 0.85),
    "gears_slabs": (0.98, 0.85, 0.9), "gears_rust": (0.95, 0.75, 0.8),
    "cathedral_slabs": (1.0, 0.95, 0.95), "cathedral_petals": (1.05, 0.9, 0.9)}


def seam(img, axis, over):
    """Cross-fades the last `over` pixels into the first ones, so the cut disappears."""
    img = np.moveaxis(img, axis, 0)
    n = len(img) - over
    t = (np.arange(over) + 0.5) / over
    t = (t * t * (3 - 2 * t)).reshape(-1, *([1] * (img.ndim - 1)))
    out = img[:n].copy()
    out[:over] = img[n:] * (1 - t) + img[:over] * t
    return np.moveaxis(out, 0, axis)


def wrap_blur(gray, radius):
    pad = int(radius * 3) + 1
    big = np.pad(gray, pad, mode="wrap")
    im = Image.fromarray(np.clip(big * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(im, float)[pad:-pad, pad:-pad] / 255


def main():
    out = os.path.join(ROOT, "game", "assets", "ground")
    os.makedirs(out, exist_ok=True)
    wanted = sys.argv[1:]
    for name, (bright, sat, contrast) in LOOKS.items():
        if wanted and name.split("_")[0] not in wanted:
            continue
        im = Image.open(os.path.join(ROOT, "art", "gemini", name + ".png")).convert("RGB")
        im = im.crop((4, 4, im.width - 4, im.height - 4))
        a = np.asarray(im, float) / 255
        jump = [np.abs(a[0] - a[-1]).mean(), np.abs(a[:, 0] - a[:, -1]).mean()]
        a = seam(seam(a, 0, 14), 1, 14)
        im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).resize((SIZE, SIZE), Image.LANCZOS)
        a = np.asarray(im.filter(ImageFilter.UnsharpMask(1.6, 70, 2)), float) / 255
        gray = a @ np.array([0.3, 0.59, 0.11])
        # Even out large light and dark areas: they are what shows a repeating pattern.
        far = wrap_blur(gray, 90)
        a = a * (1 - 0.6 * (far - far.mean()) / np.maximum(far, 0.05))[..., None]
        gray = a @ np.array([0.3, 0.59, 0.11])
        mean = a.mean(axis=(0, 1))
        a = mean + (a - mean) * contrast
        a = (gray[..., None] + (a - gray[..., None]) * sat) * bright
        height = wrap_blur(np.clip(gray, 0, 1), 3)
        lo, hi = np.percentile(height, 3), np.percentile(height, 97)
        height = np.clip((height - lo) / (hi - lo), 0, 1)
        rgba = np.concatenate([a, height[..., None]], axis=2)
        Image.fromarray(np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8)).save(os.path.join(out, name + ".png"))
        print("%-13s seam %.3f %.3f  mean %s" % (name, *jump, np.round(a.mean(axis=(0, 1)), 2)))


main()

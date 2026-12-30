#!/usr/bin/env python3
"""Obarví obyčejnou žížalku duhou. Hlína kolem ní, obrys i stíny zůstanou.

Použití: .venv/bin/python tools/make_rainbow_worm.py (vychází z assets/animals/worm.png, viz prepare_pictures.py)
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from painting import OUTPUT, save_all

SOURCE = OUTPUT / "animals/worm.png"
# Stejné barvy jako duhové srdíčko v make_icons.py, od hlavy dolů. Bříško je kratší než hlava.
RAINBOW = ["ff4f4a", "ff9a2e", "ffd22f", "4cc45a", "3a9af0", "a24fe0"]
STOPS = [0.16, 0.36, 0.52, 0.66, 0.80, 0.95]
TOP, BOTTOM = 4, 60


def rainbow_worm() -> Image.Image:
    picture = Image.open(SOURCE).convert("RGBA")
    pixels = np.array(picture).astype(float)
    red, green, blue = (pixels[..., i] for i in range(3))
    # Růžová kůže: červená vede a modrá není o moc níž než zelená, hlína je hnědší a tmavší.
    skin = (red > 150) & (red - green > 14) & (green - blue < 26) | (pixels[..., :3].min(-1) > 200)
    skin = ndimage.binary_opening(ndimage.binary_closing(skin), iterations=3)
    spots, count = ndimage.label(skin)
    body = spots == 1 + int(np.argmax(ndimage.sum(skin, spots, np.arange(1, count + 1))))
    share = ndimage.gaussian_filter(ndimage.binary_fill_holes(body).astype(float), 0.6)[..., None]
    down = (np.arange(pixels.shape[0]) - TOP) / (BOTTOM - TOP)
    colors = np.array([[int(color[i:i + 2], 16) for i in (0, 2, 4)] for color in RAINBOW], float)
    paint = np.stack([np.interp(down, STOPS, colors[:, i]) for i in range(3)], -1)[:, None, :]
    # Jas z původní kůže: stíny barvu ztmaví, odlesky ji zesvětlí.
    light = (pixels[..., :3].mean(-1) / 190.0)[..., None]
    painted = np.where(light < 1, paint * light, paint + (255 - paint) * np.clip((light - 1) * 2.2, 0, 1))
    pixels[..., :3] = pixels[..., :3] * (1 - share) + painted * share
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


if __name__ == "__main__":
    save_all({"animals/rainbow_worm": (
        rainbow_worm(), "duhová žížalka vykukuje z hlíny",
        "obrázek zadavatele, kuratka/prepared/characters/worm/frame_00.png", "Nano Banana (Google), ",
    )}, "tools/prepare_pictures.py, tools/make_rainbow_worm.py")

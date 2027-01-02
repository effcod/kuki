#!/usr/bin/env python3
"""Vyrobí rezavohnědé pírko po mamince, které kuřátko najde na louce.

Použití: .venv/bin/python tools/make_family_feather.py
"""
from PIL import Image

from make_bear_props import plume
from painting import save_all

# Jako pírka v ocásku mámy slepičky.
RUST = [(74, 34, 16), (132, 62, 26), (178, 90, 38), (212, 124, 58), (246, 196, 138)]


def family_feather() -> Image.Image:
    """Užší a prohnuté, ať se ani tvarem neplete s bílým."""
    picture = plume((92, 132), [(60, 128), (52, 108), (42, 78), (38, 44), (52, 12)], (19, 18),
                    {1: [(0.38, 0.55, 0.05), (0.66, 0.4, 0.05)], -1: [(0.5, 0.5, 0.05)]},
                    RUST, (84, 38, 16, 130), 10, True)
    picture = picture.crop(picture.getbbox())
    return picture.resize((picture.width // 2, picture.height // 2), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    save_all({"scenery/family_feather": (family_feather(), "rezavohnědé pírko po mamince", "nakresleno kódem", "")},
             "tools/make_family_feather.py")

#!/usr/bin/env python3
"""Vyrobí bílé pírko, které kuřátko najde a může s ním za letu mávnout.

Použití: .venv/bin/python tools/make_white_feather.py
"""
from PIL import Image

from make_bear_props import plume
from painting import save_all

SNOW = [(120, 138, 176), (196, 210, 234), (236, 242, 252), (253, 254, 255), (255, 255, 255)]


def white_feather() -> Image.Image:
    """Stojí rovně, aby se mohlo točit kolem brku, a je velké, aby bylo ostré i zblízka."""
    picture = plume((92, 132), [(47, 128), (46, 108), (44, 76), (44, 42), (52, 10)], (26, 25),
                    {1: [(0.34, 0.45, 0.05), (0.62, 0.4, 0.05)], -1: [(0.44, 0.45, 0.05), (0.74, 0.35, 0.04)]},
                    SNOW, (126, 146, 190, 120), 11, True)
    picture = picture.crop(picture.getbbox())
    return picture.resize((picture.width // 2, picture.height // 2), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    save_all({"scenery/white_feather": (white_feather(), "bílé pírko, se kterým jde za letu mávnout", "nakresleno kódem", "")},
             "tools/make_white_feather.py")

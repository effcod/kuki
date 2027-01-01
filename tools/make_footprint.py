#!/usr/bin/env python3
"""Vyrobí zářící stopu kuřátka, která při radě ukazuje cestu, viz world/advice_view.gd.

Prsty má jako stopy ve tmě při přechodu (ui/footsteps.gd): patky se nedotýkají, spojené by vypadaly
jako šipka dozadu. Míří nahoru.
Použití: .venv/bin/python tools/make_footprint.py
"""
import json
import math

import numpy as np
from PIL import Image
from scipy import ndimage

from painting import OUTPUT, SCALE, band, oval

SIZE = (192, 192)
HEEL = (96, 122)
# Směr od středu dopředu ve stupních, odkud a kam prst vede, tloušťka u patky, na špičce a o kolik je
# uprostřed silnější.
TOES = ((0, 26, 86, 13, 11, 9), (42, 26, 70, 12, 10, 8), (-42, 26, 70, 12, 10, 8), (180, 24, 38, 11, 9, 2))
PAD = 14.5
# Vyšlapaný okraj je tmavší než písek, výplň světlejší než tráva. Stopa je tak vidět na obojím.
RIM, FILL, SHINE = (104, 56, 16), (255, 238, 176), (255, 254, 244)
HALO = (255, 214, 96)
RIM_WIDTH = 4.6
HALO_REACH, HALO_STRENGTH = 24.0, 0.8


def print_mask() -> np.ndarray:
    mask = oval(SIZE, *HEEL, PAD, PAD)
    for degrees, start, end, wide_from, wide_to, belly in TOES:
        turn = math.radians(degrees)
        line = [(HEEL[0] + math.sin(turn) * far, HEEL[1] - math.cos(turn) * far) for far in (start, (start + end) / 2, end)]
        widths = [wide_from + (wide_to - wide_from) * i / 12 + belly * math.sin(math.pi * i / 12) for i in range(13)]
        mask |= band(SIZE, line, widths)
    return mask


def footprint() -> Image.Image:
    mask = print_mask()
    inside = ndimage.distance_transform_edt(mask) / SCALE
    outside = ndimage.distance_transform_edt(~mask) / SCALE
    bright = np.clip(inside / 9, 0, 1)[..., None]
    color = np.array(FILL) * (1 - bright) + np.array(SHINE) * bright
    # Okraj obkresluje stopu zvenku, záře začíná až za ním.
    rim = np.clip((RIM_WIDTH - outside) * SCALE * 0.5, 0, 1)
    halo = np.exp(-((np.maximum(outside - RIM_WIDTH, 0) / HALO_REACH) ** 2) * 2.2) * HALO_STRENGTH
    solid = mask[..., None]
    around = np.array(HALO) * (1 - rim[..., None]) + np.array(RIM) * rim[..., None]
    color = np.where(solid, color, around)
    alpha = np.where(mask, 1.0, np.maximum(rim * 0.85, halo))
    # U kraje obrázku nesmí zůstat hrana.
    down, right = np.indices(mask.shape)
    edge = np.minimum.reduce([down, right, mask.shape[0] - 1 - down, mask.shape[1] - 1 - right]) / SCALE
    alpha = alpha * np.clip(edge / 8, 0, 1)
    picture = Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"))
    return picture.resize(SIZE, Image.LANCZOS)


if __name__ == "__main__":
    drawn = footprint()
    # Barva záře sahá až do průhledna, spread_edge_color() by ji přebarvila na černo.
    drawn.save(OUTPUT / "scenery/footprint.png")
    catalog_file = OUTPUT / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    catalog["scenery/footprint.png"] = {
        "description": "zářící stopa kuřátka, ukazuje cestu", "origin": "vyrobeno pro hru", "tool": "tools/make_footprint.py",
        "license": "vlastní", "date": "2026-12-31", "size": list(drawn.size)}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")

#!/usr/bin/env python3
"""Vyřízne z bílého pozadí kmen, pařez a kopretinu a namaluje štěrbinu do pařezu.

Použití: .venv/bin/python tools/make_logs.py [složka s obrázky, obvykle ../kuratka]
Předlohy stump_big.png a daisy_big.png v tools/pictures jsou výřezy z obrázků zadavatele, čtyřikrát zvětšené
nástrojem Real-ESRGAN (x4plus_anime_6B). Kmen je stejně zvětšený na listu forest_big.png.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from make_story_props import opened_stump
from painting import CUTS, INK, SHEET, canvas, filled, paint, save_all, scaled_to, small, stroke
from prepare_pictures import biggest_part, in_meadow_green, with_soft_foot, without_light_edge

PICTURES = Path(__file__).resolve().parent / "pictures"
LOG_WIDTH, STUMP_WIDTH, DAISY_WIDTH = 640, 495, 378
# Bílé lístky a nožička houby, které nejsou pozadí: střed a poloměr v bodech předlohy.
PETALS = [(390, 155, 166), (170, 380, 145), (655, 320, 138), (662, 540, 58)]
MUSHROOM = [(489, 508, 19)]
# Kousky papíru zavřené mezi stonkem a pařezem nebo mezi trávou a kořenem.
GAPS = [(144, 239), (510, 358)]
# Spodní okraj dutého konce: vnitřní hrana zleva doprava, dál už jen obrys pod ní. V bodech hotového kmene.
RIM = [(44, 302), (62, 318), (64, 332), (82, 339), (101, 345), (118, 337), (132, 322), (142, 300), (160, 300), (160, 361), (30, 361), (30, 312)]
# Štěrbina v pařezu: obrys dřeva kolem, tma uvnitř a odkud dolů ji kreslí okraj před žížalkou.
SLIT = (92, 124)
AROUND = [(46, 11), (61, 19), (74, 40), (80, 66), (73, 92), (52, 107), (30, 102), (15, 82), (12, 54), (23, 27)]
INSIDE = [(44, 19), (57, 26), (68, 44), (73, 66), (66, 88), (50, 99), (34, 94), (22, 77), (20, 54), (29, 32)]
CRACKS = [[(45, 24), (52, 12), (47, 1)], [(50, 96), (44, 110), (49, 123)]]
BARK = [(74, 46, 28), (108, 70, 42), (136, 92, 56), (158, 110, 70), (182, 132, 88)]
HOLLOW = [(18, 10, 8), (30, 17, 12), (44, 26, 18), (58, 35, 24)]


def from_paper(picture: Image.Image, keep: list | None = None, gaps: list | None = None) -> Image.Image:
    """Vyřízne kresbu z bílého papíru i s jeho zbytky mezi stonky. keep jsou světlá místa, která na ni patří."""
    pixels = np.array(picture.convert("RGBA"))
    lightness = pixels[..., :3].min(-1).astype(int)
    dull = pixels[..., :3].max(-1) - lightness < 45
    kept = Image.new("L", picture.size, 0)
    for x, y, r in keep or []:
        ImageDraw.Draw(kept).ellipse([x - r, y - r, x + r, y + r], fill=255)
    free = np.array(kept) == 0
    spots, count = ndimage.label((lightness > 246) & free)
    sizes = ndimage.sum(spots > 0, spots, np.arange(count + 1))
    paper = (sizes > 12)[spots] & (spots > 0)
    for x, y in gaps or []:
        paper[y, x] = True
    paper = ndimage.binary_propagation(paper, np.ones((3, 3)), paper | ((lightness > 150) & dull & free))
    pixels[paper, 3] = 0
    cut = biggest_part(without_light_edge(Image.fromarray(pixels), 236, 40))
    return cut.crop(cut.getbbox())


def slit() -> Image.Image:
    """Dutinka v pařezu: prasklé dřevo a v něm tma."""
    picture = canvas(SLIT)
    around, inside = filled(SLIT, AROUND), filled(SLIT, INSIDE)
    # Dřevo kolem nemá obrys, aby splynulo s pařezem.
    paint(picture, around, BARK, bulge=5, ink=0, rough=0.2, seed=5)
    for points in CRACKS:
        stroke(picture, points, 2.4, INK)
    paint(picture, inside, HOLLOW, bulge=16, ink=2.2, rough=0.1, seed=6, shift=-0.2)
    return small(picture)


def lip(picture: Image.Image) -> Image.Image:
    """Dolní okraj štěrbiny, za kterým žížalka stojí."""
    pixels = np.array(picture)
    below = np.zeros(pixels.shape[:2], bool)
    below[78:] = True
    inside = filled(SLIT, INSIDE).reshape(SLIT[1], 4, SLIT[0], 4).mean((1, 3))
    pixels[..., 3] = (pixels[..., 3] * below * (1 - inside)).astype("uint8")
    return Image.fromarray(pixels)


def rim(log: Image.Image) -> Image.Image:
    """Dolní okraj dutého konce, stejně velký obrázek jako kmen, ať na něj přesně sedne."""
    shape = Image.new("L", log.size, 0)
    ImageDraw.Draw(shape).polygon(RIM, fill=255)
    pixels = np.array(log)
    pixels[..., 3] = np.minimum(pixels[..., 3], ndimage.gaussian_filter(np.array(shape).astype(float), 0.7))
    return Image.fromarray(pixels)


def main() -> None:
    log = scaled_to(from_paper(Image.open(SHEET).convert("RGB").crop(CUTS["log"]), MUSHROOM), LOG_WIDTH)
    stump = scaled_to(from_paper(Image.open(PICTURES / "stump_big.png"), gaps=GAPS), STUMP_WIDTH)
    daisy = scaled_to(from_paper(Image.open(PICTURES / "daisy_big.png"), PETALS), DAISY_WIDTH)
    hole = slit()
    enlarged = "Nano Banana (Google), zvětšeno Real-ESRGAN (BSD-3), "
    source = "obrázek zadavatele, kuratka/uploaded/%s"
    save_all({
        "scenery/log": (log, "ležící kmen", source % "zem1.jpeg", enlarged),
        "scenery/log_rim": (rim(log), "okraj dutého konce kmene, kreslí se před žížalkou", "výřez z obrázku scenery/log.png", ""),
        "scenery/stump": (stump, "pařez, veverčina tajná skrýš", source % "zem1.jpeg", enlarged),
        "scenery/stump_open": (scaled_to(opened_stump(stump), STUMP_WIDTH), "otevřený pařez, uvnitř byl srp",
                               "úprava obrázku scenery/stump.png", enlarged),
        "scenery/slit": (hole, "štěrbina v pařezu, ve které bydlí žížalka", "vyrobeno pro hru", ""),
        "scenery/slit_lip": (lip(hole), "dolní okraj štěrbiny, kreslí se před žížalkou", "vyrobeno pro hru", ""),
        "plants/daisy": (with_soft_foot(in_meadow_green(daisy), 0.03, 3), "kopretiny", source % "priroda.jpeg", enlarged),
    }, "tools/make_logs.py")


if __name__ == "__main__":
    main()

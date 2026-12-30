#!/usr/bin/env python3
"""Vyrobí travnatý domeček na spaní do levelu 2: celý obrázek a zvlášť okraj otvoru.

Použití: .venv/bin/python tools/make_nest.py [složka s obrázky, obvykle ../kuratka]
Předloha tools/pictures/grass_nest_big.png je kus obrázku zadavatele kuratka/uploaded/trava2.jpeg
(560, 420, 784, 616) čtyřikrát zvětšený nástrojem Real-ESRGAN.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from painting import blended, save_all
from prepare_pictures import biggest_part, in_meadow_green, without_light_edge, without_light_leftovers

BIG = Path(__file__).resolve().parent / "pictures/grass_nest_big.png"
# Otvor v trávě se roztáhne do šířky, aby se do něj vešla obě kuřátka vedle sebe.
MIDDLE, HALF, WIDER = 452, 175, 1.75
WIDTH = 760
# Kde končí tráva dlaždice a začíná hlína: od rohu k rohu, v bodech předlohy.
EDGE = [(50, 478), (76, 503), (150, 530), (240, 585), (330, 640), (400, 672), (447, 690), (500, 676), (560, 645),
        (650, 600), (740, 545), (818, 505), (850, 478)]
# Přední okraj slámy, za kterým kuřátka leží.
RIM = [(250, 470), (300, 500), (345, 520), (395, 532), (447, 537), (505, 532), (555, 518), (600, 497), (650, 470)]
# Kudy je do domečku vidět, od kraje ke kraji otvoru.
HOLE = [(296, 520), (296, 400), (300, 345), (330, 290), (372, 240), (452, 222), (530, 240), (580, 290), (608, 345),
        (614, 400), (614, 520)]


def widened(picture: Image.Image) -> Image.Image:
    """Roztáhne střed do šířky, kraje nechá, jak jsou. Přechod je plynulý."""
    source = np.arange(picture.width, dtype=float)
    away = np.clip(np.abs(source - MIDDLE) / HALF, 0, 1)
    step = 1 + (WIDER - 1) * (1 - ndimage.gaussian_filter1d((away >= 1).astype(float), 18))
    place = np.cumsum(step)
    wide = np.interp(np.arange(int(place[-1])), place, source)
    pixels = np.array(picture).astype(float)
    left = np.floor(wide).astype(int).clip(0, picture.width - 2)
    share = (wide - left)[None, :, None]
    mixed = pixels[:, left] * (1 - share) + pixels[:, left + 1] * share
    return Image.fromarray(mixed.clip(0, 255).astype("uint8"))


def area(size: tuple[int, int], points: list) -> np.ndarray:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return np.array(mask) > 0


def nest() -> tuple[Image.Image, Image.Image]:
    picture = without_light_edge(Image.open(BIG).convert("RGBA"), white=232, ink=40)
    picture = without_light_leftovers(picture, 196)
    pixels = np.array(picture).astype(float)
    height, width = pixels.shape[:2]
    red, green = pixels[..., 0], pixels[..., 1]
    # Hlína pod trávou zmizí, stébla, která přes ni visí, zůstanou a dole se ztratí v louce.
    edge = np.interp(np.arange(width), *zip(*EDGE))
    under = np.arange(height)[:, None] - edge[None, :]
    soil = ndimage.binary_dilation((red > green + 6) & (under > -32), iterations=3)
    # Sláma je taky hnědá, ta zůstane.
    soil &= ~area((width, height), [(290, 470), (612, 470), (612, 585), (520, 606), (380, 606), (300, 590)])
    pixels[soil | (under > 26), 3] = 0
    pixels[..., 3] *= np.clip((-12 - under) / 30, 0, 1)
    whole = biggest_part(Image.fromarray(pixels.astype("uint8")))
    # Dvě kolečka na trávě vepředu vypadala jako oči.
    whole = blended(whole, area((width, height), [(410, 618), (492, 618), (492, 655), (410, 655)]), 5.0)
    front = np.array(whole).astype(float)
    # Přes kuřátka patří přední okraj slámy a stébla kolem otvoru, ne tmavá stěna za nimi.
    light = np.array(whole)[..., :3].max(-1)
    wall = ndimage.binary_opening(light < 118, iterations=2) | (red > green)
    wall = ndimage.binary_dilation(wall, iterations=3)
    hole = area((width, height), HOLE)
    above = area((width, height), [*RIM, (650, 100), (250, 100)])
    behind = hole & above & (wall | area((width, height), [(296, 400), (614, 400), (614, 540), (296, 540)]))
    behind = biggest(behind)
    front[..., 3] *= 1 - ndimage.gaussian_filter(behind.astype(float), 1.4)
    # Strany zůstanou jen na celém obrázku, jinak by zakryly toho, kdo stojí vedle domečku.
    beside = np.abs(np.arange(width) - MIDDLE)[None, :]
    front[..., 3] *= np.clip((198 - beside) / 16, 0, 1) * np.clip((606 - np.arange(height)[:, None]) / 14, 0, 1)
    whole, front = (in_meadow_green(widened(part)) for part in (whole, Image.fromarray(front.astype("uint8"))))
    box = whole.getbbox()
    size = (WIDTH, round((box[3] - box[1]) * WIDTH / (box[2] - box[0])))
    return whole.crop(box).resize(size, Image.LANCZOS), front.crop(box).resize(size, Image.LANCZOS)


def biggest(mask: np.ndarray) -> np.ndarray:
    spots, count = ndimage.label(mask)
    return ndimage.binary_fill_holes(spots == 1 + int(np.argmax(ndimage.sum(mask, spots, np.arange(1, count + 1)))))


def main() -> None:
    whole, front = nest()
    origin = "obrázek zadavatele, kuratka/uploaded/trava2.jpeg"
    used = "Nano Banana (Google), zvětšeno Real-ESRGAN (BSD-3), "
    save_all({
        "scenery/grass_nest": (whole, "travnatý domeček na spaní", origin, used),
        "scenery/grass_nest_front": (front, "okraj otvoru travnatého domečku, patří před kuřátka", origin, used),
    }, "tools/make_nest.py")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Připraví obrázky zadavatele pro hru: vyřízne je z pozadí a zapíše je do katalogu.

Použití: .venv/bin/python tools/prepare_pictures.py [složka s obrázky, obvykle ../kuratka]
"""
import json
import sys
from collections import deque
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
SOURCE = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT.parent / "kuratka").resolve()

# jméno ve hře: (zdroj, popis, práh pro smazání světlých zbytků pozadí)
PICTURES = {
    "scenery/lantern": ("environment/home/lantern_post", "lucerna na větvi", 0),
    "scenery/mailbox": ("environment/home/mailbox", "poštovní schránka", 0),
    "scenery/hollow_tree": ("objects/hollow_tree", "strom s dutinou, bydlí v něm veverka", 225),
    "scenery/oak": ("environment/trees/oak", "dub", 225),
    "scenery/spruce": ("environment/trees/spruce", "smrk", 0),
    "scenery/willow": ("environment/trees/willow", "vrba", 225),
    "scenery/birch": ("environment/trees/birch", "bříza", 246),
    "scenery/stump": ("environment/zem1/zem1_01", "pařez, veverčina tajná skrýš", 0),
    "scenery/log": ("environment/zem1/zem1_13", "ležící kmen", 0),
    "scenery/rock": ("environment/zem2/zem2_08", "kámen", 0),
    "plants/fern": ("environment/zem1/zem1_12", "kapradí", 0),
    "plants/mushrooms": ("environment/zem2/zem2_17", "houby", 0),
    "scenery/pebble": ("environment/zem2/zem2_10", "malý kámen", 0),
    "plants/leaves": ("environment/zem2/zem2_07", "listová růžice", 175),
    "plants/daisy": ("environment/flowers/daisy", "kopretiny", 0),
    "plants/poppy": ("environment/flowers/poppy", "vlčí mák", 235),
    "plants/bluebell": ("environment/flowers/bluebell", "zvonek", 0),
    "plants/buttercup": ("environment/flowers/buttercup", "pryskyřník", 0),
    "animals/worm": ("characters/worm/frame_00", "žížalka vykukuje z hlíny", 0),
}
# Jetel má v prepared/ useknutý vršek, bere se proto z původního listu: vlevo, nahoře, vpravo a dole v bodech.
CLOVER = (474, 560, 568, 638)
# Kameny mají kolem tmavého obrysu ještě světlou linku z pozadí.
STONES = ("scenery/rock", "scenery/pebble")
# Obrys jednoho oříšku na obrázku hromádky, v bodech zdroje.
ACORN = [(39, 31), (43, 31), (47, 29), (52, 27), (58, 27), (63, 31), (69, 35), (74, 41), (75, 48),
         (73, 54), (68, 58), (60, 59), (52, 56), (46, 56), (42, 52), (41, 45), (42, 37), (39, 35)]
# Korýtko a voda v něm na obrázku krmítka, v bodech zdroje.
TROUGH = [(70.7, 105.3), (106.7, 88.7), (174, 108.7), (172.7, 133), (167, 144), (156.7, 147), (142, 157),
          (129, 157), (128.7, 146), (88.3, 132.7), (85, 138), (75.5, 137), (76, 130.7), (71.5, 120)]
TROUGH_WATER = [(88.5, 106.5), (106.5, 99.5), (154.5, 114.5), (137, 124)]
TOOL = "Nano Banana (Google), výřez tools/prepare_pictures.py"


def biggest_part(picture: Image.Image) -> Image.Image:
    """Nechá jen největší souvislou část, drobné zbytky okolí zahodí."""
    pixels = np.array(picture)
    solid = pixels[..., 3] > 40
    labels = np.zeros(solid.shape, int)
    sizes = [0]
    for start in zip(*np.nonzero(solid)):
        if labels[start]:
            continue
        labels[start] = len(sizes)
        queue, size = deque([start]), 0
        while queue:
            y, x = queue.popleft()
            size += 1
            for spot in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                inside = 0 <= spot[0] < solid.shape[0] and 0 <= spot[1] < solid.shape[1]
                if inside and solid[spot] and not labels[spot]:
                    labels[spot] = len(sizes)
                    queue.append(spot)
        sizes.append(size)
    pixels[labels != int(np.argmax(sizes)), 3] = 0
    return Image.fromarray(pixels)


def without_light_leftovers(picture: Image.Image, limit: int) -> Image.Image:
    """Smaže světlé pozadí, které zůstalo mezi listy, i s jeho okrajem."""
    pixels = np.array(picture)
    lightness = pixels[..., :3].min(-1)
    light = Image.fromarray(((lightness > limit) * 255).astype("uint8"))
    around = np.array(light.filter(ImageFilter.MaxFilter(3))) > 0
    pixels[around & (lightness > limit - 45), 3] = 0
    return Image.fromarray(pixels)


def without_light_edge(picture: Image.Image, white: int = 225, ink: int = 60) -> Image.Image:
    """Odebere bílé pozadí, které po vyříznutí zbylo na kraji. Zastaví se o obrys kresby.

    Body na samém kraji jsou smíchané z obrysu (tmavosti ink) a bílé: bílá se z nich odečte a zprůhlední je.
    """
    pixels = np.pad(np.array(picture), ((1, 1), (1, 1), (0, 0))).astype(float)
    lightness, around = pixels[..., :3].min(-1), np.ones((3, 3), bool)
    empty = pixels[..., 3] < 128
    outside = ndimage.binary_propagation(empty, around, empty | (lightness > white))
    edge = ndimage.binary_dilation(outside, around) & ~outside
    share = np.where(edge, np.clip((255 - lightness) / (255 - ink), 0.1, 1), 1)[..., None]
    pixels[..., :3] = 255 - (255 - pixels[..., :3]) / share
    pixels[..., 3:] *= share
    pixels[outside, 3] = 0
    return Image.fromarray(pixels[1:-1, 1:-1].clip(0, 255).astype("uint8"))


def without_window_to_sky(picture: Image.Image) -> Image.Image:
    """Bílé pozadí, které na domečku zůstalo mezi popínavou květinou a stěnou."""
    pixels = np.array(picture)
    area = pixels[420:505, :60]
    area[area[..., :3].min(-1) > 215, 3] = 0
    return Image.fromarray(pixels)


def in_meadow_green(picture: Image.Image) -> Image.Image:
    """Listy dostanou stejně teplou a světlou zelenou jako louka, květy zůstanou."""
    pixels = np.array(picture).astype(float)
    red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
    share = np.clip((green - np.maximum(red, blue)) / 22.0, 0, 1)[..., None]
    light = pixels[..., :3].mean(-1, keepdims=True) / 255
    meadow = np.array([92, 146, 48]) + (np.array([176, 214, 108]) - np.array([92, 146, 48])) * np.clip((light - 0.2) * 2.0, 0, 1)
    pixels[..., :3] += (meadow * 0.7 + pixels[..., :3] * 0.3 - pixels[..., :3]) * share
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


def with_soft_foot(picture: Image.Image) -> Image.Image:
    """Spodek rostliny se nepravidelně ztratí v trávě, aby nevypadala přilepená."""
    pixels = np.array(picture).astype(float)
    height, width = pixels.shape[:2]
    jitter = np.random.default_rng(width).random(width) * 0.09
    up = 1 - np.arange(height)[:, None] / height
    pixels[..., 3] *= np.clip((up - jitter) / 0.12, 0, 1)
    return Image.fromarray(pixels.astype("uint8"))


def spread_edge_color(picture: Image.Image) -> Image.Image:
    """Barvu okraje roztáhne i do průhledných bodů, jinak má obrázek ve hře světlý lem."""
    pixels = np.array(picture).astype(float)
    known = pixels[..., 3:] > 153
    color = np.where(known, pixels[..., :3], 0.0)
    filled = known.astype(float)
    moves = ((1, 0), (-1, 0), (1, 1), (-1, 1))
    for _ in range(6):
        total = sum(np.roll(color * filled, step, axis) for step, axis in moves)
        count = sum(np.roll(filled, step, axis) for step, axis in moves)
        fresh = (filled == 0) & (count > 0)
        color = np.where(fresh, total / np.maximum(count, 1), color)
        filled = np.where(fresh, 1.0, filled)
    pixels[..., :3] = color
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


def trough() -> tuple[Image.Image, Image.Image]:
    """Prázdné korýtko a k němu stejně velký obrázek vody."""
    feeder = Image.open(SOURCE / "prepared/environment/home/feeder.png").convert("RGBA")
    big = feeder.resize((feeder.width * 3, feeder.height * 3), Image.LANCZOS)

    def part(points: list, blur: float) -> Image.Image:
        shape = Image.new("L", big.size, 0)
        ImageDraw.Draw(shape).polygon([(x * 3, y * 3) for x, y in points], fill=255)
        return shape.filter(ImageFilter.GaussianBlur(blur))

    area = part(TROUGH, 0.7)
    box = area.getbbox()
    # Mezi nohama a u boku je ve zdroji průhledno, i se světlým okrajem pryč.
    solid = feeder.getchannel("A").filter(ImageFilter.MinFilter(3)).resize(big.size, Image.BICUBIC)
    area = ImageChops.darker(area, solid)
    inside, water = part(TROUGH_WATER, 1.5), big.copy()
    water.putalpha(inside)
    empty = big.copy()
    empty.paste((104, 66, 38, 255), mask=inside)
    empty.putalpha(area)
    return empty.crop(box), water.crop(box)


def clover() -> Image.Image:
    sheet = Image.open(SOURCE / "uploaded/zem2.jpeg").convert("RGBA").crop(CLOVER)
    picture = biggest_part(without_light_edge(sheet, 232))
    return with_soft_foot(in_meadow_green(picture.crop(picture.getbbox())))


def acorn() -> Image.Image:
    pile = Image.open(SOURCE / "prepared/objects/acorn_pile.png").convert("RGBA")
    big = pile.resize((pile.width * 2, pile.height * 2), Image.LANCZOS)
    shape = Image.new("L", big.size, 0)
    ImageDraw.Draw(shape).polygon([(x * 2, y * 2) for x, y in ACORN], fill=255)
    big.putalpha(shape.filter(ImageFilter.GaussianBlur(0.7)))
    return big.crop(big.getbbox())


def from_prepared(name: str) -> tuple[Image.Image, str, str]:
    source, description, limit = PICTURES[name]
    path = f"prepared/{source}.png"
    picture = biggest_part(Image.open(SOURCE / path).convert("RGBA"))
    if limit:
        picture = without_light_leftovers(picture, limit)
    picture = picture.crop(picture.getbbox())
    if name.startswith("plants/"):
        picture = with_soft_foot(in_meadow_green(picture))
    if name in STONES:
        picture = without_light_edge(picture)
    return picture, path, description


def main() -> None:
    bowl, water = trough()
    results = {
        "scenery/bowl": (bowl, "prepared/environment/home/feeder.png", "prázdné korýtko pro veverku"),
        "scenery/bowl_water": (water, "prepared/environment/home/feeder.png", "voda do korýtka"),
        "scenery/acorn": (acorn(), "prepared/objects/acorn_pile.png", "jeden oříšek"),
        "plants/clover": (clover(), "uploaded/zem2.jpeg", "jetel"),
    }
    with ProcessPoolExecutor() as workers:
        results |= dict(zip(PICTURES, workers.map(from_prepared, PICTURES)))

    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, path, description) in results.items():
        file = ASSETS / f"{name}.png"
        file.parent.mkdir(parents=True, exist_ok=True)
        spread_edge_color(picture).save(file)
        old = catalog.get(f"{name}.png", {})
        catalog[f"{name}.png"] = {
            "description": description,
            "origin": f"obrázek zadavatele, kuratka/{path}",
            "tool": TOOL,
            "license": "vlastní",
            "date": old.get("date", "2026-12-29"),
            "size": list(picture.size),
        }
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(results)} obrázků.")


if __name__ == "__main__":
    main()

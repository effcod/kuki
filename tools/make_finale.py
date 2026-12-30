#!/usr/bin/env python3
"""Závěr hry: zarámuje fotky vyfocené ve hře, připraví světlo na starou fotografii a tři tóny.

Použití: .venv/bin/python tools/make_finale.py [složka]
Bez složky připraví všechno kromě fotek. Ve složce jsou red.png a rainbow.png z tools/shoot_family_photo.gd. Celé to pouští tools/make_family_photo.sh.
"""
import json
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

from make_egg import RATE, music_box

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
SIDE = 500
# Bílý okraj jako díl šířky, stejný jako FinaleScreen.BORDER.
BORDER = 0.06
INK = (74, 42, 20)
PAPER = (255, 251, 240)
HEROES = {"red": "Juli", "rainbow": "Maja"}
# Obrysy na výřezu, který dělá make_house.py z fotografie na zdi: její plocha, Juli, Maja a máma.
WALL_PHOTO = (248, 238)
PAINTING = ((6, 4), (244, 52), (239, 234), (4, 179))
FIGURES = (
    ((31, 131), (33, 133), (36, 133.5), (35.5, 136), (38, 137.5), (42, 141), (45, 146.5), (46.5, 152), (47.5, 158),
     (45.5, 163), (46.3, 170), (46, 179), (44, 183), (40, 185.5), (25, 182.5), (15, 178.5), (11, 173), (8.5, 165),
     (8, 157), (9, 153.5), (10.5, 153), (13.5, 156.5), (17, 158), (20, 157), (20, 149), (22, 144), (25, 139.5),
     (28, 137), (27, 134.5), (29, 133)),
    ((58.5, 139.5), (62, 138.5), (66, 139.5), (67, 142), (69, 145), (74, 148.5), (78, 154), (79.5, 160), (79.5, 167),
     (78, 170), (79.5, 176), (79.5, 183), (77, 188), (73, 191.5), (66, 193), (57, 191), (50, 188.5), (47, 184),
     (46, 179), (46.5, 172), (46.5, 166), (48, 164.5), (51, 164), (50.5, 158), (51.5, 152), (54, 147), (57, 143)),
    ((150, 66.5), (154, 68.5), (155, 72), (159, 72.5), (162, 76), (164, 80), (163.5, 83.5), (167, 90), (170, 99),
     (171.5, 109), (174, 118), (179, 126), (185, 129.5), (190, 130.5), (197, 128.5), (201, 121), (204, 115.5),
     (208, 113.5), (215, 110.5), (220, 111.5), (221.5, 120), (224.5, 122.5), (225, 131), (226.5, 137), (226, 146),
     (225.2, 152.5), (221.2, 161), (215.8, 166.8), (215, 174.5), (210.3, 183.5), (204.5, 190.8), (196.7, 196.5), (190, 200),
     (184, 199.5), (183.5, 209), (188.5, 211.5), (188.5, 214.5), (183.5, 214), (182, 220.5), (178, 219.5), (177, 216),
     (172, 218.5), (170, 216), (169.5, 212), (170, 206.5), (176.5, 207), (176.5, 199), (169, 198),
     (163, 194), (162, 178), (157, 166), (150, 161), (141, 165), (135, 173), (134, 163), (130, 154), (124, 149),
     (125.5, 138), (129, 126), (132, 117.5), (130.5, 108), (130, 100), (132.8, 88.5), (139, 80.5), (140, 74), (142, 71),
     (145, 72)),
)
# Bílé a žluté kuřátko, za kterými máma stojí. Stejný obrys jako IN_FRONT v make_house.py, jen na výřezu.
IN_FRONT = ((106, 219), (107, 163.5), (108, 157), (111, 152.5), (114.5, 151), (114, 148.5), (116, 147), (118.5, 144.5),
            (120, 147), (122, 148.5), (124, 151.5), (128, 155), (132, 160), (134, 166.5), (135, 171.5), (137.5, 167),
            (142, 164.5), (146.5, 164), (147, 161), (150, 161), (155, 162.5), (154.5, 166.5), (159.5, 171.5), (162, 178),
            (163, 186.5), (162, 192.5), (167, 198.5), (170.5, 202), (169.5, 209), (166, 219))
# Přední zábradlí domečku s rohovým sloupkem na coop.png. V závěru je před mámou, která sedí za ním.
RAIL_AT = (480, 896)
RAIL_SIZE = (546, 296)
RAIL = ((484, 901), (757, 997), (800, 989), (826, 996), (953, 946), (952, 939), (987, 922), (1021, 935),
        (1020, 1045), (1020, 1093), (803, 1187), (484, 1071))
# Tři tóny, každý výš: C, E, G.
TONES = {"tone_1": 72, "tone_2": 76, "tone_3": 79}


def framed(photo: Image.Image) -> Image.Image:
    border = round(SIDE * BORDER)
    inside = SIDE - 2 * border
    paper = Image.new("RGB", (SIDE, SIDE), INK)
    ImageDraw.Draw(paper).rectangle((5, 5, SIDE - 6, SIDE - 6), fill=PAPER)
    # Blesk obraz trochu zesvětlí a zteplí.
    pixels = np.array(photo.convert("RGB").resize((inside, inside), Image.LANCZOS)).astype(float)
    pixels = 255 * (pixels / 255) ** 0.88 * np.array([1.03, 1.0, 0.95])
    paper.paste(Image.fromarray(pixels.clip(0, 255).astype("uint8")), (border, border))
    return paper


def shape(points: tuple, blur: float, size: tuple = WALL_PHOTO) -> Image.Image:
    big = 4
    large = Image.new("L", (size[0] * big, size[1] * big), 0)
    ImageDraw.Draw(large).polygon([(x * big, y * big) for x, y in points], fill=255)
    return large.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur))


def with_halo(area: Image.Image) -> Image.Image:
    """Kolem plochy postavy je slabší okraj, její záře. Kde co začíná, ví photo_light.gdshader."""
    halo = area.filter(ImageFilter.GaussianBlur(5)).point(lambda value: int(value * 0.44))
    return ImageChops.lighter(area, halo)


def lights() -> Image.Image:
    """Barvy říkají, kde kdo je, slabší okraj kolem je záře. Průhlednost je plocha fotografie."""
    channels = [with_halo(shape(points, 0.8)) for points in FIGURES]
    return Image.merge("RGBA", (*channels, shape(PAINTING, 0.8)))


def rail() -> Image.Image:
    left, top = RAIL_AT
    house = Image.open(ASSETS / "scenery/coop.png").convert("RGBA")
    cut = house.crop((left, top, left + RAIL_SIZE[0], top + RAIL_SIZE[1]))
    area = shape(tuple((x - left, y - top) for x, y in RAIL), 0.6, RAIL_SIZE)
    cut.putalpha(ImageChops.multiply(cut.getchannel("A"), area))
    return cut


def main() -> None:
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    entry = {"license": "vlastní", "date": "2026-12-30"}
    pictures = {
        f"scenery/photo_family_{hero}.png": (
            framed(Image.open(Path(sys.argv[1]) / f"{hero}.png")),
            f"nová rodinná fotka, když se hraje za kuřátko {name}: máma, Juli, Maja a vlkův čumák",
            "vyfoceno ve hře z jejích vlastních modelů",
            "tools/make_family_photo.sh",
        )
        for hero, name in HEROES.items()
        if len(sys.argv) > 1
    }
    pictures["scenery/photo_lights.png"] = (
        lights(), "světlo na starou fotografii: kde je Juli (červená), Maja (zelená) a máma (modrá)",
        "vyrobeno pro hru", "tools/make_finale.py",
    )
    pictures["scenery/photo_in_front.png"] = (
        shape(IN_FRONT, 0.6), "kde na staré fotografii sedí kuřátka před mámou", "vyrobeno pro hru", "tools/make_finale.py",
    )
    pictures["scenery/coop_rail.png"] = (
        rail(), "přední zábradlí domečku, v závěru za ním máma spí", "výřez z scenery/coop.png", "tools/make_finale.py",
    )
    for name, (picture, description, origin, tool) in pictures.items():
        picture.save(ASSETS / name)
        catalog[name] = {"description": description, "origin": origin, "tool": tool, **entry, "size": list(picture.size)}
    for name, pitch in TONES.items():
        sound = music_box(((0, pitch), (0.02, pitch - 12)))
        with wave.open(str(ASSETS / f"sounds/home/{name}.wav"), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes((sound / np.abs(sound).max() * 0.6 * 32767).astype("<i2").tobytes())
        catalog[f"sounds/home/{name}.wav"] = {
            "description": "hrací strojek, na staré fotografii se někdo rozzářil", "origin": "vyrobeno pro hru",
            "tool": "tools/make_finale.py", **entry, "size": [round(sound.size / RATE, 2)],
        }
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, obrázky: {len(pictures)}, tóny: {len(TONES)}.")


if __name__ == "__main__":
    main()

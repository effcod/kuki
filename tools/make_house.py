#!/usr/bin/env python3
"""Domeček zblízka: ostřejší obrázek, hnízdo bez malých vajíček a rodinná fotografie (H55, H89, H90).

Použití: .venv/bin/python tools/make_house.py ../kuratka
Předlohy: home_big.png je home.jpeg zvětšený nástrojem Real-ESRGAN, family_photo.png je fotografie
z home.jpeg upravená nástrojem FLUX.2 klein.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT.parent / "kuratka").resolve()
ASSETS = ROOT / "assets"
BIG = 2
# Kde na home_big.png leží levý horní roh domečku vyříznutého v prepare_pictures.py.
CORNER = (20, 132)
# O kolik doleva a dolů je potřeba posunout vyříznutý obrys, aby na home_big.png seděl.
OUTLINE_SHIFT = (2, 4)
# Vajíčka v hnízdě: obrys na home_big.png a místo stejně velkého kusu slámy, který je zakryje.
EGGS = (
    (((665, 797), (687, 787), (713, 782), (743, 778), (767, 787), (771, 810), (769, 821), (753, 823),
      (735, 831), (715, 842), (695, 851), (685, 846), (678, 827), (672, 810)), (768, 802, 815, 831)),
    (((816, 840), (815, 827), (822, 812), (837, 803), (857, 802), (872, 813), (873, 833), (865, 855),
      (861, 856), (843, 850), (823, 846)), (768, 802, 815, 831)),
)
# Plocha fotografie bez rámu: na family_photo.png a na home_big.png (od levého horního rohu doprava).
PAINTING = ((124, 118), (902, 118), (902, 648), (124, 648))
ON_WALL = ((936, 586), (1174, 634), (1169, 816), (934, 761))
# Šesté kuřátko, které na fotografii přebývá: jeho obrys.
SIXTH = (664, 490, 786, 648)
FLOOR = 648
# Kde sedí hrdina, než se vylíhne: střed vajíčka a jeho šířka.
HEROES = {"red": (206, 136), "rainbow": (325, 134)}
RAINBOW = ("#e8453c", "#f59a2e", "#f3cf3a", "#5cb85c", "#3f8fd8", "#8a5cc8")
INK = (74, 42, 20)


def mask_of(size: tuple, points: tuple, blur: float) -> Image.Image:
    large = Image.new("L", (size[0] * 2, size[1] * 2), 0)
    ImageDraw.Draw(large).polygon([(x * 2, y * 2) for x, y in points], fill=255)
    return large.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur))


def empty_nest(house: Image.Image) -> Image.Image:
    for outline, straw in EGGS:
        xs, ys = [x for x, _ in outline], [y for _, y in outline]
        box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
        patch = house.crop(straw).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS)
        layer = house.copy()
        layer.paste(patch, box[:2])
        house = Image.composite(layer, house, mask_of(house.size, outline, 1.2))
    return house


def five_chicks() -> Image.Image:
    """Smaže šesté kuřátko: nahoře za ním pokračuje bříško slepice, dole pozadí."""
    photo = Image.open(SOURCE / "uploaded/family_photo.png").convert("RGB")
    left, top, right, bottom = SIXTH
    layer = photo.copy()
    draw = ImageDraw.Draw(layer)
    draw.rectangle((left - 12, top - 4, right, bottom - 1), fill=photo.getpixel((820, 600)))
    # Bříško dole tmavne stejně jako na zbytku slepice.
    belly = [(640, 440), (800, 440), (800, 530), (774, 562), (740, 592), (700, 614), (650, 626)]
    shape = Image.new("L", photo.size, 0)
    ImageDraw.Draw(shape).polygon(belly, fill=255)
    down = np.clip((np.arange(photo.height) - 440) / 180, 0, 1)[:, None, None]
    cream = np.array([251, 230, 194]) * (1 - down) + np.array([222, 178, 130]) * down
    shade = Image.fromarray(np.broadcast_to(cream, (photo.height, photo.width, 3)).astype("uint8"))
    layer.paste(shade, mask=shape)
    draw.line(belly[2:], fill=INK, width=4, joint="curve")
    # Páté kuřátko zůstane před ním, obrys jeho křídla se drží o kousek dál než okraj toho šestého.
    fifth = [(664, 480), (664, 584), (684, 596), (680, 616), (668, 634), (668, 652), (560, 652), (560, 480)]
    hide = mask_of(photo.size, ((655, 486), (783, 486), (783, FLOOR + 20), (655, FLOOR + 20)), 5)
    hide.paste(0, mask=mask_of(photo.size, tuple(fifth), 0.8))
    hide.paste(0, (0, FLOOR, photo.width, photo.height))
    return Image.composite(layer, photo, hide)


def with_egg(photo: Image.Image, hero: str) -> Image.Image:
    middle, width = HEROES[hero]
    height = int(width * 1.27)
    left, top = middle - width // 2, FLOOR - height + 4
    behind = photo.copy()
    draw = ImageDraw.Draw(behind)
    if hero == "red":
        draw.rectangle((130, 484, 262, FLOOR - 1), fill=photo.getpixel((150, 480)))
        draw.polygon([(262, 470), (290, 470), (290, FLOOR), (276, FLOOR), (268, 540)], fill=photo.getpixel((300, 470)))
        # Vedlejší kuřátko zůstane celé.
        neighbor = [(272, 480), (400, 480), (400, 652), (262, 652), (262, 600), (276, 575)]
        behind = Image.composite(photo, behind, mask_of(photo.size, tuple(neighbor), 1.0))
    else:
        draw.rectangle((268, 548, 384, FLOOR - 1), fill=photo.getpixel((420, 470)))
        neighbor = [(384, 500), (500, 500), (500, 652), (372, 652), (372, 590), (390, 565)]
        behind = Image.composite(photo, behind, mask_of(photo.size, tuple(neighbor), 1.0))
    big = 4
    egg = Image.new("RGBA", (width * big, height * big))
    y, x = np.mgrid[0:height * big, 0:width * big]
    u, v = x / (width * big) * 2 - 1, y / (height * big) * 2 - 1
    # Nahoře je vajíčko užší než dole.
    inside = np.sqrt((u / (1 + 0.16 * v)) ** 2 + v ** 2)
    light = np.clip(1.06 - 0.3 * np.hypot(u + 0.3, v + 0.35) ** 1.6, 0.6, 1.0)[..., None]
    pixels = np.array([255, 241, 214]) * light
    random = np.random.default_rng(4)
    colors = RAINBOW if hero == "rainbow" else ("#d9402f",)
    for i in range(26):
        a, b, size = random.uniform(-0.85, 0.85), random.uniform(-0.85, 0.85), random.uniform(0.07, 0.15)
        spot = np.hypot(u - a, v - b) < size
        color = np.array([int(colors[i % len(colors)][j:j + 2], 16) for j in (1, 3, 5)])
        pixels[spot] = pixels[spot] * 0.15 + color * light[spot] * 0.85
    pixels[inside > 0.945] = INK
    alpha = np.clip((0.995 - inside) * width * big / 2, 0, 1) * 255
    egg = Image.fromarray(np.dstack([pixels, alpha]).clip(0, 255).astype("uint8"))
    egg = egg.resize((width, height), Image.LANCZOS)
    behind.paste(egg, (left, top), egg)
    frame = Image.open(SOURCE / "uploaded/family_photo.png").convert("RGB")
    behind.paste(frame.crop((0, FLOOR, frame.width, frame.height)), (0, FLOOR))
    return behind


def hang(photo: Image.Image, house: Image.Image) -> Image.Image:
    """Natočí fotografii na šikmou stěnu a nechá na ni padat světlo z domečku."""
    rows, wanted = [], []
    for (x, y), (u, v) in zip(ON_WALL, PAINTING):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        wanted += [u, v]
    warp = np.linalg.solve(np.array(rows, float), np.array(wanted, float))
    small = photo.filter(ImageFilter.GaussianBlur(1.0))
    turned = small.transform(house.size, Image.PERSPECTIVE, tuple(warp), Image.BICUBIC)
    warm = Image.fromarray((np.array(turned) * np.array([1.0, 0.985, 0.95])).astype("uint8"))
    return Image.composite(warm, house, mask_of(house.size, ON_WALL, 0.7))


def main() -> None:
    painted = Image.open(SOURCE / "uploaded/home_big.png").convert("RGB")
    plain = Image.open(SOURCE / "uploaded/home.jpeg").convert("RGB").crop((56, 24, 824, 732))
    # Zvětšení přidá ostrost, původní obrázek drží jemnou kresbu slámy a dek.
    house = empty_nest(Image.blend(painted, plain.resize(painted.size, Image.LANCZOS), 0.35))
    cut = Image.open(SOURCE / "prepared/environment/home/coop.png").convert("RGBA")
    sys.argv = [sys.argv[0], str(SOURCE)]
    import prepare_pictures as pictures

    cut = pictures.without_window_to_sky(pictures.biggest_part(cut))
    cut = cut.crop(cut.getbbox())
    outline = cut.getchannel("A").resize((cut.width * BIG, cut.height * BIG), Image.LANCZOS)
    # Obrys o kousek větší než domeček na správné místo, bílou kolem odebere without_light_edge.
    left, down = OUTLINE_SHIFT
    alpha = np.pad(np.array(outline.filter(ImageFilter.MaxFilter(7))), ((down, 0), (0, left)), "edge")[:-down, left:]
    frame = (*CORNER, CORNER[0] + outline.width, CORNER[1] + outline.height)
    xs, ys = [x for x, _ in ON_WALL], [y for _, y in ON_WALL]
    photo_box = (min(xs) - 4, min(ys) - 4, max(xs) + 4, max(ys) + 4)
    photo = five_chicks()
    coop = hang(photo, house).crop(frame).convert("RGBA")
    # Čistě bílé je na předloze jen pozadí, i to uzavřené v korouhvičce a mezi stonky.
    alpha[np.array(painted.crop(frame)).min(-1) > 252] = 0
    coop.putalpha(Image.fromarray(alpha))
    coop = pictures.without_light_edge(coop)
    results = {"scenery/coop": (pictures.spread_edge_color(coop), "domeček kuřátek s fotografií celé rodiny")}
    for hero in HEROES:
        evening = hang(with_egg(photo, hero), house).crop(photo_box)
        results[f"scenery/photo_{hero}"] = (evening, "fotografie večer, kdy je hrdina ještě ve vajíčku")
    print("fotografie na domečku:", photo_box[0] - CORNER[0], photo_box[1] - CORNER[1], coop.size)

    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, description) in results.items():
        picture.save(ASSETS / f"{name}.png")
        catalog[f"{name}.png"] = {
            "description": description, "origin": "obrázek zadavatele, kuratka/uploaded/home.jpeg",
            "tool": "Real-ESRGAN (BSD-3), FLUX.2 klein (Apache 2.0), tools/make_house.py",
            "license": "vlastní", "date": "2026-12-29", "size": list(picture.size),
        }
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()

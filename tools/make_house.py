#!/usr/bin/env python3
"""Domeček zblízka: ostřejší obrázek, hnízdo bez malých vajíček a rodinná fotografie (H55, H89, H90, H331).

Použití: .venv/bin/python tools/make_house.py ../kuratka
Předlohy: home_big.png je home.jpeg zvětšený nástrojem Real-ESRGAN, family_photo.png je fotografie
z home.jpeg upravená nástrojem FLUX.2 klein. mother_clean.png je táž slepice celá, i s bříškem a nohama.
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
# Obrys šestého kuřátka, které na fotografii přebývá, i s dolním okrajem slepice vpravo od něj.
SIXTH = ((656, 660), (656, 560), (661, 528), (672, 510), (690, 501), (694, 488), (730, 488), (740, 506), (800, 498),
         (830, 498), (830, 600), (796, 660))
# Prázdný kousek pozadí vpravo od něj: odkud a kam.
BESIDE = (836, 866)
# Kuřátka, která na fotografii sedí před slepicí: bílé a žluté.
IN_FRONT = ((470, 652), (470, 530), (474, 510), (484, 494), (495, 487), (493, 480), (500, 474), (507, 465), (512, 472),
            (520, 474), (526, 483), (540, 490), (553, 502), (560, 520), (563, 535), (571, 520), (585, 509), (601, 504),
            (601, 496), (612, 493), (628, 494), (627, 506), (643, 518), (652, 535), (655, 560), (653, 578), (670, 592),
            (681, 600), (678, 622), (668, 652))
# Slepice, jak je na fotografii vidět nad kuřátky.
MOTHER_TOP = ((526, 490), (526, 475), (530, 441), (541, 404), (555, 377), (549, 348), (547, 325), (555, 291), (574, 266),
              (573, 244), (579, 234), (589, 235), (605, 215), (618, 219), (622, 228), (634, 228), (644, 236), (651, 246),
              (650, 257), (661, 274), (672, 298), (677, 326), (686, 351), (702, 371), (722, 378), (738, 378), (760, 367),
              (772, 343), (781, 325), (794, 317), (816, 304), (832, 304), (837, 327), (847, 333), (849, 357), (854, 373),
              (850, 400), (848, 419), (836, 444), (817, 469), (811, 490))
# Od jaké výšky je slepice z mother_clean.png a kde na něm leží bod fotografie: měřítko a posun.
MOTHER_FROM = (468, 486)
MOTHER_FIT = (2.061, -914.7, 2.067, -400.2)
# Nohy na mother_clean.png: kde pod bříškem začínají. Posunou se nahoru, aby stála na dolním okraji rámu.
LEGS = ((380, 432, 803), (528, 582, 813))
LEGS_UP = 36
# Levá noha patří celá za žluté kuřátko, jinak jí při skoku za ním vykoukne jen prst.
BETWEEN_LEGS = 460
LEFT_LEG_AWAY = 28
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


def whole_mother(photo: Image.Image) -> Image.Image:
    """Celá slepice na místě, kde na fotografii je. Co zakrývají kuřátka, doplní předloha 3D modelu mámy."""
    clean = Image.open(SOURCE / "uploaded/mother_clean.png").convert("RGBA")
    body = np.array(clean)
    for left, right, top in LEGS:
        body[top:, left:right, 3] = 0
    body[max(top for _, _, top in LEGS) + 6:, :, 3] = 0
    legs = np.where((np.arange(clean.height) < LEGS[0][2])[:, None, None] | (body[..., 3:] > 0), 0, np.array(clean))
    legs[:, :BETWEEN_LEGS] = np.roll(legs[:, :BETWEEN_LEGS], -LEFT_LEG_AWAY, axis=1)
    legs = np.roll(legs, -LEGS_UP, axis=0).astype("uint8")
    clean = Image.alpha_composite(Image.fromarray(legs), Image.fromarray(body))
    wide, left, high, top = MOTHER_FIT
    lower = clean.transform(photo.size, Image.AFFINE, (wide, 0, left, 0, high, top), Image.BICUBIC)
    upper = photo.convert("RGBA")
    upper.putalpha(mask_of(photo.size, MOTHER_TOP, 0.8))
    start, end = MOTHER_FROM
    down = np.clip((np.arange(photo.height) - start) / (end - start), 0, 1)[:, None] * np.ones(photo.width) * 255
    return Image.composite(lower, upper, Image.fromarray(down.astype("uint8")))


def five_chicks(mother: Image.Image) -> Image.Image:
    """Smaže šesté kuřátko: za ním je zbytek slepice a pozadí."""
    photo = Image.open(SOURCE / "uploaded/family_photo.png").convert("RGB")
    # Pozadí za ním je v každé výšce takové jako kousek vpravo.
    left, right = BESIDE
    rows = np.array(photo)[:, left:right].mean(1, keepdims=True)
    layer = Image.fromarray(np.broadcast_to(rows, (photo.height, photo.width, 3)).astype("uint8"))
    layer.paste(mother, mask=mother)
    hide = mask_of(photo.size, SIXTH, 2)
    # Páté kuřátko zůstane před slepicí.
    hide.paste(0, mask=mask_of(photo.size, IN_FRONT, 0.8))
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


def on_wall(photo: Image.Image, size: tuple) -> Image.Image:
    """Natočí obrázek z fotografie na šikmou stěnu a nechá na něj padat světlo z domečku."""
    rows, wanted = [], []
    for (x, y), (u, v) in zip(ON_WALL, PAINTING):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        wanted += [u, v]
    warp = np.linalg.solve(np.array(rows, float), np.array(wanted, float))
    small = photo.filter(ImageFilter.GaussianBlur(1.0))
    turned = small.transform(size, Image.PERSPECTIVE, tuple(warp), Image.BICUBIC)
    light = [1.0, 0.985, 0.95, 1.0][:len(turned.getbands())]
    return Image.fromarray((np.array(turned) * np.array(light)).astype("uint8"), turned.mode)


def hang(photo: Image.Image, house: Image.Image) -> Image.Image:
    return Image.composite(on_wall(photo, house.size), house, mask_of(house.size, ON_WALL, 0.7))


def main() -> None:
    painted = Image.open(SOURCE / "uploaded/home_big.png").convert("RGB")
    plain = Image.open(SOURCE / "uploaded/home.jpeg").convert("RGB").crop((56, 24, 824, 732))
    # Zvětšení přidá ostrost, původní obrázek drží jemnou kresbu slámy a dek.
    house = empty_nest(Image.blend(painted, plain.resize(painted.size, Image.LANCZOS), 0.35))
    cut = Image.open(SOURCE / "prepared/environment/home/coop.png").convert("RGBA")
    sys.argv = [sys.argv[0], str(SOURCE)]
    import prepare_pictures as pictures
    from make_finale import with_halo

    cut = pictures.without_window_to_sky(pictures.biggest_part(cut))
    cut = cut.crop(cut.getbbox())
    outline = cut.getchannel("A").resize((cut.width * BIG, cut.height * BIG), Image.LANCZOS)
    # Obrys o kousek větší než domeček na správné místo, bílou kolem odebere without_light_edge.
    left, down = OUTLINE_SHIFT
    alpha = np.pad(np.array(outline.filter(ImageFilter.MaxFilter(7))), ((down, 0), (0, left)), "edge")[:-down, left:]
    frame = (*CORNER, CORNER[0] + outline.width, CORNER[1] + outline.height)
    xs, ys = [x for x, _ in ON_WALL], [y for _, y in ON_WALL]
    photo_box = (min(xs) - 4, min(ys) - 4, max(xs) + 4, max(ys) + 4)
    mother = whole_mother(Image.open(SOURCE / "uploaded/family_photo.png").convert("RGB"))
    photo = five_chicks(mother)
    coop = hang(photo, house).crop(frame).convert("RGBA")
    # Čistě bílé je na předloze jen pozadí, i to uzavřené v korouhvičce a mezi stonky.
    alpha[np.array(painted.crop(frame)).min(-1) > 252] = 0
    coop.putalpha(Image.fromarray(alpha))
    coop = pictures.without_light_edge(coop)
    results = {"scenery/coop": (pictures.spread_edge_color(coop), "domeček kuřátek s fotografií celé rodiny")}
    for hero in HEROES:
        evening = hang(with_egg(photo, hero), house).crop(photo_box)
        results[f"scenery/photo_{hero}"] = (evening, "fotografie večer, kdy je hrdina ještě ve vajíčku")
    # V závěru z fotografie vyskočí celá. Průhlednost drží i záři kolem ní, stejně jako photo_lights.
    whole = on_wall(mother.convert("RGBa"), house.size).convert("RGBA").crop(photo_box)
    alpha = with_halo(whole.getchannel("A"))
    whole = pictures.spread_edge_color(whole)
    whole.putalpha(alpha)
    results["scenery/photo_mother"] = (whole, "máma ze staré rodinné fotografie, celá i s bříškem a nohama")
    print("fotografie na domečku:", photo_box[0] - CORNER[0], photo_box[1] - CORNER[1], coop.size)

    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, description) in results.items():
        picture.save(ASSETS / f"{name}.png")
        catalog[f"{name}.png"] = {
            "description": description, "origin": "obrázky zadavatele, kuratka/uploaded/home.jpeg a mother_clean.png",
            "tool": "Real-ESRGAN (BSD-3), FLUX.2 klein (Apache 2.0), tools/make_house.py",
            "license": "vlastní", "date": "2026-12-30", "size": list(picture.size),
        }
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()

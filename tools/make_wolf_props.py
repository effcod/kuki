#!/usr/bin/env python3
"""Vyrobí věci do levelu 2 a 3: spadané listí, past na vlka, prut, splávek, rybu a vlčí pelíšek.

Použití: .venv/bin/python tools/make_wolf_props.py [složka s obrázky, obvykle ../kuratka]
Předloha forest_big.png jsou kusy obrázků zadavatele zvětšené nástrojem Real-ESRGAN.
"""
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

from make_forest_props import tinted
from prepare_pictures import without_light_leftovers
from painting import (SCALE, band, blended, canvas, cut_out, filled, glow, grain, oval, paint, part_of, save_all, scaled_to,
                      small, stroke)

STEEL = [(44, 48, 60), (86, 93, 106), (138, 146, 157), (186, 193, 199), (228, 232, 232)]
WOOD = [(70, 42, 24), (112, 72, 42), (150, 102, 60), (186, 136, 84), (214, 168, 112)]
RED = [(110, 26, 26), (168, 42, 36), (212, 66, 50), (238, 112, 84), (252, 170, 140)]
WHITE = [(150, 140, 136), (196, 188, 180), (228, 222, 212), (246, 242, 234), (255, 253, 248)]
FISH_BACK = [(28, 62, 84), (44, 96, 120), (74, 136, 156), (120, 178, 188), (176, 216, 214)]
FISH_FIN = [(120, 48, 30), (176, 78, 44), (218, 116, 62), (240, 158, 94), (252, 200, 140)]

STRAW = [(120, 72, 28), (170, 114, 48), (208, 154, 74), (234, 188, 104), (248, 216, 140)]
# Hnízdo na předloze má 260 × 168 bodů po zmenšení na čtvrtinu: vajíčka a pírka, která se zamalují.
NEST = (260, 168)
EGGS = (((61, 70), (60, 60), (65, 53.5), (74, 53.5), (83, 61), (87, 67), (96, 67), (106, 73), (106, 83), (99, 90), (92, 90.5),
         (84, 84), (72, 80), (63, 74)),
        ((151, 88), (150, 79), (158, 70), (170, 68.5), (177, 72), (181, 62), (192, 55), (202, 55), (207.5, 64), (205, 74),
         (195, 81), (182, 82), (172, 86), (164, 90)))
FEATHERS = (((52, 34), (51, 18), (54, 8), (64, 10), (76, 20), (86, 31), (94, 38), (95, 41), (106, 42), (105, 46), (94, 47),
             (87, 50), (75, 49), (62, 40)),
            ((174, 50), (173, 45), (181, 42), (184, 36), (186, 26), (195, 22), (202, 14), (212, 6), (219, 12), (219, 26),
             (214, 34), (200, 45), (196, 51), (184, 51)))
# Volné listy na předloze: levý horní a pravý dolní roh.
LEAVES = ((126, 82, 280, 212), (20, 88, 124, 180), (202, 36, 320, 98), (222, 170, 338, 248), (418, 198, 536, 250),
          (58, 200, 164, 250), (280, 100, 350, 158), (416, 26, 770, 246))
PILE = (236, 160)
BED_WIDTH = 340

# Past: všechny tři obrázky mají stejné plátno, aby se dala prohodit bez poskočení.
TRAP = (176, 112)
TRAP_MIDDLE = (76, 72)


def arc(rx: float, ry: float, start: float, end: float, middle: tuple = TRAP_MIDDLE, count: int = 11) -> list:
    angles = np.radians(np.linspace(start, end, count))
    return [(middle[0] + np.cos(a) * rx, middle[1] + np.sin(a) * ry) for a in angles]


def jaw(picture: Image.Image, points: list, teeth: list, thick: float, dark: float = 0.0) -> None:
    """Čelist: ocelový oblouk a špičaté zuby. teeth jsou dvojice pata a špička."""
    size = TRAP
    for (ax, ay), (bx, by) in teeth:
        away = np.array([-(by - ay), bx - ax]) / (np.hypot(bx - ax, by - ay) + 1e-9) * 5.0
        tooth = filled(size, [(ax + away[0], ay + away[1]), (bx, by), (ax - away[0], ay - away[1])], smooth=False)
        paint(picture, tooth, STEEL, bulge=3, ink=1.1, shift=0.08 - dark)
    paint(picture, band(size, points, [thick, thick * 1.1, thick]), STEEL, bulge=thick / 2, ink=1.3, shift=-dark)


def chain(picture: Image.Image) -> None:
    """Řetěz a kolík zatlučený v zemi, vpravo od pasti."""
    peg = band(TRAP, [(161, 70), (158, 98)], [9, 7])
    paint(picture, peg, WOOD, bulge=4, ink=1.3, strokes=grain(peg.shape, 8, 0.8, 85, 4), rough=0.25)
    paint(picture, oval(TRAP, 161, 69, 6.4, 4.2), WOOD, bulge=5, ink=1.2, shift=0.12)
    links = [(121, 82), (129, 86), (137, 88.5), (145, 88), (152, 85)]
    for i, (x, y) in enumerate(links):
        ring = oval(TRAP, x, y, 5.6, 3.4 if i % 2 else 2.2, 0.35 - 0.2 * i)
        hole = oval(TRAP, x, y, 2.8, 1.0 if i % 2 else 0.2, 0.35 - 0.2 * i)
        paint(picture, ring & ~hole, STEEL, bulge=1.8, ink=0.8)


def spring(picture: Image.Image, side: int) -> None:
    """Pero pasti: plochá smyčka po straně."""
    x, y = TRAP_MIDDLE
    loop = filled(TRAP, [(x + side * 36, y - 5), (x + side * 56, y - 8), (x + side * 66, y + 2), (x + side * 55, y + 10),
                         (x + side * 36, y + 8)])
    hole = filled(TRAP, [(x + side * 42, y), (x + side * 53, y - 2), (x + side * 59, y + 2), (x + side * 53, y + 5),
                         (x + side * 42, y + 4)])
    paint(picture, loop & ~hole, STEEL, bulge=3, ink=1.3, shift=-0.05)


def base(picture: Image.Image) -> None:
    """Spodní obruč pasti s oběma pery a řetězem."""
    chain(picture)
    spring(picture, -1)
    spring(picture, 1)
    x, y = TRAP_MIDDLE
    paint(picture, oval(TRAP, x, y + 3, 42, 19) & ~oval(TRAP, x, y + 2, 35, 13), STEEL, bulge=3, ink=1.3, shift=-0.14)


def trap_back() -> Image.Image:
    """Zadní půlka sklapnuté pasti: spodek a zadní čelist. Noha vlka patří před ni."""
    picture = canvas(TRAP)
    base(picture)
    ring = arc(37, 47, 188, 352, (TRAP_MIDDLE[0], TRAP_MIDDLE[1] - 5))
    teeth = [((x, y), (TRAP_MIDDLE[0] + (x - TRAP_MIDDLE[0]) * 0.72, y + 17)) for x, y in ring[2:-2]]
    jaw(picture, ring, teeth, 9, dark=0.16)
    return small(picture)


def trap_front() -> Image.Image:
    """Přední čelist sklapnuté pasti, zakryje spodek vlčí nohy."""
    picture = canvas(TRAP)
    ring = arc(39, 32, 184, 356, (TRAP_MIDDLE[0], TRAP_MIDDLE[1] + 8))
    teeth = [((x, y), (TRAP_MIDDLE[0] + (x - TRAP_MIDDLE[0]) * 0.94, y - 18)) for x, y in ring[2:-2]]
    jaw(picture, ring, teeth, 10.5)
    x, y = TRAP_MIDDLE
    for side in (-1, 1):
        paint(picture, oval(TRAP, x + side * 38, y + 7, 6, 6), STEEL, bulge=4, ink=1.3, shift=0.05)
        paint(picture, oval(TRAP, x + side * 38, y + 7, 2, 2), STEEL, bulge=2, ink=0.8, shift=-0.3)
    return small(picture)


def trap_open() -> Image.Image:
    """Otevřená past: čelisti leží na zemi, uprostřed je nášlapná destička."""
    picture = canvas(TRAP)
    base(picture)
    x, y = TRAP_MIDDLE
    back, front = arc(47, 27, 184, 356), arc(47, 27, 4, 176)
    jaw(picture, back, [((a, b), (a + (a - x) * 0.05, b - 15)) for a, b in back[1:-1]], 8.5, dark=0.08)
    paint(picture, band(TRAP, [(x - 36, y + 2), (x + 36, y + 2)], [5, 5]), STEEL, bulge=2.5, ink=1.1, shift=-0.1)
    paint(picture, oval(TRAP, x, y + 1, 14, 8), STEEL, bulge=5, ink=1.3, shift=0.05)
    jaw(picture, front, [((a, b), (a + (a - x) * 0.05, b - 16)) for a, b in front[1:-1]], 9.5)
    for side in (-1, 1):
        paint(picture, oval(TRAP, x + side * 47, y, 5.5, 5.5), STEEL, bulge=4, ink=1.3, shift=0.05)
    return small(picture)


def rod() -> Image.Image:
    """Prut z keře: vlevo dole držadlo ovázané provázkem, vpravo nahoře špička s vlascem."""
    size = (236, 100)
    picture = canvas(size)
    line = [(8, 88), (70, 66), (140, 42), (196, 21), (226, 8)]
    wood = band(size, line, [10, 8.6, 6.8, 4.8, 3.2])
    paint(picture, wood, WOOD, bulge=4, ink=1.3, strokes=grain(wood.shape, 9, 0.7, -21, 3), rough=0.22)
    for x, y, turn in ((92, 58.5, 0.4), (150, 38, -0.3)):
        paint(picture, oval(size, x, y, 4.4, 4.0, turn), WOOD, bulge=4, ink=1.0, shift=-0.04)
    string = [(150, 128, 100), (196, 176, 142), (228, 212, 180), (246, 236, 212)]
    for i in range(7):
        x, y = 24 + i * 4.3, 82.4 - i * 1.52
        paint(picture, band(size, [(x - 2.6, y - 5.2), (x + 1.6, y + 5.4)], [3.6, 3.6]), string, bulge=1.8, ink=0.7)
    for i in range(3):
        x, y = 207 + i * 3.2, 16.6 - i * 1.4
        paint(picture, band(size, [(x - 1, y - 2.8), (x + 0.8, y + 2.8)], [2.6, 2.6]), string, bulge=1.3, ink=0.6)
    return small(picture)


def bobber() -> Image.Image:
    """Splávek: spodní třetina patří pod hladinu."""
    size = (48, 70)
    picture = canvas(size)
    paint(picture, band(size, [(27, 4), (24.5, 22)], [3.6, 3.6]), RED, bulge=1.8, ink=1.0)
    paint(picture, band(size, [(23, 56), (22, 66)], [4.4, 3.4]), WOOD, bulge=2, ink=1.0)
    body = filled(size, [(24.5, 17), (36, 24), (40.5, 37), (35, 51), (23, 59), (11, 51), (7, 37), (13, 23)])
    paint(picture, body, WHITE, bulge=17, ink=1.6, rough=0.05)
    top = body & filled(size, [(2, 0), (46, 0), (46, 36), (36, 40), (23, 41.5), (11, 39), (2, 35)])
    lines = canvas(size)
    paint(lines, body, RED, bulge=17, ink=1.6, rough=0.05)
    picture.paste(lines, mask=Image.fromarray((top * 255).astype("uint8")))
    stroke(picture, [(8, 37.5), (16, 40.5), (24, 41.4), (32, 40.7), (39.5, 38)], 1.5, (60, 30, 24), body)
    glow(picture, oval(size, 17, 27, 2.6, 5, 0.5) & body, (255, 240, 230, 230), 0.8)
    return small(picture)


def fish() -> Image.Image:
    """Ryba hlavou doprava."""
    size = (124, 78)
    picture = canvas(size)
    tail = filled(size, [(31, 37), (20, 25), (6, 13), (8, 28), (14, 38), (7, 49), (5, 65), (20, 54), (31, 43)])
    paint(picture, tail, FISH_FIN, bulge=8, ink=1.6, strokes=grain(tail.shape, 7, 0.8, 0, 6), rough=0.2)
    back_fin = filled(size, [(46, 24), (50, 9), (62, 4), (74, 8), (84, 20), (66, 26)])
    paint(picture, back_fin, FISH_FIN, bulge=8, ink=1.6, strokes=grain(back_fin.shape, 6, 0.8, 75, 7), rough=0.2)
    for fin in ([(50, 54), (46, 68), (55, 71), (64, 58)], [(76, 56), (76, 67), (84, 67), (88, 54)]):
        paint(picture, filled(size, fin), FISH_FIN, bulge=5, ink=1.5)
    body = filled(size, [(26, 40), (38, 28), (56, 19), (78, 17), (98, 23), (113, 34), (117, 41), (110, 49), (94, 58),
                         (74, 62), (54, 58), (38, 50)])
    paint(picture, body, FISH_BACK, bulge=20, ink=1.7, rough=0.08)
    belly = filled(size, [(24, 44), (42, 45), (64, 47), (90, 47), (120, 44), (112, 62), (80, 70), (40, 62)])
    glow(picture, belly & body, (246, 238, 212, 225), 3)
    scales = body & filled(size, [(34, 36), (52, 25), (78, 22), (86, 40), (80, 52), (52, 52)])
    for row in range(5):
        for column in range(7):
            x, y = 40 + column * 7.4 + (row % 2) * 3.7, 27 + row * 6
            stroke(picture, [(x - 2.4, y - 3), (x + 1.6, y - 1.4), (x + 1.6, y + 1.4), (x - 2.4, y + 3)], 0.9, (24, 62, 80, 130), scales)
    stroke(picture, [(90, 23), (85.5, 33), (86, 44), (91, 54)], 1.6, (36, 40, 46, 210), body)
    paint(picture, filled(size, [(80, 43), (70, 41), (62, 46), (66, 52), (76, 51)]), FISH_FIN, bulge=5, ink=1.3)
    paint(picture, oval(size, 101, 34, 5.6, 6), WHITE, bulge=6, ink=1.2, shift=0.2)
    paint(picture, oval(size, 102.2, 34.6, 3.2, 3.8), [(24, 16, 14), (40, 28, 24)], bulge=3, ink=0)
    paint(picture, oval(size, 103.2, 33, 1.2, 1.3), [(255, 255, 255), (255, 255, 255)], bulge=1, ink=0)
    stroke(picture, [(116, 43), (110, 45), (105, 44)], 1.5, (46, 28, 18), body)
    glow(picture, oval(size, 97, 44, 3.5, 2.2) & body, (240, 130, 110, 150), 1)
    glow(picture, filled(size, [(52, 25), (74, 20), (92, 24), (74, 24)]) & body, (226, 246, 240, 150), 1)
    return small(picture)


def single_leaves() -> list[Image.Image]:
    """Jednotlivé listy z předlohy, první je javorový, poslední celý chomáč."""
    sheet = without_light_leftovers(cut_out("leaves"), 200)
    parts = []
    for box in LEAVES:
        part = sheet.crop(box)
        spots, _ = ndimage.label(np.array(part.getchannel("A")) > 60)
        largest = np.argmax(np.bincount(spots.ravel())[1:]) + 1
        near = ndimage.binary_dilation(spots == largest, iterations=2)
        part.putalpha(Image.fromarray((np.array(part.getchannel("A")) * near).astype("uint8")))
        parts.append(part.crop(part.getbbox()))
    return parts


def leaf_pile() -> Image.Image:
    """Hromada spadaného listí, oblá nahoře a širší dole."""
    random = np.random.default_rng(8)
    *singles, heap = single_leaves()
    size, twice = PILE, 2
    pile = Image.new("RGBA", (size[0] * twice, size[1] * twice), (*STRAW[0], 0))
    places = []
    for row in range(8):
        down = row / 7
        half = 32 + 46 * down**0.75
        for x in np.linspace(-half, half, 4 + row):
            places.append((x + random.uniform(-4, 4), 36 + down * 74 + 10 * (x / half) ** 2 * (1 - down) + random.uniform(-3, 3), down))
    for number, (x, y, down) in enumerate(places):
        kind = 0 if number % 2 == 0 else int(random.integers(1, len(singles)))
        leaf = heap if number % 9 == 4 else singles[kind]
        width = (96 if leaf is heap else 52 if kind == 0 else 44) * random.uniform(0.9, 1.1) * twice
        leaf = scaled_to(leaf, width).rotate(random.uniform(-70, 70) if leaf is not heap else random.uniform(-25, 25),
                                             Image.BICUBIC, expand=True)
        # Vzadu a u země je hromada ve stínu, uprostřed nahoře na ni svítí.
        shine = 0.78 + 0.28 * np.sin(np.pi * min(1.0, 0.25 + down * 0.75)) - 0.0012 * abs(x - 10)
        warm = random.uniform(-0.05, 0.05)
        leaf = tinted(leaf, (shine + warm, shine * 0.98 - warm, shine * 0.94))
        at = (round((size[0] / 2 + x) * twice - leaf.width / 2), round(y * twice - leaf.height / 2))
        shade = Image.new("RGBA", pile.size, (58, 26, 10, 0))
        shade.paste((58, 26, 10, 105), (at[0] + 2, at[1] + 6), leaf.getchannel("A"))
        shade = np.array(shade.filter(ImageFilter.GaussianBlur(4)))
        # Stín padá jen na listy pod tímhle, ne do trávy.
        shade[..., 3] = np.minimum(shade[..., 3], np.array(pile.getchannel("A")))
        pile.alpha_composite(Image.fromarray(shade))
        pile.alpha_composite(leaf, (max(0, at[0]), max(0, at[1])))
    pile = pile.resize(size, Image.LANCZOS)
    return pile.crop(pile.getbbox())


def wolf_bed() -> tuple[Image.Image, Image.Image]:
    """Pelíšek z hnízda bez vajíček a pírek a zvlášť jeho přední okraj, který patří před vlka."""
    nest = cut_out("nest")
    hide = np.zeros((nest.height, nest.width), bool)
    for outline in (*EGGS, *FEATHERS):
        hide |= filled(NEST, outline)
    hide = ndimage.binary_dilation(hide, iterations=5)
    # Pírka trčela i nad slámu, tam zůstane průhledno a okraj doplní nová stébla.
    above = filled(NEST, [(30, 0), (110, 0), (96, 14), (80, 21.5), (66, 26), (54, 31), (30, 34)], smooth=False)
    above |= filled(NEST, [(188, 0), (250, 0), (250, 26), (212, 30), (206, 27), (196, 23), (186, 20)], smooth=False)
    pixels = np.array(nest)
    pixels[hide, 3] = np.where(above, 0, 255)[hide]
    nest = Image.fromarray(pixels)
    bed = blended(nest, hide & ~above)
    solid = np.array(bed.getchannel("A")) > 200
    inside = solid & hide
    marks = np.random.default_rng(4)
    for (left, top, right, bottom), lean, count in (((62, 56, 106, 88), 0.25, 12), ((152, 56, 206, 86), -0.25, 13),
                                                    ((62, 32, 100, 48), 0.6, 9), ((176, 30, 212, 48), -0.6, 9)):
        for number in range(count):
            x, y = marks.uniform(left, right), marks.uniform(top, bottom)
            reach = marks.uniform(6, 12)
            points = [(x - reach / 2, y - reach / 2 * lean), (x, y - 1.2), (x + reach / 2, y + reach / 2 * lean)]
            color = (128, 74, 30, 190) if number % 3 else (250, 214, 132, 170)
            stroke(bed, points, 1.1 if number % 3 else 2.4, color, inside)
    for points in ([(60, 73), (71, 81), (82, 83), (92, 89), (101, 88.5)], [(150, 88.5), (164, 88.5), (175, 82.5), (190, 80.5), (206, 74)]):
        stroke(bed, points, 1.5, (58, 30, 14, 235))
    for points in ([(50, 33), (58, 29.5), (68, 25.5), (82, 21)], [(194, 22.5), (204, 26.5), (213, 30.5)]):
        stroke(bed, points, 1.3, (58, 30, 14, 235))
    # Za okraj, kde byla pírka, přijde kus zadního okraje se špičkami slámy.
    spikes = part_of(nest, [(498, 150), (498, 78), (520, 40), (600, 10), (665, 30), (710, 60), (700, 130), (600, 170)], smooth=False)
    behind = Image.new("RGBA", bed.size, (*STRAW[1], 0))
    left = scaled_to(spikes, 170).rotate(28, Image.BICUBIC, expand=True)
    behind.alpha_composite(left, (196, 46))
    behind.alpha_composite(left.transpose(Image.FLIP_LEFT_RIGHT), (740, 34))
    behind.alpha_composite(bed)
    bed = behind
    front = np.array(bed)
    rim = filled(NEST, [(0, 62), (22, 60), (42, 64), (60, 73), (71, 81), (82, 83), (92, 89), (108, 90), (122, 93), (128, 91), (150, 88.5),
                        (164, 88.5), (175, 82.5), (190, 80.5), (206, 74), (218, 62), (238, 58), (260, 60), (260, 168), (0, 168)], smooth=False)
    front[..., 3] = np.minimum(front[..., 3], ndimage.gaussian_filter(rim * 255.0, 1.5)).astype("uint8")
    box = bed.getbbox()
    return tuple(scaled_to(part.crop(box), BED_WIDTH) for part in (bed, Image.fromarray(front)))


def main() -> None:
    drawn, tool = "vyrobeno pro hru", "tools/make_wolf_props.py"
    cut = "Nano Banana (Google), zvětšeno Real-ESRGAN (BSD-3), "
    source = "obrázek zadavatele, kuratka/uploaded/forest_big.png (z %s)"
    bed, rim = wolf_bed()
    save_all({
        "scenery/leaf_pile": (leaf_pile(), "hromada spadaného listí", source % "zem2.jpeg", cut),
        "scenery/leaf": (scaled_to(single_leaves()[0], 48), "jeden spadaný list", source % "zem2.jpeg", cut),
        "scenery/wolf_bed": (bed, "vlčí pelíšek", source % "home.jpeg", cut),
        "scenery/wolf_bed_front": (rim, "přední okraj vlčího pelíšku", source % "home.jpeg", cut),
        "scenery/trap_back": (trap_back(), "past na vlka, zadní čelist a spodek", drawn, ""),
        "scenery/trap_front": (trap_front(), "past na vlka, přední čelist", drawn, ""),
        "scenery/trap_open": (trap_open(), "otevřená past", drawn, ""),
        "scenery/rod": (rod(), "prut na ryby", drawn, ""),
        "scenery/bobber": (bobber(), "splávek", drawn, ""),
        "scenery/fish": (fish(), "ryba", drawn, ""),
    }, tool)


if __name__ == "__main__":
    main()

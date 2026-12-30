#!/usr/bin/env python3
"""Vyrobí věci do levelu 4: pírka, trní, dutý strom s mámou, spadlou kládu, úl a včelu.

Použití: .venv/bin/python tools/make_bear_props.py [složka s obrázky, obvykle ../kuratka]
Předloha forest_big.png jsou kusy obrázků zadavatele zvětšené nástrojem Real-ESRGAN.
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from make_forest_props import faded_foot, tinted
from painting import (SCALE, band, blended, canvas, curve, cut_out, filled, glow, grain, oval, paint, part_of,
                      save_all, scaled_to, small, stroke)
from prepare_pictures import biggest_part, without_light_leftovers

DOWN = [(172, 172, 178), (208, 208, 212), (234, 234, 236), (250, 250, 250), (255, 255, 255)]
TAIL = [(12, 40, 44), (22, 70, 70), (31, 95, 90), (63, 154, 122), (150, 220, 176)]
CANE = [(58, 28, 32), (94, 48, 44), (134, 76, 58), (174, 112, 82), (210, 154, 114)]
LEAF = [(26, 60, 32), (46, 94, 42), (82, 134, 52), (128, 172, 72), (176, 208, 108)]
HONEY = [(122, 68, 20), (178, 110, 32), (222, 158, 50), (247, 201, 92), (255, 233, 158)]
SYRUP = [(150, 78, 12), (206, 122, 18), (240, 164, 36), (252, 200, 84), (255, 240, 180)]
DARK = [(22, 12, 10), (40, 22, 16), (58, 34, 22)]
HEART = [(120, 78, 44), (168, 118, 68), (206, 158, 100), (228, 188, 130), (244, 214, 164)]
BEE = [(150, 90, 14), (214, 142, 24), (250, 190, 46), (255, 218, 98), (255, 242, 178)]
BLACK = [(26, 18, 16), (44, 32, 28), (74, 58, 50), (116, 98, 86)]


def plume(size: tuple, quill: list, sides: tuple, notches: dict, colors: list, barb: tuple, bulge: float, big: bool = False) -> Image.Image:
    """Pírko: quill vede od brku ke špičce, sides je šířka vlevo a vpravo, notches zářezy v praporu."""
    picture = canvas(size)
    line = curve(quill, steps=40)
    way = np.linspace(0, 1, len(line))
    ahead = np.gradient(line, axis=0)
    ahead /= np.hypot(*ahead.T)[:, None]
    across = np.stack([ahead[:, 1], -ahead[:, 0]], 1)
    vane = way > 0.2
    edges, ribs = [], []
    for side, sign in zip(sides, (1, -1)):
        share = np.clip((way - 0.2) / 0.8, 0, 1)
        wide = side * np.sin(np.pi * share**0.75) ** 0.62
        for start, depth, reach in notches[sign]:
            wide *= 1 - depth * np.clip(1 - (way - start) / reach, 0, 1) * (way >= start)
        # Chomáčky míří dopředu, směrem ke špičce.
        edges.append((line + across * (sign * wide)[:, None] + ahead * (wide * 0.55)[:, None])[vane])
        ribs.append((sign, wide))
    outline = np.vstack([edges[0], line[-1:] + ahead[-1:] * 0.5, edges[1][::-1]])
    shape = filled(size, outline, smooth=False)
    stem = band(size, quill[:3], [2.6, 2.8, 2.4])
    paint(picture, stem, colors, bulge=1.5, ink=0.9, shift=0.1)
    paint(picture, shape, colors, bulge=bulge, ink=1.4, rough=0.1)
    for sign, wide in ribs:
        for i in range(int(len(line) * 0.24), int(len(line) * 0.97), max(3, len(line) // 26)):
            end = line[i] + across[i] * sign * wide[i] * 0.85 + ahead[i] * (wide[i] * 0.55 + 3)
            stroke(picture, [line[i], (line[i] + end) / 2 + ahead[i] * -0.8, end], 0.8, barb, shape)
    stroke(picture, [line[int(len(line) * k)] for k in (0.02, 0.3, 0.6, 0.93)], 2.4, colors[0], shape | stem)
    stroke(picture, [line[int(len(line) * k)] for k in (0.02, 0.3, 0.6, 0.9)], 1.1, colors[4], shape | stem)
    return picture if big else small(picture)


def feather() -> Image.Image:
    """Bílé pírko, ve hře se barví."""
    return plume((72, 84), [(8, 78), (17, 66), (30, 46), (42, 28), (50, 9)], (15, 13),
                 {1: [(0.42, 0.7, 0.06), (0.7, 0.5, 0.05)], -1: [(0.36, 0.6, 0.06), (0.55, 0.75, 0.06)]},
                 DOWN, (120, 118, 130, 110), 9)


def feather_tail(big: bool = False) -> Image.Image:
    """Zelené pírko z kohoutího ocasu, prohnuté jako srp. Velké je na obrazovku po konci příběhu."""
    picture = plume((92, 140), [(12, 134), (13, 112), (18, 78), (33, 44), (56, 22), (78, 26)], (11, 14),
                    {1: [(0.5, 0.45, 0.04)], -1: [(0.4, 0.5, 0.04), (0.68, 0.4, 0.04)]}, TAIL, (8, 34, 38, 130), 7, big)
    return picture.crop(picture.getbbox())


def leaf(picture: Image.Image, x: float, y: float, long: float, turn: float, shift: float) -> None:
    """Zubatý lístek ostružiny. turn je směr špičky ve stupních."""
    size = (picture.width // SCALE, picture.height // SCALE)
    way = np.array([0, 0.12, 0.2, 0.32, 0.38, 0.5, 0.56, 0.68, 0.74, 0.86, 1.0])
    wide = np.array([0, 0.2, 0.25, 0.36, 0.31, 0.38, 0.31, 0.32, 0.22, 0.17, 0])
    points = np.vstack([np.stack([way, wide], 1), np.stack([way, -wide], 1)[-2:0:-1]]) * long
    angle = np.radians(turn)
    c, s = np.cos(angle), np.sin(angle)
    place = np.stack([x + points[:, 0] * c - points[:, 1] * s, y + points[:, 0] * s + points[:, 1] * c], 1)
    shape = filled(size, place, smooth=False)
    paint(picture, shape, LEAF, bulge=long * 0.3, ink=1.1, shift=shift, seed=int(x))
    stroke(picture, [(x, y), (x + c * long * 0.45, y + s * long * 0.45), (x + c * long * 0.92, y + s * long * 0.92)],
           0.9, (30, 66, 32, 200), shape)


def thorns() -> Image.Image:
    """Trní: propletené ostružinové šlahouny s velkými trny a řídkými listy."""
    size = (280, 212)
    picture = canvas(size)
    canes = [([(196, 206), (178, 120), (136, 52), (78, 40), (40, 84)], 7, -0.16), ([(84, 206), (96, 110), (140, 40), (206, 34), (246, 82)], 7, -0.14),
             ([(150, 206), (152, 130), (160, 60), (184, 14)], 6, -0.08), ([(60, 206), (44, 150), (52, 90), (92, 62), (140, 82)], 7.5, -0.03),
             ([(224, 206), (238, 146), (220, 92), (176, 74), (126, 104)], 7.5, 0.0), ([(120, 206), (92, 150), (52, 122), (16, 142)], 8, 0.05),
             ([(164, 206), (196, 156), (232, 134), (266, 156)], 8, 0.05), ([(106, 206), (128, 150), (166, 128), (204, 158), (212, 206)], 8, 0.08)]
    random = np.random.default_rng(12)
    for number, (points, thick, shift) in enumerate(canes):
        line = curve(points, steps=30)
        ahead = np.gradient(line, axis=0)
        ahead /= np.hypot(*ahead.T)[:, None]
        across = np.stack([ahead[:, 1], -ahead[:, 0]], 1)
        side = 1
        for i in range(8, len(line) - 6, 11):
            foot, out = line[i], across[i] * side
            tip = foot + out * (thick * 0.5 + 9.5) - ahead[i] * 4
            wide = ahead[i] * 4.2
            paint(picture, filled(size, [foot + wide, foot + wide * 0.4 + out * thick * 0.7, tip, foot - wide], smooth=False),
                  CANE, bulge=3, ink=1.0, shift=shift + 0.12)
            side = -side
        shape = band(size, points, [thick, thick * 0.95, thick * 0.8, 2.2])
        paint(picture, shape, CANE, bulge=thick / 2, ink=1.3, shift=shift, seed=number)
        for i in range(16, len(line) - 4, 27):
            if random.random() < 0.85:
                away = np.degrees(np.arctan2(*(across[i] * random.choice((-1, 1)))[::-1])) + random.uniform(-25, 25)
                x, y = line[i]
                for turn, long in ((-48, 17), (48, 17), (0, 22)):
                    leaf(picture, x, y, long * random.uniform(0.9, 1.15), away + turn, shift + random.uniform(-0.06, 0.06))
    done = small(picture)
    return faded_foot(done.crop(done.getbbox()))


def hive_rings(picture: Image.Image, middle: tuple, turn: float, tall: float, hole_at: float) -> np.ndarray:
    """Úl z naskládaných prstenců. turn natočí osu, 0 je svisle."""
    size = (picture.width // SCALE, picture.height // SCALE)
    c, s = np.cos(turn), np.sin(turn)

    def at(x: float, y: float) -> tuple[float, float]:
        return middle[0] + x * c - y * s, middle[1] + x * s + y * c

    whole = np.zeros((picture.height, picture.width), bool)
    widths = (20, 34, 45, 51, 53, 49, 39)
    step = tall / len(widths)
    # Prstence se kladou odspodu, každý vyšší leží přes nižší jako došky.
    for i in range(len(widths) - 1, -1, -1):
        ring = oval(size, *at(0, (i - 3) * step), widths[i], step * 0.86, turn)
        paint(picture, ring, HONEY, bulge=step * 0.8, ink=1.5, strokes=grain(ring.shape, 9, 0.9, np.degrees(turn), 20 + i), rough=0.2,
              shift=0.03 - 0.02 * i)
        whole |= ring
    # Celý úl je oblý: vpravo a dole je ve stínu.
    glow(picture, oval(size, *at(0, 0), 60, tall * 0.62, turn) & ~oval(size, middle[0] - 16, middle[1] - 14, 48, tall * 0.5, turn) & whole,
         (110, 52, 16, 120), 7)
    hole = oval(size, *at(-2, hole_at), 14, 13, turn)
    paint(picture, oval(size, *at(-2, hole_at), 18, 17, turn), HONEY, bulge=4, ink=1.4, shift=0.1)
    paint(picture, hole, DARK, bulge=14, ink=1.4, shift=-0.3)
    return whole


def syrup(picture: Image.Image, points: list, bulge: float = 5) -> None:
    size = (picture.width // SCALE, picture.height // SCALE)
    paint(picture, filled(size, points), SYRUP, bulge=bulge, ink=1.3, rough=0.05)


def hive() -> Image.Image:
    """Úl visící na větvi. Závěs je nahoře uprostřed."""
    size = (124, 160)
    picture = canvas(size)
    stem = band(size, [(64, 2), (60, 14), (62, 30)], [9, 8, 12])
    paint(picture, stem, CANE, bulge=4, ink=1.4, strokes=grain(stem.shape, 6, 0.8, 90, 2), rough=0.2)
    hive_rings(picture, (62, 86), 0.0, 116, 22)
    syrup(picture, [(76, 119), (82, 116), (89, 118), (88, 128), (86, 141), (82, 146), (79, 140), (78, 128)], 4)
    glow(picture, oval(size, 82, 135, 1.6, 4), (255, 250, 220, 220), 0.5)
    leaf(picture, 62, 14, 24, 200, 0.05)
    leaf(picture, 63, 13, 22, -14, 0.0)
    return small(picture)


def hive_fallen() -> Image.Image:
    """Spadlý úl: leží na boku, je prasklý a vytéká z něj med."""
    size = (196, 136)
    picture = canvas(size)
    syrup(picture, [(16, 112), (40, 102), (80, 104), (128, 102), (170, 106), (188, 116), (166, 126), (128, 124), (96, 131), (58, 126),
                    (30, 126)], 6)
    whole = hive_rings(picture, (92, 66), 1.32, 118, 20)
    crack = filled(size, [(118, 14), (111, 28), (119, 38), (110, 52), (120, 64), (116, 82), (126, 66), (121, 50), (130, 38), (122, 26)],
                   smooth=False) & whole
    paint(picture, crack, DARK, bulge=8, ink=1.4, shift=-0.2)
    syrup(picture, [(113, 74), (124, 70), (130, 82), (128, 96), (134, 108), (126, 114), (117, 108), (118, 92)], 5)
    syrup(picture, [(66, 78), (76, 82), (80, 94), (76, 106), (68, 112), (62, 102), (64, 90)], 5)
    for x, y, rx, ry in ((123, 88, 1.8, 6), (69, 96, 1.6, 5), (44, 112, 8, 1.8), (152, 112, 9, 1.8)):
        glow(picture, oval(size, x, y, rx, ry), (255, 250, 220, 220), 0.6)
    done = small(picture)
    return done.crop(done.getbbox())


def bee() -> Image.Image:
    """Včela, letí doprava."""
    size = (64, 56)
    picture = canvas(size)
    for points, clear in (([(32, 26), (21, 17), (15, 5), (24, 2), (34, 12)], 150), ([(35, 26), (32, 12), (39, 2), (48, 5), (44, 18)], 205)):
        wing = canvas(size)
        paint(wing, filled(size, points), [(150, 180, 206), (196, 220, 236), (228, 242, 250), (250, 254, 255)], bulge=8, ink=1.2)
        alpha = np.array(wing.getchannel("A")).astype(float)
        dark = np.array(wing.convert("L")) < 120
        wing.putalpha(Image.fromarray(np.where(dark, alpha, alpha * clear / 255).astype("uint8")))
        picture.alpha_composite(wing)
    paint(picture, filled(size, [(14, 34), (4, 38), (14, 40)], smooth=False), BLACK, bulge=3, ink=1)
    for x in (24, 32, 40):
        stroke(picture, [(x, 46), (x + 0.5, 50), (x + 3, 53)], 2.0, (46, 28, 18))
    body = filled(size, [(11, 37), (16, 28), (28, 23), (42, 24), (50, 33), (47, 44), (34, 49), (20, 47)])
    paint(picture, body, BEE, bulge=13, ink=0, rough=0.05)
    stripes = canvas(size)
    paint(stripes, body, BLACK, bulge=13, ink=0, rough=0.05)
    bands = band(size, [(20, 22), (17.5, 36), (21, 50)], [5.4, 5.4]) | band(size, [(31, 20), (29.5, 36), (32, 52)], [5.8, 5.8])
    picture.paste(stripes, mask=Image.fromarray((bands & body).astype("uint8") * 255))
    outline = body & (ndimage.distance_transform_edt(body) < 1.4 * SCALE)
    picture.paste((46, 28, 18, 255), mask=Image.fromarray(outline.astype("uint8") * 255))
    for end in ((56, 14), (50, 12)):
        stroke(picture, [(47, 26), (50 if end[0] < 53 else 53, 18), end], 1.9, (46, 28, 18))
        paint(picture, oval(size, *end, 2.2, 2.2), BLACK, bulge=2, ink=0.6)
    paint(picture, oval(size, 47.5, 34, 11.5, 11), BEE, bulge=10, ink=1.4, rough=0.05, shift=0.04)
    for x in (47, 54):
        paint(picture, oval(size, x, 33, 1.9, 2.8), BLACK, bulge=3, ink=0, shift=-0.3)
        paint(picture, oval(size, x + 0.6, 31.8, 0.8, 0.9), [(255, 255, 255)] * 2, bulge=1, ink=0)
    stroke(picture, [(48, 38), (51, 40), (54, 38)], 1.4, (46, 28, 18))
    glow(picture, oval(size, 43.5, 37.5, 2.2, 1.6), (240, 120, 80, 170), 0.7)
    return small(picture)


# Kláda na předloze má 274 × 162 bodů po zmenšení na čtvrtinu.
LOG = (274, 162)
LOG_END = ((20.5, 76.5), (45, 79.5), (58, 86.5), (65.5, 105), (67, 122), (62.5, 140), (50, 154.5), (33, 150), (22, 140), (9.5, 122),
           (8, 102), (12.5, 87))


def fallen_log() -> Image.Image:
    """Těžká kláda přes vchod: bez hub a s plným čelem s letokruhy."""
    log = cut_out("log")
    hide = filled(LOG, [(58, 72), (57, 52), (66, 43), (78, 43), (85, 52), (94, 50), (102, 60), (100, 72), (84, 73)])
    hide |= filled(LOG, [(83, 148), (82, 128), (93, 118), (95, 104), (108, 96), (122, 99), (130, 113), (137, 122), (134, 136), (116, 144),
                         (100, 146)])
    outside = filled(LOG, [(40, 30), (106, 30), (112, 52), (84, 62), (66, 65.5), (50, 70)], smooth=False)
    outside |= filled(LOG, [(56, 170), (64, 148.5), (96, 137), (120, 128), (140, 119.5), (150, 170)], smooth=False)
    pixels = np.array(log)
    pixels[hide, 3] = np.where(outside, 0, 255)[hide]
    log = blended(Image.fromarray(pixels), hide & ~outside)
    inside = hide & ~outside
    for points in ([(82, 126), (104, 117), (134, 107)], [(84, 136), (108, 126), (138, 114)], [(92, 112), (110, 106), (126, 100)]):
        stroke(log, points, 1.2, (62, 34, 22, 220), inside)
    for points in ([(86, 131), (106, 122), (132, 112)], [(92, 118), (108, 112), (128, 104)]):
        stroke(log, points, 2.2, (176, 124, 78, 150), inside)
    for points in ([(52, 154), (64, 148.8), (96, 137.2), (120, 128.2), (142, 119)], [(48, 69.5), (66, 65.5), (84, 62), (104, 55)]):
        stroke(log, points, 1.5, (46, 28, 18))
    face = filled(LOG, LOG_END)
    paint(log, face, HEART, bulge=9, ink=1.7, strokes=grain(face.shape, 4, 1.2, 70, 9), rough=0.14, shift=-0.02)
    middle = np.array([37.0, 116.0])
    for share, color, width in ((0.86, (110, 68, 38, 235), 2.6), (0.68, (150, 100, 58, 210), 1.2), (0.5, (150, 100, 58, 210), 1.3),
                                (0.33, (140, 90, 52, 210), 1.2), (0.16, (120, 74, 42, 220), 1.4)):
        ring = (np.array(LOG_END) - middle) * share + middle
        stroke(log, [*ring, ring[0]], width, color, face)
    for points in ([(37, 114), (44, 100), (52, 92)], [(35, 118), (28, 130), (27, 139)]):
        stroke(log, points, 1.6, (84, 50, 30, 230), face)
    return scaled_to(biggest_part(log).crop(log.getbbox()), 374)


def crown() -> Image.Image:
    """Koruna dubu z velké předlohy, bez kmene a větví."""
    oak = biggest_part(scaled_to(cut_out("oak"), 772))
    pixels = np.array(oak).astype(int)
    green = (pixels[..., 1] > pixels[..., 0] + 6) & (pixels[..., 1] > pixels[..., 2] - 4) & (pixels[..., 3] > 60)
    green[int(oak.height * 0.655):] = False
    # Zacelí obrysy a žíly v listí, zbytky u větví naopak zmizí.
    leaves = ndimage.binary_opening(ndimage.binary_closing(green, iterations=6), iterations=9)
    leaves = ndimage.binary_dilation(ndimage.binary_fill_holes(leaves), iterations=2) & (pixels[..., 3] > 0)
    oak.putalpha(Image.fromarray(np.minimum(ndimage.gaussian_filter(leaves * 255.0, 0.8), pixels[..., 3]).astype("uint8")))
    return oak.crop(oak.getbbox())


# Strom s mámou: velikost, zem a měřítko kmene vůči předloze. Dutina na předloze: obrys po tmavý okraj.
TREE, GROUND, TRUNK_SCALE = (760, 800), 770, 0.463
TRUNK_MIDDLE, TRUNK_FOOT = 424, 860
# Jak daleko od hrany dutiny a po který řádek se mech mění na kůru. Níž už je tráva.
MOSS_REACH, MOSS_ENDS = 66, 712
MOSS_ON_EDGE, MOSS_MIRROR = [(322, 530), (340, 545), (330, 570), (300, 622), (270, 616), (272, 590), (290, 556)], 381
HOLLOW = [(424, 240), (372, 300), (318, 366), (286, 412), (262, 456), (247, 506), (240, 560), (238, 620), (236, 700), (232, 900),
          (622, 900), (617, 700), (612, 620), (610, 560), (603, 500), (590, 446), (570, 400), (536, 352), (486, 308), (446, 280)]


def trunk() -> Image.Image:
    """Kmen s dutinou až na zem. Pod nejširším místem dutiny se kůra protáhne a dole rozšíří do kořenů."""
    stump = cut_out("stump")
    margin = 130
    rows, columns = np.mgrid[0:TRUNK_FOOT, -margin:stump.width + margin].astype(float)
    below = np.clip(rows - 610, 0, None)
    flare = 1 + 0.42 * np.clip((rows - 560) / 300, 0, 1) ** 1.7
    away = columns - TRUNK_MIDDLE
    out = np.sign(away) * (np.minimum(np.abs(away), 190) + np.clip(np.abs(away) - 190, 0, None) / flare)
    place = (np.where(below > 0, 610 - below * 0.32, rows), out + TRUNK_MIDDLE)
    pixels = np.array(stump).astype(float)
    # Vršek kmene je na předloze rozmytý do bíla, zmizí i se světlým krajem.
    pale = np.zeros(pixels.shape[:2], bool)
    pale[:170] = (pixels[:170, :, :3].min(-1) > 138) & (pixels[:170, :, :3].max(-1) - pixels[:170, :, :3].min(-1) < 62)
    pixels[ndimage.binary_dilation(pale, iterations=5), 3] = 0
    pixels[:78, :, 3] = 0
    pixels[..., :3] *= pixels[..., 3:] / 255
    bent = np.stack([ndimage.map_coordinates(pixels[..., i], place, order=1) for i in range(4)], -1)
    bent[..., :3] /= np.maximum(bent[..., 3:] / 255, 1e-3)
    return Image.fromarray(bent.clip(0, 255).astype("uint8"))


def root(box: tuple, inner: int) -> Image.Image:
    """Kořeny z předlohy. Nahoře a směrem k dutině (inner) se ztratí v kmeni."""
    part = without_light_leftovers(biggest_part(cut_out("hollow_tree").crop(box)), 200)
    pixels = np.array(part).astype(float)
    height, width = pixels.shape[:2]
    down = np.arange(height)[:, None] / height
    side = np.arange(width)[None, :] / width
    side = 1 - side if inner > 0 else side
    pixels[..., 3] *= np.clip((down - 0.05) / 0.28, 0, 1) * np.clip(side / 0.16, 0, 1)
    return Image.fromarray(pixels.astype("uint8"))


def canvas_mask(size: tuple, points: list) -> np.ndarray:
    """Mnohoúhelník s měkkým krajem, 0 až 1."""
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return ndimage.gaussian_filter(np.array(mask) / 255.0, 2.5)


def without_moss(pixels: np.ndarray, opening: np.ndarray) -> np.ndarray:
    """Z mechu kolem dutiny udělá kůru: kresba a světlo zůstanou, jen zelená se změní na hnědou."""
    # Vlevo nahoře leží mech přes samu hranu, tam přijde zrcadlově kůra z druhé strany.
    patch = canvas_mask(TREE, MOSS_ON_EDGE)[..., None]
    mirrored = np.roll(pixels[:, ::-1, :3], 2 * MOSS_MIRROR - TREE[0], axis=1)
    color = pixels[..., :3] * (1 - patch) + mirrored * patch
    red, green, blue = np.moveaxis(color, -1, 0)
    share = np.clip((green / np.maximum(red, 1) - 0.79) / 0.08, 0, 1) * (green > blue * 1.15)
    near = ndimage.distance_transform_edt(~opening)
    near = np.clip((MOSS_REACH - near) / 8, 0, 1) * (np.arange(TREE[1])[:, None] < MOSS_ENDS)
    share = ndimage.gaussian_filter(share * near, 0.8)[..., None]
    light = color @ np.array([0.3, 0.59, 0.11])
    # Mech je světlejší a plošší než dřevo kolem, kůra má proto větší rozdíly.
    light = ndimage.gaussian_filter(light, 6) * 0.88 + (light - ndimage.gaussian_filter(light, 6))
    wood = light[..., None] * np.array([1.33, 0.93, 0.6])
    return np.dstack([color * (1 - share) + wood * share, pixels[..., 3]])


def mother_tree() -> tuple[Image.Image, Image.Image]:
    """Starý strom s průhlednou dutinou u země a zvlášť tma, která patří do dutiny za mámu."""
    bark = trunk()
    margin = (bark.width - 752) // 2
    hollow = Image.new("L", bark.size, 0)
    ImageDraw.Draw(hollow).polygon([(x + margin, y) for x, y in curve(HOLLOW, closed=True)], fill=255)
    hole = np.array(hollow) > 127

    # Tma: vnitřek z předlohy, který směrem dolů a do hloubky tmavne.
    wall = np.array(bark.convert("RGB")).astype(float)
    # Sahá daleko za hranu dutiny. Kamera ji vidí i zešikma a u kraje by prosvítala louka.
    wide = ndimage.binary_dilation(hole, iterations=100)
    seen = ndimage.binary_erosion(hole, iterations=34)
    nearest = ndimage.distance_transform_edt(~seen, return_distances=False, return_indices=True)
    wall = ndimage.gaussian_filter(wall[tuple(nearest)], (6, 1.5, 0))
    down = np.clip((np.arange(bark.height) - 240) / (TRUNK_FOOT - 240), 0, 1)[:, None, None]
    # Jen odstíny hnědé, na předloze je uvnitř i mech.
    wall = wall.mean(-1, keepdims=True) * np.array([1.32, 0.94, 0.74])
    # Tma jsou ve hře dva obrázky za sebou, výrazná léta by na jejich švu byla přetržená.
    wall = wall * 0.45 + ndimage.gaussian_filter(wall, (60, 60, 0)) * 0.55
    wall = wall * (0.85 - 0.25 * down) + np.array([14, 7, 5]) * (0.2 + 0.2 * down)
    dark = Image.fromarray(np.dstack([wall, ndimage.gaussian_filter(wide * 255.0, 2)]).clip(0, 255).astype("uint8"))

    # Pata kmene i tmy se nerovně ztratí v trávě.
    across = np.arange(bark.width)
    foot = TRUNK_FOOT - 26 + 9 * np.sin(across / 23) + 5 * np.sin(across / 9)
    for picture, up in ((bark, 0), (dark, 14)):
        fade = np.clip((foot - up - np.arange(bark.height)[:, None]) / 26, 0, 1)
        picture.putalpha(Image.fromarray((np.array(picture.getchannel("A")) * fade).astype("uint8")))

    tree = Image.new("RGBA", TREE, (60, 90, 40, 0))
    green = crown()

    def clump(x: int, y: int, width: int, flip: bool, tint: tuple) -> None:
        part = scaled_to(green, width)
        part = tinted(part.transpose(Image.FLIP_LEFT_RIGHT) if flip else part, tint)
        tree.alpha_composite(part, (x - part.width // 2, y - part.height // 2))

    back, front = (0.66, 0.78, 0.72), (0.94, 0.98, 0.9)
    for x, y, width, flip in ((235, 250, 420, False), (525, 250, 420, True), (380, 170, 480, True)):
        clump(x, y, width, flip, back)
    middle, left = TREE[0] // 2, round(TREE[0] / 2 - (TRUNK_MIDDLE + margin) * TRUNK_SCALE)
    top = GROUND - round((TRUNK_FOOT - 40) * TRUNK_SCALE)
    tree.alpha_composite(scaled_to(bark, bark.width * TRUNK_SCALE), (left, top))
    roots = ((root((160, 1480, 760, 1950), 1), 266, middle - 84), (root((860, 1480, 1460, 1950), -1), 266, middle + 62))
    for number, (part, width, edge) in enumerate(roots):
        part = scaled_to(part, width)
        tree.alpha_composite(part, (edge - (part.width if number == 0 else 0), GROUND + 22 - part.height))
    opening = Image.new("L", TREE, 0)
    opening.paste(scaled_to(hollow, hollow.width * TRUNK_SCALE), (left, top))
    opening = np.array(opening) > 127
    pixels = without_moss(np.array(tree).astype(float), opening)
    # Hranu po zvětšení vyhladí, zblízka by byla zubatá.
    smooth = ndimage.gaussian_filter(opening.astype(float), 3)
    rim = np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(smooth > 0.5, iterations=3).astype(float), 0.9), 0, 1)[..., None] * 0.85
    pixels[..., :3] = pixels[..., :3] * (1 - rim) + np.array([46, 28, 18]) * rim
    pixels[..., 3] *= 1 - np.clip((smooth - 0.5) * 4 + 0.5, 0, 1)
    tree = Image.fromarray(pixels.clip(0, 255).astype("uint8"))
    for x, y, width, flip in ((214, 388, 270, True), (546, 388, 270, False), (196, 296, 380, True), (566, 296, 380, False), (276, 378, 330, False), (486, 378, 330, True),
                              (380, 236, 580, False)):
        clump(x, y, width, flip, front)

    shade = Image.new("RGBA", TREE, (20, 11, 8, 0))
    shade.alpha_composite(scaled_to(dark, dark.width * TRUNK_SCALE), (left, top))
    return tree, shade


def main() -> None:
    drawn, cut = "vyrobeno pro hru", "Nano Banana (Google), zvětšeno Real-ESRGAN (BSD-3), "
    source = "obrázek zadavatele, kuratka/uploaded/forest_big.png (z %s)"
    tree, dark = mother_tree()
    save_all({
        "scenery/mother_tree": (tree, "starý strom s dutinou, ve které je máma", source % "priroda.jpeg a veverka.jpeg", cut),
        "scenery/mother_tree_dark": (dark, "tma v dutině, patří za mámu", source % "veverka.jpeg", cut),
        "scenery/feather": (feather(), "bílé pírko, ve hře se barví", drawn, ""),
        "scenery/feather_tail": (feather_tail(), "zelené pírko z kohoutího ocasu", drawn, ""),
        "scenery/feather_tail_big": (feather_tail(True), "zelené pírko z kohoutího ocasu zblízka", drawn, ""),
        "plants/thorns": (thorns(), "trní", drawn, ""),
        "scenery/fallen_log": (fallen_log(), "těžká kláda přes vchod do stromu", source % "zem1.jpeg", cut),
        "scenery/hive": (hive(), "úl visící na větvi", drawn, ""),
        "scenery/hive_fallen": (hive_fallen(), "spadlý prasklý úl s medem", drawn, ""),
        "animals/bee": (bee(), "včela", drawn, ""),
    }, "tools/make_bear_props.py")


if __name__ == "__main__":
    main()

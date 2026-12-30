"""Krok 3: namaluje slepičku a uloží textury s otevřenýma a zavřenýma očima.

Spouští ho tools/build_mother_model.sh.
Obrázek ukazuje jen část jednoho boku a jsou v něm tmavé obrysy. Kresba se proto dělá podle něj znovu
přímo na modelu: barvy jsou z obrázku odečtené, tvary peří, očí a límce také. Maluje se levá půlka.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path[:0] = [str(Path(__file__).parent), str(Path(__file__).parent.parent / "four_legs")]
from common import smooth
from plan import NECK, WATTLE, outline
from texture import save, spread

WORK, OUTPUT = Path(sys.argv[1]), Path(sys.argv[2])
# Kreslí se dvakrát větší a pak se to zmenší.
SIZE, SHRINK = 2048, 2
PARTS = ("body", "wing", "wattle", "tail", "leg", "comb", "beak", "tail_middle")

INK, BROWN = (0.33, 0.17, 0.08), (0.60, 0.37, 0.21)
# Peří podle výšky, odspodu nahoru.
CREAM = (
    (-0.64, (0.90, 0.72, 0.53)),
    (-0.42, (0.93, 0.76, 0.57)),
    (-0.22, (0.97, 0.82, 0.63)),
    (-0.05, (1.00, 0.89, 0.71)),
    (0.3, (1.00, 0.88, 0.70)),
)
GOLD = (
    (0.03, (0.88, 0.60, 0.35)),
    (0.16, (0.93, 0.67, 0.39)),
    (0.34, (0.97, 0.73, 0.45)),
    (0.6, (0.97, 0.71, 0.43)),
    (0.81, (0.95, 0.67, 0.40)),
)
# Oko na hlavě: natočení od předku (radiány), výška a poloměry.
EYE, EYE_SIZE = (0.61, 0.628), (0.065, 0.08)
CHEEK, CHEEK_SIZE = (1.04, 0.505), 0.066
# Řasy vedou od oka ven, u zavřených očí dolů.
LASHES = (
    ((0.048, 0.050), (0.070, 0.058), (0.084, 0.082)),
    ((0.058, 0.034), (0.082, 0.038), (0.101, 0.056)),
    ((0.063, 0.014), (0.087, 0.013), (0.107, 0.024)),
)
SLEEPY_LASHES = (
    ((0.040, -0.020), (0.056, -0.030), (0.064, -0.046)),
    ((0.050, -0.012), (0.070, -0.019), (0.082, -0.033)),
    ((0.056, -0.004), (0.078, -0.007), (0.092, -0.018)),
)


def by_height(table, y):
    heights, colors = [row[0] for row in table], np.array([row[1] for row in table])
    return np.stack([np.interp(y, heights, colors[:, i]) for i in range(3)], -1)


def plain(count, color):
    return np.ones((count, 1)) * color


def lay(color, share, paint):
    """Barva přes barvu."""
    share = np.asarray(share, float)[:, None]
    return color * (1 - share) + np.asarray(paint, float) * share


def shade(color, share, factor):
    return color * (1 - np.asarray(share, float) * (1 - factor))[:, None]


def scallop(row, turn):
    """Obloučky peříček v řadách nad sebou. Vrátí, jak blízko je spodní okraj peříčka (0 až 1) a jak daleko od něj."""
    turn = turn + 0.5 * (np.floor(row) % 2)
    across = turn % 1.0 - 0.5
    drop = row % 1.0 - 1.7 * across**2
    return np.exp(-(((drop - 0.06) / 0.09) ** 2)), smooth(0.02, 0.5, drop)


def stroke(a, b, points, start, end):
    """Tah štětcem přes tři body, na začátku a na konci jinak široký."""
    one, two, three = (np.array(p) for p in points)
    best = np.full(len(a), 9.0)
    for t in np.linspace(0, 1, 40):
        spot = one * (1 - t) ** 2 + 2 * two * t * (1 - t) + three * t * t
        best = np.minimum(best, np.hypot(a - spot[0], b - spot[1]) - (start * (1 - t) + end * t))
    return smooth(0.0012, -0.0012, best)


def paint_body(p):
    x, y, z = p.T
    color = by_height(CREAM, y)
    around = np.arctan2(x, z - 0.06)
    # Jemné řady peříček. Pod křídlem jsou výraznější, aby zvednuté křídlo neodkrylo holé místo.
    under = smooth(1.15, 0.8, np.hypot((z + 0.17) / 0.33, y / 0.22)) * smooth(0.12, 0.25, x)
    edge, inner = scallop((y + 0.02 * np.sin(around * 5)) / 0.082, around * 7 + 0.3)
    fluff = smooth(-0.62, -0.45, y) * (0.16 + 0.84 * under)
    color = lay(color, 0.30 * edge * fluff, BROWN)
    color = lay(color, 0.25 * under * (1 - inner), (0.86, 0.64, 0.43))
    # Mezi pírky ocasu je zezadu vidět tělo, hnědá tam vypadá jako další pírka.
    behind = smooth(1.0, 0.75, np.hypot(x / 0.15, (y - 0.17) / 0.21)) * smooth(-0.4, -0.47, z)
    color = lay(color, 0.85 * behind, (0.70, 0.45, 0.28))
    # Obloučky na bříšku jako na obrázku, řídké a slabé.
    rows = np.floor((y + 0.62) / 0.092)
    count = np.interp(rows, (0, 1, 2, 3, 5), (3, 5, 6, 7, 7))
    turn = around / math.pi * count + 0.5 * (rows % 2)
    middle = (np.floor(turn) + 0.5 - 0.5 * (rows % 2)) / count * math.pi
    wide = np.maximum(np.hypot(x, z - 0.06), 0.05)
    a = (around - middle) * wide + 0.012 * np.sin(rows * 7 + middle * 9)
    b = y + 0.62 - (rows + 0.5) * 0.092 + 0.012 * np.sin(rows * 5 + middle * 13)
    arc = smooth(0.0052, 0.0022, np.abs(b - 9 * a * a + 0.008)) * smooth(0.031, 0.022, np.abs(a))
    belly = smooth(0.0, -0.1, y) * (rows > 0) * (rows < 6) * (1 - under)
    color = lay(color, 0.42 * arc * belly, BROWN)
    return paint_head(color, p)


def paint_head(color, p):
    x, y, z = p.T
    back, front, half = outline(NECK, np.clip(y, 0.1, 0.79))
    turn = np.arctan2(x, z - (back + front) / 2)
    # Límec: dlouhá pírka, vpředu níž než vzadu. Spodní okraj má tvar obloučků s tmavou linkou.
    low = np.interp(turn, (0, 0.9, 1.7, 2.4, math.pi), (0.045, 0.055, 0.125, 0.15, 0.15))
    # Záda jsou vodorovná, místo výšky tam límec končí podle vzdálenosti od krku.
    y = y - 1.1 * np.maximum(0.05 - z, 0) * smooth(1.2, 1.9, turn)
    size = math.pi / 11.5
    across = (turn / size + 0.5) % 1.0 - 0.5
    order = np.floor(turn / size + 0.5)
    tip = low + 0.016 * np.sin(order * 2.4) + 0.06 * (1 - np.sqrt(np.clip(1 - (2 * across) ** 2, 0, 1)))
    is_front = smooth(-0.3, -0.25, z)
    gold = by_height(GOLD, y - low + 0.045 * smooth(0.5, 0.2, y))
    # Tahy podél pírek.
    fade = smooth(0.40, 0.15, y - low)
    hairs = np.sin(turn * 47 + 2.5 * np.sin(y * 13 + order)) + 0.6 * np.sin(turn * 83 + 3 * np.sin(y * 9))
    gold *= 1 + 0.035 * (hairs * fade)[:, None]
    # Druhá, vyšší řada obloučků je jen naznačená.
    upper = (turn / size) % 1.0 - 0.5
    lift = low + 0.115 + 0.055 * (1 - np.sqrt(np.clip(1 - (2 * upper) ** 2, 0, 1)))
    gold = shade(gold, 0.30 * np.exp(-(((y - lift) / 0.007) ** 2)), 0.62)
    gold = shade(gold, 0.35 * smooth(0.0, -0.03, y - lift) * smooth(-0.09, -0.02, y - lift), 0.82)
    gold = shade(gold, 0.9 * smooth(0.013, 0.008, y - tip), 0.62)
    # Pod límcem je na těle měkký stín.
    color = shade(color, 0.5 * smooth(-0.05, 0.0, y - tip) * is_front, 0.84)
    color = lay(color, smooth(-0.002, 0.002, y - tip) * is_front, gold)
    away = np.hypot((turn - CHEEK[0]) * 0.262, y - CHEEK[1]) / CHEEK_SIZE
    color = lay(color, 0.88 * smooth(1.12, 0.86, away) * smooth(0.35, 0.4, y), (0.98, 0.51, 0.43))
    a, b = (turn - EYE[0]) * np.maximum((front - back) / 2, half), y - EYE[1]
    near = (y > 0.45) & (y < 0.79) & (turn < 1.3)
    brow = stroke(a[near], b[near], ((-0.048, 0.118), (0.006, 0.142), (0.058, 0.100)), 0.0028, 0.0022)
    color[near] = lay(color[near], 0.75 * brow, BROWN)
    opened, closed = color.copy(), color
    opened[near] = open_eye(color[near], a[near], b[near])
    closed[near] = closed_eye(color[near], a[near], b[near])
    return opened, closed


def open_eye(color, a, b):
    def disc(x, y, wide, high):
        return smooth(1 + 0.0016 / wide, 1 - 0.0016 / wide, np.hypot((a - x) / wide, (b - y) / high))

    wide, high = EYE_SIZE
    for lash in LASHES:
        color = lay(color, stroke(a, b, lash, 0.0042, 0.0016), INK)
    color = lay(color, disc(0, 0, wide, high), INK)
    color = lay(color, disc(0, 0, wide - 0.006, high - 0.006), (1.0, 0.99, 0.97))
    color = lay(color, disc(-0.004, -0.004, 0.042, 0.055), (0.42, 0.24, 0.12))
    pupil = disc(-0.004, -0.002, 0.034, 0.047)
    color = lay(color, pupil, (0.10, 0.06, 0.05))
    color = lay(color, 0.8 * pupil * smooth(-0.012, -0.036, b), (0.46, 0.27, 0.15))
    color = lay(color, disc(-0.013, 0.021, 0.0155, 0.0175), (1, 1, 1))
    return lay(color, 0.95 * disc(0.010, -0.017, 0.0065, 0.0075), (0.93, 0.92, 0.92))


def closed_eye(color, a, b):
    """Víčko má barvu hlavy, je na něm jen slabý stín a pod ním oblouk řas."""
    wide, high = EYE_SIZE
    lid = smooth(1.0, 0.86, np.hypot(a / wide, (b - 0.002) / high))
    color = shade(color, 0.6 * lid * smooth(0.05, -0.03, b), 0.93)
    line = np.abs(b + 0.034 - 9.5 * a * a)
    color = lay(color, smooth(0.0052, 0.0030, line) * smooth(wide - 0.002, wide - 0.006, np.abs(a)), INK)
    for lash in SLEEPY_LASHES:
        color = lay(color, stroke(a, b, lash, 0.0040, 0.0016), INK)
    return color


def paint_wing(marks):
    """Kreslí se v bodech obrázku. Na líci je tloušťka kladná, na rubu záporná."""
    x, y = marks[:, 0] * 1024, marks[:, 1] * 1024
    thick, is_inner = np.abs(marks[:, 2]), marks[:, 2] < 0
    dx, dy = x - 452, y - 538
    far, turn = np.hypot(dx, dy * 1.12), np.arctan2(dy, dx)
    color = lay(plain(len(x), (1.0, 0.89, 0.70)), 0.55 * smooth(560, 640, y), (0.95, 0.75, 0.55))
    # Tři řady: krátká peříčka na rameni, hnědší pás a dlouhé letky.
    for start, size, paint, line in (
        (92, 0.30, (0.95, 0.77, 0.56), 0.35),
        (142, 0.25, (0.86, 0.64, 0.44), 0.6),
        (184, 0.21, (0.95, 0.77, 0.58), 0.85),
    ):
        across = (turn / size + 0.5) % 1.0 - 0.5
        rim = far - start + 26 * (1 - np.sqrt(np.clip(1 - (2 * across) ** 2, 0, 1)))
        color = lay(color, smooth(-1.5, 1.5, rim), paint)
        color = shade(color, 0.5 * smooth(26, 2, rim) * smooth(-1.5, 1.5, rim), 0.85)
        color = lay(color, line * smooth(6.5, 1.0, rim) * smooth(-2.5, 0, rim), (0.66, 0.42, 0.25))
    ends = smooth(180, 200, far)
    for angle in (-0.13, 0.06, 0.25):
        away = np.abs(dy - math.tan(angle) * dx - 0.00035 * (dx - 200) ** 2 * np.sign(angle))
        color = lay(color, 0.75 * ends * smooth(3.6, 1.6, away), (0.62, 0.38, 0.22))
        color = shade(color, 0.4 * ends * smooth(16, 2, away), 0.9)
    color = lay(color, 0.65 * smooth(0.52, 0.30, thick), (0.70, 0.46, 0.28))
    # Rub je světlejší a kresba na něm slabší.
    return np.where(is_inner[:, None], 0.45 * color + 0.55 * np.array([0.99, 0.85, 0.66]), color)


def paint_tail(marks):
    """Kořen pírka je krémový, špička hnědá, přechod roztřepený."""
    t, s, light = marks.T
    jagged = t + 0.09 * np.abs(((s * 1.6 + 5) % 1) - 0.5) * 2 - 0.05 * np.abs(s)
    brown = lay(plain(len(t), (0.93, 0.70, 0.48)), light, (0.72, 0.46, 0.28))
    brown = lay(brown, 0.45 * smooth(0.75, 1.0, t), (0.80, 0.55, 0.35))
    start = 0.40 - 0.12 * light
    color = lay(plain(len(t), (1.0, 0.88, 0.70)), smooth(start, start + 0.09, jagged), brown)
    color *= (1 + 0.03 * np.sin((t - np.abs(s) * 0.25) * 70) * smooth(0.1, 0.4, np.abs(s)))[:, None]
    color = shade(color, 0.35 * smooth(0.12, 0.04, np.abs(s)) * smooth(0.25, 0.4, t) * smooth(0.95, 0.8, t), 0.7)
    return shade(color, smooth(0.72, 0.98, np.abs(s)) * (0.35 + 0.65 * smooth(0.2, 0.5, t)), 0.68)


def paint_leg(marks):
    along, turn, is_toe = marks[:, 0], marks[:, 1], marks[:, 2] > 0.5
    front = np.cos(turn * math.tau)
    color = lay(plain(len(along), (0.93, 0.55, 0.19)), smooth(-0.5, 0.6, front), (1.0, 0.66, 0.26))
    ring = np.abs((along + 0.008 * front) / 0.034 % 1.0 - 0.5)
    shank = ~is_toe * smooth(0.0, 0.5, front) * smooth(-0.87, -0.85, along)
    color = lay(color, 0.55 * smooth(0.09, 0.03, ring) * shank, (0.78, 0.42, 0.13))
    return shade(color, is_toe * smooth(-0.2, -0.8, front), 0.86)


def paint_comb(marks):
    y, thick = marks[:, 1] * 1024, np.abs(marks[:, 2])
    color = lay(plain(len(y), (0.94, 0.37, 0.31)), smooth(60, 160, y), (0.86, 0.28, 0.25))
    return lay(color, 0.75 * smooth(0.55, 0.25, thick), (0.72, 0.18, 0.16))


def paint_wattle(marks):
    x, y = marks[:, 0] * 1024, marks[:, 1] * 1024
    color = lay(plain(len(y), (0.82, 0.25, 0.23)), smooth(310, 365, y), (0.92, 0.35, 0.31))
    middle = np.array(WATTLE).mean(0)
    away = np.hypot((x - middle[0]) / 26, (y - middle[1]) / 42)
    return lay(color, 0.55 * smooth(0.72, 1.0, away), (0.70, 0.16, 0.15))


def paint_beak(marks):
    t, high, is_upper = marks[:, 0], marks[:, 1], marks[:, 2] > 0.5
    color = lay(plain(len(t), (0.97, 0.66, 0.26)), smooth(-0.1, 0.8, high), (1.0, 0.78, 0.38))
    color = lay(color, 0.45 * smooth(0.6, 1.0, t), (0.93, 0.56, 0.20))
    color = lay(color, 0.85 * smooth(-0.12, -0.4, high), (0.58, 0.22, 0.07))
    nostril = np.exp(-(((t - 0.42) / 0.09) ** 2) - ((high - 0.42) / 0.09) ** 2)
    color = lay(color, 0.7 * nostril, (0.62, 0.30, 0.09))
    lower = lay(plain(len(t), (0.88, 0.56, 0.26)), smooth(-0.1, 0.3, high), (0.50, 0.15, 0.05))
    return np.where(is_upper[:, None], color, lower)


PAINTERS = {
    "wing": paint_wing,
    "wattle": paint_wattle,
    "tail": paint_tail,
    "leg": paint_leg,
    "comb": paint_comb,
    "beak": paint_beak,
    "tail_middle": paint_tail,
}


def main():
    data = np.load(WORK / "mesh.npz")
    every = np.column_stack([data["points"], data["marks"], data["part"]])
    values, used = spread(every, data["uv"], data["loops"], data["corners"], SIZE)
    p, marks, part = values[:, :3], values[:, 3:6], values[:, 6].round().astype(int)
    opened, closed = np.zeros((len(p), 3)), np.zeros((len(p), 3))
    for index, name in enumerate(PARTS):
        mine = part == index
        if name == "body":
            opened[mine], closed[mine] = paint_body(p[mine])
        else:
            opened[mine] = closed[mine] = PAINTERS[name](marks[mine])
    save(opened, used, OUTPUT / "mother_model.png", SHRINK)
    save(closed, used, OUTPUT / "mother_model_blink.png", SHRINK)


main()

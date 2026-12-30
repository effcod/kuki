"""Krok 1: postaví díly slepičky ve správném postoji.

Spouští ho tools/build_mother_model.sh.
Tvar z TripoSG má hlavu stočenou o 68 stupňů, nohy za sebou, křídla přirostlá k tělu a hřebínek napříč.
Proto se z něj berou míry těla a z obrázku obrysy křídla, hřebínku a laloku, a díly se postaví znovu a souměrně.
Každý bod má značku pro malování (tři čísla), její význam je u každého dílu jiný, viz paint.py.
"""

import math
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator, splev, splprep
from scipy.spatial import Delaunay, cKDTree

sys.path[:0] = [str(Path(__file__).parent), str(Path(__file__).parent.parent / "four_legs")]
from common import smooth
from plan import BONES, COMB, PIXELS, RUMP, TAIL, TAIL_MIDDLE, TORSO, NECK, WATTLE, WING, WING_LONGER, outline


def tube(rings, around):
    """Stěny mezi prstenci bodů, oba konce uzavřené."""
    faces = []
    for r in range(rings - 1):
        for i in range(around):
            a, b = r * around + i, r * around + (i + 1) % around
            faces += [(a, b, b + around), (a, b + around, a + around)]
    last = (rings - 1) * around
    faces += [(0, i + 1, i) for i in range(1, around - 1)]
    faces += [(last, last + i, last + i + 1) for i in range(1, around - 1)]
    return np.array(faces)


def loft(rows, rings=60, around=64):
    """Tělo z obrysů: v každé výšce elipsa."""
    rows = np.array(rows, float)
    steps = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rows, axis=0), axis=1))]
    y, back, front, half = PchipInterpolator(steps, rows)(np.linspace(0, steps[-1], rings)).T
    turn = np.linspace(0, math.tau, around, endpoint=False)
    points = np.stack(
        [
            np.outer(np.maximum(half, 1e-3), np.sin(turn)),
            np.repeat(y[:, None], around, 1),
            ((front + back) / 2)[:, None] + np.outer(np.maximum((front - back) / 2, 1e-3), np.cos(turn)),
        ],
        -1,
    )
    return points.reshape(-1, 3), tube(rings, around)


def ellipsoid(middle, size, tilt):
    rings, around = 24, 32
    down, turn = np.meshgrid(np.linspace(0.02, math.pi - 0.02, rings), np.linspace(0, math.tau, around, False), indexing="ij")
    ball = np.stack([np.sin(down) * np.sin(turn), -np.cos(down), np.sin(down) * np.cos(turn)], -1).reshape(-1, 3) * size
    a = math.radians(-tilt)
    x, y, z = ball.T
    return np.stack([x, y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)], -1) + middle, tube(rings, around)


def pillow(pixels, step, bulge):
    """Vyplní obrys z obrázku body. Vrátí body, trojúhelníky lícu a jak je které místo tlusté (0 na kraji)."""
    ring = np.array(pixels, float)
    curve = splev(np.linspace(0, 1, 2000, endpoint=False), splprep(np.vstack([ring, ring[:1]]).T, s=len(ring) * 2.0, per=True)[0])
    curve = np.stack(curve, -1)
    length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(curve, axis=0), axis=1))]
    count = int(length[-1] / step)
    rim = np.stack([np.interp(np.linspace(0, length[-1], count, False), length, curve[:, i]) for i in (0, 1)], -1)
    low, high = rim.min(0), rim.max(0)
    x, y = np.meshgrid(np.arange(low[0], high[0], step), np.arange(low[1], high[1], step * 0.87))
    x[1::2] += step / 2
    grid = np.stack([x.ravel(), y.ravel()], -1)
    away = cKDTree(curve).query(grid)[0]
    spots = np.vstack([rim, grid[inside(grid, curve) & (away > 0.6 * step)]])
    faces = Delaunay(spots).simplices
    faces = faces[inside(spots[faces].mean(1), curve)]
    a, b, c = (spots[faces[:, i]] for i in range(3))
    turned = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]) < 0
    faces[turned] = faces[turned][:, ::-1]
    away = cKDTree(curve).query(spots)[0]
    away[:count] = 0
    t = np.clip(away / bulge, 0, 1)
    thick = np.sqrt(1 - (1 - t) ** 2)
    # Hřeben uprostřed, kde se vzdálenosti od krajů potkávají, se zakulatí.
    pairs = np.vstack([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    pairs = np.vstack([pairs, pairs[:, ::-1]])
    around = np.bincount(pairs[:, 0], minlength=len(spots))
    for _ in range(4):
        mean = np.bincount(pairs[:, 0], thick[pairs[:, 1]], minlength=len(spots)) / around
        thick[count:] = mean[count:]
    return spots, faces, thick, count


def inside(spots, ring):
    """Leží bod uvnitř uzavřené čáry?"""
    result = np.zeros(len(spots), bool)
    for (ax, ay), (bx, by) in zip(ring[::4], np.roll(ring[::4], -1, axis=0)):
        cross = (ay > spots[:, 1]) != (by > spots[:, 1])
        result ^= cross & (spots[:, 0] < (bx - ax) * (spots[:, 1] - ay) / (by - ay + 1e-12) + ax)
    return result


def two_sided(front, back, faces, marks, rim):
    """Líc a rub spojené po obvodu, kde mají stejné body."""
    count = len(front)
    if not np.allclose(front[:rim], back[:rim]):
        # Kraj má svou tloušťku, líc a rub spojí úzká stěna.
        here, there = np.arange(rim), np.roll(np.arange(rim), -1)
        edges = np.vstack([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
        if not (edges == [0, 1]).all(1).any():
            here, there = there, here
        side = np.vstack([np.stack([there, here, here + count], -1), np.stack([there, here + count, there + count], -1)])
        return np.vstack([front, back]), np.vstack([faces, faces[:, ::-1] + count, side]), np.vstack(marks)
    index = np.r_[np.arange(rim), np.arange(count, 2 * count - rim)]
    points = np.vstack([front, back[rim:]])
    return points, np.vstack([faces, index[faces][:, ::-1]]), np.vstack([marks[0], marks[1][rim:]])


def body_half_width(y, z):
    back, front, half = outline(TORSO, y)
    return half * np.sqrt(np.clip(1 - ((z - (back + front) / 2) / ((front - back) / 2 + 1e-6)) ** 2, 0, 1))


def wing():
    """Značka: místo na obrázku a tloušťka, na rubu záporná."""
    spots, faces, thick, rim = pillow(WING, 17, 62)
    shoulder = np.array(BONES["wing_l_1"][0])
    z, y = -(spots[:, 0] - 509) / PIXELS, (505 - spots[:, 1]) / PIXELS + 0.09
    z = np.where(z < shoulder[2], shoulder[2] + (z - shoulder[2]) * WING_LONGER, z)
    # Vzadu se tělo sbíhá k ocasu, křídlo jde rovněji.
    along = -0.12 + 0.2 * np.tanh((np.minimum(z, 0.3) + 0.12) / 0.2)
    base = np.maximum(body_half_width(np.clip(y, -0.35, 0.12), along), 0.3)
    base -= 0.5 * np.maximum(y - 0.08, 0)
    # U ramene je křídlo napůl v těle, konec se drží těsně nad ním.
    base += 0.006 - 0.024 * smooth(-0.05, 0.12, z)
    sides = [np.stack([base + part * thick, y, z], -1) for part in (0.075, -0.012)]
    marks = [np.column_stack([spots / 1024, one * thick]) for one in (1.0, -1.0)]
    return two_sided(*sides, faces, marks, rim)


def comb():
    """Značka: místo na obrázku a tloušťka, vpravo záporná."""
    spots, faces, thick, rim = pillow(COMB, 6.5, 20)
    y = 0.812 - (spots[:, 1] - 122) / PIXELS
    z = 0.52 - (spots[:, 0] - 273) / PIXELS * 1.1
    # Přední cíp leží na čele.
    z += 0.075 * smooth(0.8, 0.69, y)
    rim_half = 0.007 + 0.011 * smooth(0.68, 0.78, y)
    sides = [np.stack([part * (rim_half + 0.04 * thick), y, z], -1) for part in (1.0, -1.0)]
    marks = [np.column_stack([spots / 1024, one * thick]) for one in (1.0, -1.0)]
    return two_sided(*sides, faces, marks, rim)


def wattle():
    """Značka: místo na obrázku a tloušťka, na rubu záporná."""
    spots, faces, thick, rim = pillow(WATTLE, 9, 26)
    y = 0.51 - (spots[:, 1] - 300) / PIXELS * 1.08
    x = 0.041 + (spots[:, 0] - 306) / PIXELS * 0.86
    z = outline(NECK, y)[1] + 0.012 - 0.35 * np.maximum(0.38 - y, 0) - 0.4 * x * x + 0.02 * smooth(0.45, 0.36, y)
    sides = [np.stack([x, y, z + part * thick], -1) for part in (0.055, -0.045)]
    marks = [np.column_stack([spots / 1024, one * thick]) for one in (1.0, -1.0)]
    return two_sided(*sides, faces, marks, rim)


def beak():
    """Horní a dolní půlka. Značka: po délce, výška v průřezu (dolů -1, nahoru 1), horní (1) nebo dolní (0)."""
    parts = []
    for upper, length, half, up, down, y0, drop in (
        (1.0, 0.175, 0.084, 0.064, 0.02, 0.568, 0.036),
        (0.0, 0.125, 0.064, 0.012, 0.046, 0.552, 0.016),
    ):
        rings, around, points, marks = 9, 14, [], []
        for t in np.sin(np.linspace(0, math.pi / 2, rings)):
            size = max(math.sqrt(max(1 - t**1.7, 0)), 0.03)
            for turn in np.linspace(0, math.tau, around, endpoint=False):
                s, c = math.sin(turn), math.cos(turn)
                high = up * c if c > 0 else down * c
                points.append((half * size * s, y0 + high * size - drop * t**2.2, 0.545 + length * t))
                marks.append((t, c, upper))
        parts.append((np.array(points), tube(rings, around), np.array(marks)))
    return joined(parts)


def feather(root, tip, half, lean, twist, light):
    """Pírko ocasu. Značka: po délce, po šířce a sytost hnědé."""
    rings, around, side = 9, 8, np.array([1.0, 0, 0])
    lean, twist = math.radians(lean), math.radians(twist)
    root, tip = np.array([0, *root]), np.array([0, *tip])
    way = tip - root
    length = np.linalg.norm(way)
    way /= length
    up = np.cross(side, way)
    # Natočením kolem své délky se pírko ukáže i zezadu.
    across = up * math.cos(twist) + side * math.sin(twist)
    face = side * math.cos(twist) - up * math.sin(twist)
    points, marks = [], []
    for t in np.sin(np.linspace(0, math.pi / 2, rings)):
        round_tip = math.sqrt(max(1 - max(0, (t - 0.55) / 0.45) ** 2.3, 0))
        wide = half * max(0.03, (0.45 + 0.55 * smooth(0, 0.6, t)) * round_tip)
        out = side * (0.02 + math.tan(lean) * length * t - 0.05 * t * t) if lean else 0
        for turn in np.linspace(0, math.tau, around, endpoint=False):
            s, c = math.cos(turn), math.sin(turn)
            points.append(root + way * t * length + across * s * wide + out + face * 0.03 * c * math.sqrt(wide / half))
            marks.append((t, s, light))
    return np.array(points), tube(rings, around), np.array(marks)


def tail():
    return joined([feather(*row) for row in TAIL])


def tail_middle():
    """Prostřední pírka zakryjí mezeru mezi levou a pravou půlkou."""
    return joined([feather(*row) for row in TAIL_MIDDLE])


def leg():
    """Noha a čtyři prsty. Značka: výška nebo délka prstu, natočení dokola, noha (0) nebo prst (1)."""
    x, _, z = BONES["leg_l_1"][0]
    turns = np.linspace(0, math.tau, 10, endpoint=False)
    heights = np.array([-0.42, -0.5, -0.57, -0.64, -0.67, -0.7, -0.73, -0.77, -0.82, -0.87, -0.905])
    radii = np.interp(heights, (-0.9, -0.7, -0.42), (0.037, 0.041, 0.047))
    points = [(x + r * math.sin(a), y, z + r * math.cos(a)) for y, r in zip(heights, radii) for a in turns]
    marks = [(y, a / math.tau, 0) for y in heights for a in turns]
    parts = [(np.array(points), tube(len(heights), 10), np.array(marks))]
    for angle, length in ((8, 0.21), (-32, 0.19), (48, 0.19), (188, 0.13)):
        way = np.array([math.sin(math.radians(angle)), 0, math.cos(math.radians(angle))])
        side = np.array([way[2], 0, -way[0]])
        points, marks = [], []
        for t in np.linspace(0, 1, 9):
            along = -0.034 + (length + 0.034) * (0.5 - 0.5 * math.cos(math.pi * t))
            ends = min(along + 0.034, length - along) / 0.034
            r = 0.034 * math.sqrt(max(1 - max(0, 1 - ends) ** 2, 0.002))
            for a in turns[::1]:
                spot = np.array([x, -0.918, z - 0.01]) + way * along + side * r * math.sin(a)
                points.append(spot + [0, r * math.cos(a), 0])
                marks.append((along / length, a / math.tau, 1))
        parts.append((np.array(points), tube(9, 10), np.array(marks)))
    return joined(parts)


def outward(points, faces):
    """Trojúhelníky otočené lícem ven, pozná se to podle objemu."""
    a, b, c = (points[faces[:, i]] for i in range(3))
    return faces if (np.cross(a, b) * c).sum() > 0 else faces[:, ::-1]


def joined(parts):
    shift, points, faces, marks = 0, [], [], []
    for part_points, part_faces, part_marks in parts:
        points.append(part_points)
        faces.append(outward(part_points, part_faces) + shift)
        marks.append(part_marks)
        shift += len(part_points)
    return np.vstack(points), np.vstack(faces), np.vstack(marks)


def main():
    parts = {"torso": loft(TORSO), "neck": loft(NECK), "rump": ellipsoid(*RUMP)}
    for build in (wing, wattle, tail, leg, comb, beak, tail_middle):
        parts[build.__name__] = build()
    saved = {}
    for name, part in parts.items():
        part = (part[0], outward(*part[:2]), *part[2:])
        for key, values in zip(("points", "faces", "marks"), part):
            saved[f"{name}_{key}"] = values
        print("DÍL", name, "trojúhelníků", len(part[1]))
    np.savez(Path(sys.argv[1]) / "parts.npz", **saved)


main()

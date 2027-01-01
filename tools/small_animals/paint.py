"""Krok 2: namaluje srst, obličej a oblečení a uloží textury s otevřenýma a zavřenýma očima, pavoukovi i zamračenou a žížalce i duhovou.

Spouští ho tools/build_small_animals.sh. Barví podle místa ve 3D, proto na modelu nejsou vidět švy textury.
"""
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
sys.path[:0] = [str(HERE), str(HERE.parent / "four_legs")]
import beetles
import worm
from plan import ANIMALS, LEG
from texture import save, spread

NAME, WORK, OUTPUT = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
PLAN = (ANIMALS | beetles.BEETLES | {"worm": worm.worm})[NAME]()
# Žížalka je ve hře malá, stačí jí poloviční textura.
SIZE, SHRINK = 2048, 4 if NAME == "worm" else 2
rgb = lambda text: np.array([int(text[i : i + 2], 16) for i in (0, 2, 4)]) / 255
COLORS = {
    "mouse": {"fur": "8d8a8c", "ear": "8d8a8c", "skin": "f3a6a8", "nose": "e8717c", "scarf": "d8504a", "eye": "8d8a8c"},
    "spider": {"fur": "5f4a42", "leg": "53403a", "sock": "e06a4a", "cap": "4f86c9", "trim": "fff6e6", "eye": "5f4a42"},
} | beetles.COLORS | worm.COLORS
# Oči se malují zvlášť, srst pod nimi má barvu srsti, aby se kolem nich nerozpíjela.
EYES = {"mouse": "17110f"}
INK, WHISKER, CREAM = rgb("3a211b"), rgb("5b4a45"), rgb("fbe7c4")


def smooth(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mix(color, other, share):
    return color + (np.asarray(other) - color) * np.asarray(share)[:, None]


def away(points, middle, size):
    """1.0 na okraji elipsoidu, 0.0 uprostřed."""
    return np.linalg.norm((points - middle) / size, axis=1)


def band(points, spot, along, reach, width):
    """Proužek kolem nohy nebo čepičky."""
    near = smooth(reach * 1.15, reach, np.linalg.norm(points - spot, axis=1))
    return near * smooth(width * 1.2, width * 0.85, np.abs((points - spot) @ along))


def smile(color, points, middle, half, deep, thick, from_z):
    """Úsměv nakreslený na přední straně obličeje."""
    share = points[:, 0] / half
    line = middle - deep * (1 - share**2)
    here = smooth(1.05, 0.95, np.abs(share)) * (points[:, 2] > from_z)
    return mix(color, rgb("4a2a26"), here * smooth(thick * 1.25, thick * 0.75, np.abs(points[:, 1] - line)))


def paint_mouse(color, share, points, normals):
    x, y, z = points.T
    # Světlé bříško, náprsenka a tlamička.
    under = smooth(0.36, 0.22, y - 0.25 * np.clip(z, 0, 1)) * smooth(0.2, -0.4, normals[:, 1] - 0.6 * normals[:, 2] * (z > 0.1))
    muzzle = smooth(1.05, 0.85, away(points, (0, 0.425, 0.56), (0.15, 0.065, 0.2)))
    color = mix(color, rgb("efe6dc"), np.maximum(under, muzzle) * share("fur"))
    for ear in PLAN["ears"]:
        inside = smooth(1.04, 0.94, away(points, ear, (0.137, 0.137, 0.3))) * smooth(0.05, 0.3, normals[:, 2])
        color = mix(color, rgb("f7b3b5"), inside * share("ear"))
    for side in (1, -1):
        cheek = smooth(1.4, 0.5, away(points, (0.16 * side, 0.46, 0.51), (0.055, 0.045, 0.09)))
        color = mix(color, rgb("f58f8f"), 0.75 * cheek * share("fur"))
    return smile(color, points, 0.415, 0.055, 0.022, 0.009, 0.5)


def paint_spider(color, share, points, normals):
    for side in (1, -1):
        cheek = smooth(1.4, 0.6, away(points, (0.267 * side, 0.467, 0.32), (0.075, 0.055, 0.14)))
        color = mix(color, rgb("e8806c"), 0.7 * cheek * share("fur"))
    for spot, along in PLAN["stripes"]:
        color = mix(color, CREAM, band(points, spot, along, LEG * 1.9, 0.026))
    for (spot, along), reach in zip(PLAN["rings"], (0.24, 0.17, 0.11)):
        color = mix(color, rgb("fff6e6"), band(points, spot, along, reach, 0.024) * share("cap"))
    return smile(color, points, 0.453, 0.133, 0.053, 0.012, 0.2)


def paint_eyes(color, points, look, skin):
    """look: open, blink nebo angry. skin je barva víček."""
    for eye in PLAN["eyes"]:
        side = 1 if eye["middle"][0] > 0 else -1
        way = (points - eye["middle"]) / eye["radii"]
        near = np.linalg.norm(way, axis=1)
        way = way / (near[:, None] + 1e-9)
        front = np.array(eye["look"]) / np.linalg.norm(eye["look"])
        up = np.array([0, 1, 0]) - front[1] * front
        up /= np.linalg.norm(up)
        right = np.cross(up, front)
        height, aside = way @ up, way @ right
        dot = lambda to, low: smooth(low - 0.02, low + 0.02, way @ (to / np.linalg.norm(to)))
        sleepy = eye["kind"] == "sleepy"
        ball = np.tile(rgb(EYES.get(NAME, "fffaf0")), (len(points), 1))
        if eye["kind"] != "bead":
            ball = mix(ball, rgb("17110f"), dot(front, 0.7))
        ball = mix(ball, (1, 1, 1), dot(front + 0.36 * up + 0.3 * right, 0.955))
        ball = mix(ball, (1, 1, 1), dot(front - 0.3 * up - 0.26 * right, 0.985))
        if look == "blink":
            ball = np.tile(skin * 0.95, (len(points), 1))
            ball = mix(ball, INK, smooth(0.17, 0.1, np.abs(height + 0.1 + 0.35 * (1 - aside**2))))
        elif sleepy:
            # Ospalé víčko, při hněvu sklopené k sobě.
            edge = 0.28 if look == "open" else 0.16 + 0.6 * aside * side
            ball = mix(ball, skin * 0.92, smooth(-0.03, 0.03, height - edge))
            ball = mix(ball, INK, smooth(0.1, 0.06, np.abs(height - edge)))
        elif eye["kind"] == "round":
            # Zezadu je oko schované pod víčkem.
            ball = mix(ball, skin * 0.85, smooth(-0.02, -0.1, way @ front))
        color = mix(color, ball, smooth(1.16, 1.1, near))
    return color


def paint_worm(color, share, points, normals):
    return smile(worm.paint_rings(color, share, points, normals), points, 0.796, 0.05, 0.024, 0.012, 0.1)


PAINTERS = {"mouse": paint_mouse, "spider": paint_spider, "worm": paint_worm} | beetles.PAINTERS


def main():
    data = np.load(WORK / "model.npz")
    every = np.concatenate([data["points"], data["normals"], data["paint"], data["open_air"][:, None]], axis=1)
    values, used = spread(every, data["uv"], data["loops"], data["corners"], SIZE)
    points, normals, paint, open_air = values[:, :3], values[:, 3:6], values[:, 6:-1], values[:, -1]
    normals = normals / (np.linalg.norm(normals, axis=1, keepdims=True) + 1e-9)
    kinds = list(data["kinds"])
    share = lambda kind: paint[:, kinds.index(kind)]
    color = sum(share(kind)[:, None] * rgb(text) for kind, text in COLORS[NAME].items())
    coats = {"": (color, rgb(COLORS[NAME]["eye"]))}
    if NAME == "worm":
        coats["_rainbow"] = (worm.rainbow(points, share), rgb(worm.RAINBOW[0]))
    # Malované světlo shora a stín mezi díly, stejně jako u ostatních zvířat.
    light = 1.12 * (0.76 + 0.24 * smooth(-0.7, 0.7, normals[:, 1])) * (0.7 + 0.3 * smooth(0.1, 0.85, open_air))
    strip = np.zeros_like(used)
    strip[int(SIZE * 0.97) :] = True
    looks = {"open": "", "blink": "_blink"} | ({"angry": "_angry"} if NAME == "spider" else {})
    for coat, (color, skin) in coats.items():
        color = PAINTERS[NAME](color, share, points, normals)
        for look, ending in looks.items():
            texture = np.zeros((SIZE, SIZE, 3))
            texture[used] = paint_eyes(color, points, look, skin) * light[:, None]
            texture[strip] = WHISKER
            save(texture[used | strip], used | strip, OUTPUT / f"{NAME}_model{coat}{ending}.png", SHRINK)


main()

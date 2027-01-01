"""Žížalka: kroužky nad sebou, kulatá hlava a kost v každém kroužku, aby se ohýbala celá. Ohýbá ji world/worm_body.gd.

Osy a zápis dílů jsou v plan.py. Stojí rovně, kolik z ní kouká ze země, určuje hra. Duhová má jiné jen barvy.
"""
import numpy as np

from plan import ball

RINGS, STEP, FIRST = 9, 0.078, 0.05
HEAD, HEAD_SIZE = np.array([0, 0.83, 0.01]), np.array([0.185, 0.17, 0.175])
GROOVE = "c9606e"
# Od hlavy dolů, co kroužek, to barva. Pod nimi je růžová jako obyčejná.
RAINBOW = ("ff6f6f", "ffa04a", "ffd84d", "7fd069", "5bb4ee", "a98be8")
COLORS = {"worm": {"body": "ee8c94", "head": "f0949a", "eye": "f0949a"}}

rgb = lambda text: np.array([int(text[i : i + 2], 16) for i in (0, 2, 4)]) / 255


def smooth(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mix(color, other, share):
    return color + (np.asarray(other) - color) * np.asarray(share)[:, None]


def worm():
    bones, parts = {}, []
    for i in range(RINGS):
        y = FIRST + STEP * i
        thick = np.interp(y, (0.05, 0.2, 0.4), (0.075, 0.13, 0.155))
        bones[f"ring_{i + 1}"] = ((0, y - STEP / 2, 0), (0, y + STEP / 2, 0), f"ring_{i}" if i else None)
        parts.append(ball(f"ring_{i + 1}", "body", (0, y, 0), (thick, 0.085 if i else 0.05, thick), blend=0.012))
    bones["head"] = ((0, FIRST + STEP * (RINGS - 0.5), 0), (0, 0.95, 0), f"ring_{RINGS}")
    parts.append(ball("head", "head", HEAD, HEAD_SIZE, blend=0.03))
    eyes = [
        {"middle": (0.077 * s, 0.868, 0.137), "radii": (0.06, 0.07, 0.045), "look": (0.1 * s, 0.42, 0.88), "kind": "round"}
        for s in (1, -1)
    ]
    parts += [ball("head", "eye", eye["middle"], eye["radii"], blend=0.006) for eye in eyes]
    return {
        "bones": bones, "parts": parts, "voxel": 0.0075, "faces": 3000, "floor": -0.02,
        "boost": (("head",), tuple(HEAD), 1.5),
        "eyes": eyes, "whiskers": [],
    }


def paint_rings(color, share, points, normals):
    """Světlejší bříško, tmavší rýhy mezi kroužky, tváře a odlesk."""
    x, y, _ = points.T
    color = mix(color, rgb("ffd3cb"), 0.6 * smooth(0.55, 1.0, normals[:, 2]) * share("body"))
    between = np.abs((y - FIRST) / STEP - np.round((y - FIRST) / STEP - 0.5) - 0.5)
    color = mix(color, color * rgb(GROOVE) / rgb(COLORS["worm"]["body"]), 0.8 * smooth(0.2, 0.05, between) * share("body"))
    for side in (1, -1):
        far = np.linalg.norm((points - (0.137 * side, 0.79, 0.115)) / (0.042, 0.032, 0.07), axis=1)
        color = mix(color, rgb("ef6b7b"), 0.6 * smooth(1.4, 0.5, far))
    way = np.array([-0.35, 1, 0.35]) / np.linalg.norm([-0.35, 1, 0.35])
    return mix(color, rgb("fff3ee"), 0.6 * smooth(0.93, 0.99, normals @ way) * share("head"))


def rainbow(points, share):
    """Základní barva duhové, kroužky a tvář se malují stejně jako na obyčejné."""
    color = np.tile(rgb(COLORS["worm"]["body"]), (len(points), 1))
    down = RINGS - 1 - np.round((points[:, 1] - FIRST) / STEP).astype(int)
    for i, text in enumerate(RAINBOW[1:]):
        color[down == i] = rgb(text)
    return mix(color, rgb(RAINBOW[0]), share("head") + share("eye"))

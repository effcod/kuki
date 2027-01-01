"""Broučci: tělo, kostra a běh jsou pro všechny druhy stejné, druh má jen vlastní díly, barvy a malování.

Osy a zápis dílů jsou v plan.py. Nový druh = funkce s díly, řádek v BEETLES, barvy v COLORS a malíř v PAINTERS. Jméno je beetle_ a klíč
z core/tuning.gd.
"""
import math

import numpy as np

from plan import ball, curve, tube

rgb = lambda text: np.array([int(text[i : i + 2], 16) for i in (0, 2, 4)]) / 255


def smooth(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mix(color, other, share):
    return color + (np.asarray(other) - color) * np.asarray(share)[:, None]


def beetle(parts, eyes, hips, out, far=0.17, thick=0.042, high=0.15):
    """Doplní k trupu a hlavě šest nohou a kostru. Každá noha má jednu kost, běh počítá world/beetle_body.gd."""
    bones = {"body": ((0, 0.24, -0.3), (0, 0.26, 0.16), None), "head": ((0, 0.26, 0.16), (0, 0.28, 0.42), "body")}
    parts = list(parts)
    for side, name in ((1, "l"), (-1, "r")):
        for i, z in enumerate(hips, 1):
            way = (0.1, 0.0, -0.1)[i - 1]
            hip = np.array([out * 0.75 * side, high, z])
            knee = np.array([(out + far * 0.55) * side, high + 0.055, z + way * 0.6])
            tip = np.array([(out + far) * side, 0.034, z + way])
            bone = f"leg{i}_{name}"
            bones[bone] = (tuple(hip), tuple(tip), "body")
            parts += [
                tube(bone, "leg", hip, knee, thick * 1.1, thick, 0.012),
                tube(bone, "leg", knee, tip, thick, thick * 0.85, 0.012),
                ball(bone, "foot", tip + (0.012 * side, -0.002, 0.02), (thick * 1.25, thick * 0.95, thick * 1.5), blend=0.01),
            ]
    parts += [ball("head", "eye", eye["middle"], eye["radii"], blend=0.006) for eye in eyes]
    return {
        "bones": bones, "parts": parts, "voxel": 0.0075, "faces": 5000, "floor": 0.004,
        "boost": (("head",), (0, 0.3, 0.35), 1.3),
        "eyes": eyes, "whiskers": [],
    }


def eyes_at(x, y, z, radii, look):
    return [{"middle": (x * s, y, z), "radii": radii, "look": (look[0] * s, look[1], look[2]), "kind": "round"} for s in (1, -1)]


def stag_beetle():
    parts = [
        ball("body", "belly", (0, 0.18, -0.16), (0.245, 0.12, 0.3), blend=0.012),
        ball("body", "wing", (0, 0.265, -0.19), (0.28, 0.21, 0.31), blend=0.012),
        ball("body", "chest", (0, 0.28, 0.09), (0.265, 0.19, 0.13), blend=0.012),
        ball("head", "head", (0, 0.275, 0.26), (0.235, 0.17, 0.15), blend=0.012),
    ]
    for s in (1, -1):
        way = curve([(0.1 * s, 0.25, 0.36), (0.225 * s, 0.29, 0.45), (0.265 * s, 0.35, 0.58), (0.2 * s, 0.4, 0.69), (0.09 * s, 0.42, 0.73)], 4)
        sizes = np.interp(np.linspace(0, 1, len(way)), (0, 0.5, 1), (0.05, 0.042, 0.02))
        parts += [tube("head", "horn", a, b, sizes[i], sizes[i + 1], 0.012) for i, (a, b) in enumerate(zip(way, way[1:]))]
        parts.append(tube("head", "horn", way[9], (0.14 * s, 0.36, 0.585), 0.032, 0.018, 0.02))
    eyes = eyes_at(0.165, 0.37, 0.315, (0.084, 0.096, 0.074), (0.26, 0.56, 0.78))
    return beetle(parts, eyes, hips=(0.11, -0.07, -0.26), out=0.235)


def chafer():
    parts = [
        ball("body", "belly", (0, 0.19, -0.12), (0.255, 0.14, 0.31), blend=0.012),
        ball("body", "wing", (0, 0.28, -0.14), (0.295, 0.245, 0.33), (4, 0, 0), 0.012),
        ball("body", "tail", (0, 0.19, -0.43), (0.085, 0.075, 0.1), (20, 0, 0), 0.05),
        ball("body", "chest", (0, 0.29, 0.14), (0.25, 0.205, 0.145), blend=0.012),
        ball("head", "head", (0, 0.285, 0.31), (0.212, 0.175, 0.155), blend=0.012),
        ball("head", "head", (0, 0.225, 0.43), (0.12, 0.075, 0.06), blend=0.06),
    ]
    for s in (1, -1):
        base = np.array([0.15 * s, 0.3, 0.64])
        parts.append(tube("head", "feeler", (0.07 * s, 0.27, 0.46), base, 0.022, 0.02, 0.012))
        for angle in (-40, -14, 12, 38):
            a = math.radians(angle)
            way = np.array([(0.45 * math.cos(a) - 0.85 * math.sin(a)) * s, 0.2, 0.85 * math.cos(a) + 0.45 * math.sin(a)])
            parts.append(tube("head", "fan", base, base + way * 0.12, 0.014, 0.025, 0.006))
    eyes = eyes_at(0.145, 0.375, 0.385, (0.088, 0.1, 0.076), (0.26, 0.55, 0.8))
    return beetle(parts, eyes, hips=(0.16, -0.03, -0.23), out=0.24)


def rose_chafer():
    parts = [
        ball("body", "belly", (0, 0.18, -0.1), (0.27, 0.13, 0.31), blend=0.012),
        ball("body", "wing", (0, 0.265, -0.15), (0.315, 0.22, 0.32), blend=0.012),
        ball("body", "wing", (0, 0.265, -0.03), (0.33, 0.205, 0.18), blend=0.06),
        ball("body", "chest", (0, 0.28, 0.16), (0.262, 0.185, 0.145), blend=0.012),
        ball("head", "head", (0, 0.27, 0.315), (0.2, 0.16, 0.15), blend=0.012),
    ]
    for s in (1, -1):
        root, middle, tip = (0.06 * s, 0.31, 0.44), (0.1 * s, 0.345, 0.55), (0.18 * s, 0.33, 0.65)
        parts += [
            tube("head", "feeler", root, middle, 0.02, 0.018, 0.01),
            tube("head", "feeler", middle, tip, 0.018, 0.018, 0.01),
            ball("head", "club", tip, (0.045, 0.04, 0.045), blend=0.012),
        ]
    eyes = eyes_at(0.14, 0.355, 0.375, (0.086, 0.098, 0.074), (0.24, 0.52, 0.82))
    return beetle(parts, eyes, hips=(0.16, -0.03, -0.23), out=0.26)


def seam(color, points, normals, share, dark, width=0.009):
    """Čára, kde se potkávají krovky."""
    here = smooth(width * 1.5, width * 0.6, np.abs(points[:, 0])) * smooth(-0.3, 0.1, normals[:, 1])
    return mix(color, rgb(dark), 0.85 * here * share("wing"))


def gloss(color, normals, share, kind, way, tight, strength, tint):
    """Namalovaný odlesk. Drží na broučkovi, ne na kameře, proto smí být v textuře."""
    way = np.array(way, float) / np.linalg.norm(way)
    return mix(color, rgb(tint), strength * smooth(tight[0], tight[1], normals @ way) * share(kind))


def paint_stag_beetle(color, share, points, normals):
    shell = np.clip(share("wing") + share("chest") + share("head"), 0, 1)
    color = mix(color, rgb("7583cf"), 0.75 * smooth(0.6, 1.0, normals[:, 1]) * shell)
    color = mix(color, rgb("6a3f93"), 0.7 * smooth(0.45, -0.1, normals[:, 1]) * shell)
    for s in (1, -1):
        color = gloss(color, normals, share, "wing", (0.5 * s, 1, 0.3), (0.93, 0.995), 0.75, "dbe6ff")
    color = gloss(color, normals, share, "chest", (0.3, 1, 0.4), (0.92, 0.995), 0.6, "dbe6ff")
    color = mix(color, rgb("ffd079"), 0.7 * smooth(0.4, 1.0, normals[:, 1]) * share("horn"))
    return seam(color, points, normals, share, "231d58")


def paint_chafer(color, share, points, normals):
    x, _, z = points.T
    up = normals[:, 1]
    # Podélné rýhy na krovkách a bílé zoubky na bocích bříška.
    lines = smooth(0.35, 0.85, np.cos(np.abs(x) / 0.066 * math.tau * (1 - 0.35 * np.clip(-z - 0.1, 0, 0.4)) + math.pi))
    color = mix(color, rgb("8f4519"), 0.5 * lines * smooth(0.0, 0.5, up) * share("wing"))
    color = mix(color, rgb("cf8642"), 0.55 * smooth(0.5, 0.9, up) * (1 - lines) * share("wing"))
    teeth = smooth(0.5, 0.8, np.cos((z + 0.02) / 0.1 * math.tau)) * smooth(0.1, 0.3, np.abs(normals[:, 0]))
    color = mix(color, rgb("fff1d6"), teeth * share("belly"))
    color = seam(color, points, normals, share, "5a2a12")
    for s in (1, -1):
        color = gloss(color, normals, share, "wing", (0.42 * s, 1, 0.25), (0.95, 0.985), 0.45, "ffe2b0")
    color = gloss(color, normals, share, "chest", (0, 1, 0.3), (0.8, 1.0), 0.5, "c47a4c")
    return gloss(color, normals, share, "head", (0, 1, 0.4), (0.7, 1.0), 0.4, "c98052")


def paint_rose_chafer(color, share, points, normals):
    shell = np.clip(share("wing") + share("chest") + share("head"), 0, 1)
    x, _, z = points.T
    up = normals[:, 1]
    # Duhový kov: nahoře zlatozelený, po stranách smaragdový, dole měděný.
    color = mix(color, rgb("a3c343"), 0.85 * smooth(0.55, 1.0, up) * shell)
    color = mix(color, rgb("1a7360"), 0.75 * smooth(0.5, 0.05, up) * shell)
    color = mix(color, rgb("e0a030"), 0.8 * smooth(0.12, -0.35, up) * shell)
    # Zlatý lem štítu a bílé cákance na krovkách.
    edge = np.abs(np.linalg.norm((points - (0, 0.28, 0.16)) / (0.262, 0.185, 0.145), axis=1) - 1)
    color = mix(color, rgb("ffd75a"), smooth(0.018, 0.008, edge) * smooth(0.07, 0.04, z) * share("chest"))
    for s in (1, -1):
        for at in ((0.17 * s, 0.43, -0.3), (0.235 * s, 0.36, -0.2), (0.09 * s, 0.4, -0.4)):
            splash = smooth(1.0, 0.85, np.linalg.norm((points - at) / (0.05, 0.09, 0.016), axis=1))
            color = mix(color, rgb("fff3c8"), 0.95 * splash * share("wing"))
        color = gloss(color, normals, share, "wing", (0.5 * s, 1, 0.35), (0.93, 0.995), 0.8, "f6fbd0")
    triangle = smooth(0.01, -0.01, np.abs(x) - 0.085 * (z + 0.12) / 0.17) * (z > -0.13)
    color = mix(color, rgb("ffc93c"), triangle * share("wing") * smooth(0.3, 0.6, up))
    color = seam(color, points, normals, share, "0e5a3c")
    return gloss(color, normals, share, "chest", (0.3, 1, 0.5), (0.92, 0.995), 0.65, "f6fbd0")


def paint_dark_beetle(color, share, points, normals):
    for s in (1, -1):
        color = gloss(color, normals, share, "wing", (0.5 * s, 1, 0.3), (0.86, 0.98), 0.8, "2f6fd0")
        color = gloss(color, normals, share, "wing", (0.5 * s, 1, 0.3), (0.965, 0.995), 0.8, "cfe4ff")
    color = gloss(color, normals, share, "chest", (0, 1, 0.3), (0.86, 1.0), 0.75, "3f7fdc")
    color = gloss(color, normals, share, "head", (0, 1, 0.4), (0.86, 1.0), 0.6, "3f7fdc")
    return seam(color, points, normals, share, "07080c")


# Tmavý brouk má tvar chrousta, liší se jen barvou.
BEETLES = {"beetle_stag": stag_beetle, "beetle_chafer": chafer, "beetle_rose_chafer": rose_chafer, "beetle_dark": chafer}
COLORS = {
    "beetle_stag": {
        "wing": "454a9e", "chest": "3d3a94", "head": "3d3a94", "belly": "2a2560", "leg": "35307c", "foot": "e99a45",
        "horn": "e99a45", "eye": "3d3a94",
    },
    "beetle_chafer": {
        "wing": "a9582a", "chest": "6b3520", "head": "85452a", "belly": "3f2419", "tail": "7a4023", "leg": "8a4826", "foot": "6b3520",
        "feeler": "8a4826", "fan": "e8a04c", "eye": "85452a",
    },
    "beetle_rose_chafer": {
        "wing": "2c9150", "chest": "1c9a62", "head": "1b8f5e", "belly": "8a4a1e", "leg": "b8682a", "foot": "8a4a1e", "feeler": "b8682a",
        "club": "ffc23a", "eye": "1b8f5e",
    },
    "beetle_dark": {
        "wing": "1b1d26", "chest": "171922", "head": "1d1f2a", "belly": "101117", "tail": "171922", "leg": "1d1f2a", "foot": "14151c",
        "feeler": "1d1f2a", "fan": "5f7fae", "eye": "1d1f2a",
    },
}
PAINTERS = {
    "beetle_stag": paint_stag_beetle, "beetle_chafer": paint_chafer, "beetle_rose_chafer": paint_rose_chafer,
    "beetle_dark": paint_dark_beetle,
}

"""Z čeho se myška a pavouk skládají: oblé díly, kosti a oči.

Osy hry v metrech: x na levý bok, y nahoru, z dopředu. Počátek je na zemi mezi nohama.
Díl je zúžený váleček (začátek, konec, dva poloměry) nebo elipsoid (střed, poloměry, sklon ve stupních).
K dílu patří kost, která s ním hýbe, a barva z paint.py.
"""
import math

import numpy as np


def tube(bone, paint, start, end, r1, r2, blend=0.03):
    return {"kind": "tube", "bone": bone, "paint": paint, "a": tuple(start), "b": tuple(end), "r": (r1, r2), "blend": blend}


def ball(bone, paint, middle, radii, tilt=(0, 0, 0), blend=0.05):
    radii = radii if hasattr(radii, "__len__") else (radii,) * 3
    return {"kind": "ball", "bone": bone, "paint": paint, "a": tuple(middle), "r": radii, "tilt": tilt, "blend": blend}


def ring(bone, paint, middle, wide, long, slant, thick, blend, count=24):
    """Kroužek kolem krku nebo hlavy. slant je, o kolik je vpředu níž."""
    turns = np.linspace(0, math.tau, count + 1)
    spots = [(middle[0] + wide * math.cos(a), middle[1] - slant * math.sin(a), middle[2] + long * math.sin(a)) for a in turns]
    return [tube(bone, paint, a, b, thick, thick, blend) for a, b in zip(spots, spots[1:])]


def mouse():
    bones = {
        "body": ((0, 0.3, -0.24), (0, 0.31, 0.0), None),
        "chest": ((0, 0.31, 0.0), (0, 0.34, 0.14), "body"),
        "neck": ((0, 0.34, 0.14), (0, 0.42, 0.24), "chest"),
        "head": ((0, 0.42, 0.24), (0, 0.47, 0.6), "neck"),
        "scarf": ((0.14, 0.29, 0.33), (0.24, 0.16, 0.36), "neck"),
    }
    head = np.array([0, 0.51, 0.33])
    size = np.array([0.242, 0.223, 0.233])
    parts = [
        ball("body", "fur", (0, 0.31, -0.12), (0.2, 0.225, 0.28), blend=0.1),
        ball("chest", "fur", (0, 0.33, 0.08), (0.165, 0.19, 0.19), blend=0.1),
        ball("head", "fur", head, size, blend=0.05),
        tube("head", "fur", (0, 0.46, 0.45), (0, 0.45, 0.6), 0.123, 0.071, 0.07),
        ball("head", "nose", (0, 0.482, 0.675), (0.038, 0.031, 0.028), blend=0.006),
        *ring("neck", "scarf", (0, 0.4, 0.15), 0.2, 0.17, 0.14, 0.052, 0.01),
        ball("neck", "scarf", (0.13, 0.285, 0.33), (0.055, 0.05, 0.045), blend=0.01),
        tube("scarf", "scarf", (0.14, 0.28, 0.34), (0.215, 0.19, 0.36), 0.03, 0.05, 0.01),
        tube("scarf", "scarf", (0.13, 0.27, 0.35), (0.14, 0.17, 0.4), 0.027, 0.042, 0.008),
    ]
    tail = [(0, 0.27, -0.37), (0, 0.2, -0.54), (0.03, 0.17, -0.7), (0.08, 0.22, -0.84), (0.11, 0.33, -0.91), (0.07, 0.44, -0.88)]
    for i, (a, b) in enumerate(zip(tail, tail[1:])):
        bones[f"tail_{i + 1}"] = (a, b, f"tail_{i}" if i else "body")
    smooth_tail = curve(tail, 5)
    for i, (a, b) in enumerate(zip(smooth_tail, smooth_tail[1:])):
        parts.append(tube(f"tail_{i // 5 + 1}", "skin", a, b, 0.036 - 0.0008 * i, 0.0352 - 0.0008 * i, 0.004))
    eyes, ears = [], []
    for side, name in ((1, "l"), (-1, "r")):
        at = lambda x, y, z: (x * side, y, z)
        ear = at(0.205, 0.74, 0.25)
        ears.append(ear)
        bones[f"ear_{name}"] = (at(0.13, 0.65, 0.27), ear, "head")
        parts.append(ball(f"ear_{name}", "ear", ear, (0.18, 0.18, 0.035), (-22, 22 * side, 0), 0.03))
        parts.append(ball("head", "fur", at(0.085, 0.44, 0.53), (0.09, 0.075, 0.09), blend=0.05))
        eyes.append({"middle": at(0.112, 0.572, 0.525), "radii": (0.058, 0.074, 0.05), "look": at(0.38, 0.42, 0.82), "kind": "bead"})
        front = at(0.12, 0.23, 0.15), at(0.125, 0.145, 0.105), at(0.125, 0.055, 0.18), at(0.125, 0.03, 0.26)
        back = at(0.14, 0.24, -0.17), at(0.18, 0.17, -0.05), at(0.17, 0.06, -0.16), at(0.17, 0.03, 0.0)
        for leg, joints, sizes in (("front", front, (0.075, 0.055, 0.045)), ("back", back, (0.12, 0.07, 0.045))):
            last = "chest" if leg == "front" else "body"
            for i, bone in enumerate(("upper", "lower", "paw")):
                bones[f"{leg}_{bone}_{name}"] = (joints[i], joints[i + 1], last)
                last = f"{leg}_{bone}_{name}"
                if i < 2:
                    parts.append(tube(last, "fur", joints[i], joints[i + 1], sizes[i], sizes[i + 1], 0.04))
            middle = [(a + b) / 2 for a, b in zip(joints[2], joints[3])]
            long = 0.072 if leg == "front" else 0.1
            parts.append(ball(last, "skin", (middle[0], 0.04, middle[2]), (0.056, 0.04, long), blend=0.012))
    parts += [ball("head", "eye", eye["middle"], eye["radii"], blend=0.006) for eye in eyes]
    return {
        "bones": bones, "parts": parts, "voxel": 0.0085, "faces": 7000, "floor": 0.004,
        # Hlava má v textuře víc místa: její kosti, střed a kolikrát.
        "boost": (("head", "ear_l", "ear_r"), (0, 0.5, 0.4), 1.5),
        "eyes": eyes, "head": (head, size), "ears": ears,
        "whiskers": [(0.1 * side, 0.45 + 0.5 * up, 0.565, 0.17 * side, up, -0.03) for side in (1, -1) for up in (0.03, -0.005, -0.04)],
    }


def curve(points, count):
    """Hladká křivka přes všechny body, mezi dvěma je count dílků."""
    spots = [np.array(p, float) for p in points]
    spots = [2 * spots[0] - spots[1], *spots, 2 * spots[-1] - spots[-2]]
    found = []
    for a, b, c, d in zip(spots, spots[1:], spots[2:], spots[3:]):
        for t in np.arange(count) / count:
            found.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return [*found, np.array(points[-1], float)]


# Nohy pavouka zepředu dozadu: směr ve stupních od předku a jak jsou dlouhé.
SPIDER_LEGS = ((50, 0.86), (80, 0.81), (110, 0.81), (144, 0.9))
LEG = 0.062


def spider():
    middle, r = np.array([0, 0.56, 0]), 0.44
    bones = {"body": ((0, 0.42, 0), (0, 0.7, 0), None)}
    parts = [ball("body", "fur", middle, (r, r * 0.93, r * 0.95))]
    stripes, eyes = [], []
    for side, name in ((1, "l"), (-1, "r")):
        for i, (angle, far) in enumerate(SPIDER_LEGS, 1):
            way = np.array([math.sin(math.radians(angle)) * side, 0, math.cos(math.radians(angle))])
            hip = np.array([0, 0.42, 0]) + way * 0.24
            knee = np.array([0, 0.68, 0]) + way * (0.22 + 0.42 * far)
            tip = np.array([0, 0.06, 0]) + way * (0.25 + 0.86 * far)
            ankle = (knee + tip) / 2 + way * 0.07
            for bone, a, b in (("upper", hip, knee), ("lower", knee, ankle), ("foot", ankle, tip)):
                bones[f"leg{i}_{bone}_{name}"] = (a, b, "body" if bone == "upper" else last)
                last = f"leg{i}_{bone}_{name}"
                parts.append(tube(last, "sock" if bone == "foot" else "leg", a, b, LEG, LEG * 0.93, 0.02))
            parts.append(ball(last, "sock", tip + way * 0.03, (LEG * 1.15, LEG * 0.9, LEG * 1.15), blend=0.02))
            along = (tip - ankle) / np.linalg.norm(tip - ankle)
            stripes += [(ankle + (tip - ankle) * share, along) for share in (0.0, 0.42, 0.8)]
        f = r / 0.33
        eyes.append({
            "middle": (0.125 * f * side, middle[1] + 0.09 * f, 0.27 * f), "radii": (0.105 * f, 0.115 * f, 0.08 * f),
            "look": (0.12 * side, 0.5, 0.86), "kind": "sleepy",
        })
    parts += [ball("body", "eye", eye["middle"], eye["radii"], blend=0.006) for eye in eyes]
    # Noční čepička: lem na hlavě, ohnutá špička a bambule.
    top = middle + (0, 0.8 * r, -0.02)
    cap = [top, top + (0.05, 0.15, -0.02), top + (0.15, 0.24, -0.02), top + (0.28, 0.22, 0.02), top + (0.36, 0.1, 0.06)]
    sizes = (0.2, 0.15, 0.1, 0.06, 0.03)
    owners = ("body", "cap_1", "cap_2", "cap_3")
    for i, (a, b) in enumerate(zip(cap, cap[1:])):
        if i:
            bones[owners[i]] = (a, b, owners[i - 1])
        parts.append(tube(owners[i], "cap", a, b, sizes[i], sizes[i + 1], 0.02))
    parts.append(ball("cap_3", "trim", cap[-1] + (0.01, -0.05, 0), 0.06, blend=0.004))
    parts += ring("body", "trim", top + (0, -0.03, 0), 0.215, 0.215, 0, 0.05, 0.01)
    rings = []
    for i in (1, 2, 3):
        along = cap[i] - cap[i - 1]
        rings.append((cap[i], along / np.linalg.norm(along)))
    return {
        "bones": bones, "parts": parts, "voxel": 0.0115, "faces": 9000, "floor": 0.004,
        "boost": (("body",), tuple(middle), 1.0),
        "eyes": eyes, "stripes": stripes, "rings": rings, "whiskers": [],
    }


ANIMALS = {"mouse": mouse, "spider": spider}

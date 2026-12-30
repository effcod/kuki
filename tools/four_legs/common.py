"""Co potřebuje víc kroků najednou."""
import math

import numpy as np


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def project(points, camera):
    """Kde na obrázku (0 až 1) a jak blízko je místo tvaru."""
    turn, tilt, roll, scale, dx, dy, near = camera
    x = points[:, 0] * math.cos(turn) - points[:, 2] * math.sin(turn)
    z = points[:, 0] * math.sin(turn) + points[:, 2] * math.cos(turn)
    y = points[:, 1] * math.cos(tilt) - z * math.sin(tilt)
    depth = points[:, 1] * math.sin(tilt) + z * math.cos(tilt)
    zoom = scale / (1 - near * depth)
    u, v = x * zoom, y * zoom
    return (
        0.5 + dx + u * math.cos(roll) - v * math.sin(roll),
        0.5 + dy - (u * math.sin(roll) + v * math.cos(roll)),
        depth,
    )


def head_side(points, animal):
    """Vzdálenost od roviny souměrnosti hlavy a její normála, dokud je hlava stočená jako na předloze."""
    turn, (x, z) = math.radians(animal["head_turn"]), animal["head_cross"]
    normal = np.array([-math.sin(turn), 0, math.cos(turn)])
    return (points - [x, 0, z]) @ normal, normal


def spots_of_faces(uv, loops, size):
    """Body textury, které patří trojúhelníkům: číslo trojúhelníku, sloupce, řádky a podíly rohů."""
    for face, corners in enumerate(loops):
        a, b, c = spots = uv[corners] * size - 0.5
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        low = np.maximum(np.floor(spots.min(0)).astype(int) - 1, 0)
        high = np.minimum(np.ceil(spots.max(0)).astype(int) + 2, size)
        x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        second = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / area
        third = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area
        yield face, x, y, np.stack([1 - second - third, second, third], -1)

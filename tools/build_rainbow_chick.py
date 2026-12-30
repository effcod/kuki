"""Duhové kuřátko Maja: tělo a kostra jako Juli, vlastní barvy, řasy, obočí, ocásek a šátek.

Použití: blender -b -P tools/build_rainbow_chick.py -- ../kuratka
Barvy jsou podle uploaded/kure.png. Pohyby kostry dělá world/chick_body.gd, stejně jako u Juli.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_chick_model as chick
from build_chick_model import smooth

# Duha po těle odshora dolů: výška na modelu a barva.
RAINBOW = (
    (-0.80, (0.50, 0.17, 0.74)),
    (-0.66, (0.45, 0.27, 0.90)),
    (-0.54, (0.25, 0.45, 0.97)),
    (-0.42, (0.13, 0.68, 0.96)),
    (-0.29, (0.12, 0.83, 0.80)),
    (-0.18, (0.28, 0.86, 0.50)),
    (-0.07, (0.62, 0.90, 0.22)),
    (0.05, (0.98, 0.90, 0.13)),
    (0.38, (1.00, 0.84, 0.12)),
    (0.55, (1.00, 0.66, 0.13)),
    (0.70, (0.99, 0.42, 0.15)),
    (0.84, (0.95, 0.24, 0.20)),
)
SCARF = (0.16, 0.36, 0.80)
BROW, LASH = np.array([0.90, 0.27, 0.13]), np.array([0.07, 0.03, 0.03])
# Obličej na modelu není souměrný. Oči: střed a poloměry. Obočí: střed, půlka délky a sklon.
EYES = (((-0.227, 0.295), (0.124, 0.118)), ((0.267, 0.352), (0.108, 0.113)))
OPEN_LASHES = ((0.93, 0.2, 1.27, 0.34), (0.84, 0.46, 1.16, 0.7), (0.66, 0.7, 0.92, 1.02))
# Konec čárky zavřeného víčka a místo kousek před ním, od středu oka.
LIDS = (((0.118, -0.007), (0.090, -0.040)), ((0.112, -0.022), (0.082, -0.047)))
BROWS = ((-0.282, 0.497, 0.088, 0.38), (0.257, 0.575, 0.088, 0.0))
# Kudrlinky ocásku: natočení do strany, délka, tloušťka a jak moc se stáčejí.
CURLS = ((0.0, 0.88, 0.115, 3.7), (-0.62, 0.78, 0.105, 3.7), (0.62, 0.78, 0.105, 3.7),
         (-0.3, 0.52, 0.09, 3.2), (0.3, 0.52, 0.09, 3.2))


def add_curly_tail(body):
    """Kohoutí ocásek: tlustá pírka jdou nahoru dozadu a na konci se stočí dolů."""
    rings, around = 24, 14
    for order, (turn, length, width, curl) in enumerate(CURLS):
        side = np.array([math.cos(turn), 0, math.sin(turn) * 0.4])
        side /= np.linalg.norm(side)
        steps = np.sin(np.linspace(0, math.pi / 2, rings))
        # Úhel směru: na začátku šikmo nahoru, potom se přetočí dozadu a dolů.
        rise = 1.35 - curl * steps**1.5
        ahead = np.stack([np.sin(turn) * np.ones(rings), np.sin(rise), -np.cos(rise) * math.cos(turn)], -1)
        ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
        path = np.cumsum(ahead * np.diff(steps, prepend=0)[:, None], 0) * length
        vertices, marks = [], []
        for t, way, place in zip(steps, ahead, path):
            across = side - way * (side @ way)
            across /= np.linalg.norm(across)
            out = np.cross(way, across)
            tip = math.sqrt(max(0.0, 1 - max(0, (t - 0.7) / 0.3) ** 2))
            wide = width * max(0.03, (0.45 + 0.55 * smooth(0, 0.5, t)) * tip)
            for angle in np.linspace(0, math.tau, around, endpoint=False):
                s = math.cos(angle)
                vertices.append(chick.TAIL_ROOT + place + across * s * wide + out * math.sin(angle) * wide * 0.7)
                marks.append((t, s, 0.86 + 0.035 * order))
        chick.add_part(body, vertices, chick.tube(rings, around), marks)


def rainbow(points):
    """Barva peří podle místa. Vzadu na hlavě sahá červená a oranžová níž, křídla jsou o kousek zelenější."""
    x, y, z = points.T
    head = smooth(-0.16, 0.0, y)
    place = y + head * 0.42 * smooth(0.35, -0.45, z) * smooth(-0.1, 0.35, y)
    place += 0.05 * smooth(0.36, 0.44, np.abs(x)) * (1 - head)
    # Přechody nejsou rovné čáry, ale cípy peříček.
    turn = np.arctan2(x, z) * 6.4
    place += 0.035 * (np.abs(turn % 1.0 - 0.5) * 2 - 0.5) + 0.012 * np.sin(turn * 9.0 + y * 40)
    heights = [stop for stop, _ in RAINBOW]
    color = np.stack([np.interp(place, heights, [c[i] for _, c in RAINBOW]) for i in range(3)], -1)
    return color


def brow_line(x, y, brow):
    """Kde je bod vůči obočí: po délce od -1 do 1 a vzdálenost od jeho středové čáry."""
    middle, height, half, slope = brow
    along = (x - middle) / half
    return along, np.abs(y - (height + slope * (x - middle) + 0.012 - 0.03 * along**2))


def recolor(points, color, is_body, blink):
    x, y, z = points.T
    r, g, b = color.T
    ratio = g / np.maximum(r, 0.02)
    front = z > 0.35
    fur = rainbow(points)

    # Stíny a pírka z předlohy zůstanou, jen se přenesou na novou barvu. Žlutá tmavne do oranžova, ne do zelena.
    light = np.clip((0.75 * r + 0.25 * g) / 0.735, 0, 1.12)
    for brow in BROWS:
        along, away = brow_line(x, y, brow)
        old = (1 - smooth(1.2, 1.5, np.abs(along))) * (1 - smooth(0.04, 0.06, away)) * front
        light = light * (1 - old) + np.maximum(light, 0.97) * old
    yellow = np.clip(np.minimum(fur[:, 0], fur[:, 1]) - fur[:, 2], 0, 1)[:, None] * (light > 0.35)[:, None]
    power = (1 + 0.35 * (1 - fur)) * (1 - yellow) + np.array([0.4, 1.1, 1.3]) * yellow
    painted = np.clip(fur * light[:, None] ** power, 0, 1)

    # Co není peří: oči, zobák s pusou a nohy.
    keep = np.zeros(len(points))
    if not blink:
        for (cx, cy), (rx, ry) in EYES:
            inside = 1 - smooth(0.93, 1.0, np.hypot((x - cx) / rx, (y - cy) / ry))
            keep = np.maximum(keep, front * inside)
            rim = np.hypot((x - cx) / rx, (y - cy) / ry) < 1.2
            keep = np.maximum(keep, front * rim * np.maximum(1 - smooth(0.3, 0.45, r), smooth(0.35, 0.55, b)))
    near_beak = np.maximum(np.abs(x - chick.BEAK_MIDDLE) / 0.15, np.abs(y - 0.18) / 0.15) < 1
    keep = np.maximum(keep, front * near_beak * smooth(0.42, 0.52, ratio))
    # Vnitřek pusy: pod horním zobákem mezi oběma okraji spodního.
    left, right = np.interp(y, (0.07, 0.2), (0.05, -0.06)), np.interp(y, (0.07, 0.21), (0.105, 0.15))
    keep = np.maximum(keep, front * (y > 0.075) * (y < 0.24) * (x > left) * (x < right))
    foot = np.hypot(np.abs(x) - 0.26, z - 0.07) < 0.1
    keep = np.maximum(keep, smooth(0.36, 0.46, ratio) * ((y < -0.8) | (y < -0.75) & foot))
    result = painted * (1 - keep)[:, None] + color * keep[:, None]

    # Šátek: stejné záhyby, jiná barva.
    cloth = smooth(0.40, 0.52, ratio) * (y > -0.46) * (y < -0.035) * is_body
    folds = np.clip(r / 0.76, 0.3, 1.18)[:, None]
    scarf = np.array(SCARF) * folds ** 1.15 + 0.10 * smooth(1.0, 1.2, folds)
    result = result * (1 - cloth)[:, None] + scarf * cloth[:, None]
    result = paint_face(points, result, blink)
    return chick.paint_badge(points, result)


def paint_face(points, color, blink):
    """Červené obočí a řasy na vnějších koutcích."""
    x, y, z = points.T
    front = z > 0.2
    for brow in BROWS:
        along, away = brow_line(x, y, brow)
        inside = 1 - smooth(-0.004, 0.004, away - 0.02 * np.sqrt(np.clip(1 - along**2, 0, 1)))
        part = (inside * (np.abs(along) < 1) * front)[:, None]
        color = color * (1 - part) + BROW * part
    # Řasy: začátek a konec směrem ven a nahoru od středu oka. Zavřené oko je má na konci víčka.
    lashes = np.zeros(len(points))
    for ((cx, cy), (rx, ry)), lid in zip(EYES, LIDS):
        out, up = (x - cx) * np.sign(cx), y - cy
        opened = [(x1 * rx, y1 * ry, x2 * rx, y2 * ry) for x1, y1, x2, y2 in OPEN_LASHES]
        closed = [(x1, y1, x1 + 0.034, y1 + drop) for (x1, y1), drop in zip(lid, (-0.012, -0.034))]
        for x1, y1, x2, y2 in closed if blink else opened:
            way = np.array([x2 - x1, y2 - y1])
            t = np.clip(((out - x1) * way[0] + (up - y1) * way[1]) / (way @ way), 0, 1)
            away = np.hypot(out - x1 - t * way[0], up - y1 - t * way[1])
            width = (0.008 if blink else 0.013) * (1 - 0.8 * t)
            lashes = np.maximum(lashes, (1 - smooth(-0.003, 0.003, away - width)) * front)
    return color * (1 - lashes)[:, None] + LASH * lashes[:, None]


def paint_curls(feather, color):
    """U těla modrofialová, na konci fialová, s jemnými proužky po délce."""
    t, s, light = feather.T
    share = smooth(0.05, 0.8, t)[:, None]
    violet = np.array([0.33, 0.30, 0.90]) * (1 - share) + np.array([0.62, 0.27, 0.86]) * share
    stripes = 1 + 0.05 * np.sin(s * 11 + t * 5)
    edge = 1 - 0.22 * smooth(0.7, 1.0, np.abs(s))
    root = 0.8 + 0.2 * smooth(0, 0.3, t)
    painted = violet * (light * stripes * edge * root * 1.08)[:, None]
    return np.where((light > 0.5)[:, None], painted, color)


def main():
    chick.add_tail = add_curly_tail
    body = chick.load_mesh()
    points, normals, feather, used = chick.texels(body.data)
    picture = chick.load_picture()
    is_body = feather[:, 2] < 0.05
    colors = chick.paint(points, normals, is_body, [picture, chick.with_closed_eyes(picture)])
    for name, color, blink in (("rainbow_model", colors[0], False), ("rainbow_model_blink", colors[1], True)):
        color = paint_curls(feather, recolor(points, color, is_body, blink))
        chick.save_texture(color, used, chick.OUTPUT / f"{name}.png")
    chick.add_skeleton(body)
    body.data.materials.clear()
    body.name = body.data.name = "chick"
    bpy.ops.export_scene.gltf(
        filepath=str(chick.OUTPUT / "rainbow_model.glb"), export_format="GLB", export_animations=False
    )
    print("HOTOVO, trojúhelníků:", len(body.data.polygons))


if __name__ == "__main__":
    main()

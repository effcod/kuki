"""Krok 2: promítne barvy z předlohy na model a uloží texturu.

Spouští ho tools/build_squirrel_model.sh.
Postup vychází z tools/build_chick_model.py: co je vidět, je z obrázku, druhý bok je zrcadlově
a zbytek podle nejbližších známých míst.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

PICTURE, WORK, OUTPUT = (Path(argument) for argument in sys.argv[1:4])
SIZE, DEPTH = 1024, 512
# Kamera, ze které tvar sedí na obrázek: natočení, náklon, sklon, měřítko, posun x a y, perspektiva.
CAMERA = (0.5409, -0.089, -0.001, 0.4827, -0.0147, -0.0141, 0.0851)
# Oko, čumák a pusa na obrázku: tam tmavé čáry patří. Střed a poloměry v bodech.
FEATURES = (((811, 490), (46, 46)), ((872, 545), (52, 46)))

# Zavřené oko na obrázku: střed, poloměry a barva řas.
EYE, EYE_SIZE = (811, 490), (31, 35)
LASH = np.array([0.2, 0.09, 0.05])
# O kolik je čumák na obrázku vedle osy modelu a jak široký pruh se kvůli tomu natáhne.
SNOUT, SNOUT_WIDTH = 0.05, 0.15
# Stínování ve hře (world/chick.gdshader) barvy zesvětlí, tohle to vyrovná proti malované veverce.
TONE = np.array([0.925, 0.885, 0.86])


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def texels(data):
    points, normals, uv = data["points"], data["normals"], data["uv"]
    place, normal = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE, 3))
    used, overlap = np.zeros((SIZE, SIZE), bool), 0
    for loops, corners in zip(data["loops"], data["corners"]):
        a, b, c = spots = uv[loops] * SIZE - 0.5
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        low = np.maximum(np.floor(spots.min(0)).astype(int) - 1, 0)
        high = np.minimum(np.ceil(spots.max(0)).astype(int) + 2, SIZE)
        x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        second = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / area
        third = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area
        share = np.stack([1 - second - third, second, third], -1)
        overlap += ((share.min(-1) > 0.05) & used[y, x]).sum()
        inside = (share.min(-1) > -0.03) & ~used[y, x]
        place[y[inside], x[inside]] = share[inside] @ points[corners]
        normal[y[inside], x[inside]] = share[inside] @ normals[corners]
        used[y[inside], x[inside]] = True
    print(f"Překryv v textuře: {overlap / used.sum():.2%}, využito {used.mean():.0%}")
    p, n = place[used], normal[used]
    return p, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9), used


def project(points):
    turn, tilt, roll, scale, dx, dy, near = CAMERA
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


def load_picture():
    """Obrázek bez tmavých obrysů: na modelu by z nich byly čmáranice."""
    picture = np.asarray(Image.open(PICTURE)).astype(float) / 255
    rgb, solid = picture[..., :3], picture[..., 3] > 0.9
    inner = nd.binary_erosion(solid, iterations=9)
    light = np.where(solid, rgb.mean(-1), 0)
    around = nd.percentile_filter(light[::4, ::4], 80, size=13).repeat(4, 0).repeat(4, 1)
    line = nd.binary_dilation(light < 0.8 * around, iterations=3)
    rows, columns = np.mgrid[0 : solid.shape[0], 0 : solid.shape[1]]
    face = np.zeros_like(solid)
    for (cx, cy), (rx, ry) in FEATURES:
        face |= np.hypot((columns - cx) / rx, (rows - cy) / ry) < 1
    good = inner & (~line | face) | face & nd.binary_erosion(solid, iterations=5)
    index = nd.distance_transform_edt(~good, return_distances=False, return_indices=True)
    clean = rgb[tuple(index)]
    soft = np.stack([nd.gaussian_filter(clean[..., i], 3) for i in range(3)], -1)
    clean = np.where(good[..., None], clean, soft)
    trust = np.clip(nd.gaussian_filter((good | line & inner).astype(float), 2) * 2 - 1, 0, 1)
    return np.dstack([clean, trust])


def closed_eye(picture):
    """Víčko přes oko a pod ním oblouk řas. Čtvrtý kanál říká, kde se má víčko použít."""
    rows, columns = np.mgrid[0 : picture.shape[0], 0 : picture.shape[1]]
    x, y = (columns - EYE[0]) / EYE_SIZE[0], (rows - EYE[1]) / EYE_SIZE[1]
    away = np.hypot(x, y)
    skin = np.median(picture[(away > 1.02) & (away < 1.15), :3], axis=0)
    line = np.abs(y - (0.5 - 0.45 * x * x)) * EYE_SIZE[1]
    lash = ((1 - smooth(3.0, 5.0, line)) * (np.abs(x) < 0.9))[..., None]
    return np.dstack([skin * (1 - lash) + LASH * lash, 1 - smooth(1.0, 1.14, away)])


def sample(picture, u, v):
    spot = [v * picture.shape[0] - 0.5, u * picture.shape[1] - 0.5]
    return np.stack([nd.map_coordinates(picture[..., i], spot, order=1, mode="nearest") for i in range(picture.shape[2])], -1)


def mirror(points, normals):
    """Zrcadlo podle osy souměrnosti. Hlava je o 4 stupně nakloněná."""
    head = smooth(0.42, 0.56, points[:, 0] + 0.3 * (points[:, 1] + 0.1))
    tilt = np.radians(-4.2) * head
    axis = np.stack([np.zeros_like(tilt), np.sin(tilt), np.cos(tilt)], -1)
    side = (points * axis).sum(-1) - (0.003 + 0.019 * head)
    return points - 2 * side[:, None] * axis, normals - 2 * (normals * axis).sum(-1, keepdims=True) * axis, side


def mend_snout(points, side, color):
    """Předloha má čumák stočený k divákovi. Posune ho i s pusou na osu, jinak by byl zepředu dvakrát."""
    x, y = points[:, 0], points[:, 1]
    front = np.nonzero((x > 0.68) & (np.abs(side) < 0.24) & (y > -0.24) & (y < 0.04))[0]
    s = np.abs(side[front])
    # U pusy se pruh natáhne, čumák se jen posune: hned vedle něj už jsou oči.
    mouth = np.where(s < SNOUT_WIDTH, SNOUT + s * (1 - SNOUT / SNOUT_WIDTH), s)
    nose = np.maximum(s, np.minimum(s + SNOUT, 0.088))
    is_nose = smooth(-0.125, -0.105, y[front])
    wanted = mouth * (1 - is_nose) + nose * is_nose
    wanted += (s - wanted) * smooth(-0.055, -0.035, y[front])
    share = ((1 - smooth(0.1, 0.16, s)) * (1 - smooth(-0.05, -0.03, y[front])))[:, None]
    source = front[side[front] > 0]
    spots = np.stack([side[source], y[source], 0.3 * x[source]], -1)
    distance, index = cKDTree(spots).query(np.stack([wanted, y[front], 0.3 * x[front]], -1), k=4, workers=4)
    weight = 1 / (distance + 0.002)
    mended = color.copy()
    new = (color[source][index] * weight[..., None]).sum(1) / weight.sum(1, keepdims=True)
    mended[front] = new * share + color[front] * (1 - share)
    return mended


def main():
    points, normals, used = texels(np.load(WORK / "mesh.npz"))
    picture = load_picture()
    u, v, depth = project(points)
    cell = lambda u, v: (np.clip((v * DEPTH).astype(int), 0, DEPTH - 1), np.clip((u * DEPTH).astype(int), 0, DEPTH - 1))
    buffer = np.full((DEPTH, DEPTH), -9.0)
    np.maximum.at(buffer, cell(u, v), depth)

    def look(p, n):
        u, v, depth = project(p)
        facing = n[:, 0] * math.sin(CAMERA[0]) + n[:, 2] * math.cos(CAMERA[0])
        color = sample(picture, u, v)
        seen = np.abs(buffer[cell(u, v)] - depth) < 0.02
        return color[:, :3], smooth(0.15, 0.45, facing) * seen * color[:, 3]

    other, other_normals, side = mirror(points, normals)
    one, direct = look(points, normals)
    two, mirrored = look(other, other_normals)
    # Vzdálenější nohy jsou na obrázku ve stínu, jejich barva se vezme z bližších.
    far_leg = (side < -0.02) & (points[:, 1] < -0.27)
    direct = direct * ~far_leg
    # Bližší půlka z obrázku, vzdálenější zrcadlově. Obličej je tak souměrný a bez okraje obrázku.
    near = smooth(-0.012, 0.012, side)
    first = direct * near + mirrored * (1 - near)
    second = (mirrored * near + direct * (1 - near)) * (1 - first)
    known = first + second
    color = (one * near[:, None] + two * (1 - near)[:, None]) * first[:, None]
    color += (two * near[:, None] + one * (1 - near)[:, None]) * second[:, None]

    # Přechod mezi obrázkem a doplněnou barvou má být pozvolný i na hranách toho, co je vidět.
    random = np.random.default_rng(1)
    some = random.choice(len(points), 30000, replace=False)
    around = known[some][cKDTree(points[some]).query(points, k=16, workers=4)[1]].mean(1)
    in_face = (points[:, 0] > 0.66) & (points[:, 1] > -0.2) & (points[:, 1] < 0.07)
    keep = np.where(in_face, known, known * smooth(0.45, 0.95, around))
    # Neviděná místa: hladký průměr světlých známých barev z okolí, bez stínů z obrázku.
    clean = color / np.maximum(known, 1e-3)[:, None]
    red, green, blue = clean.T
    cream = blue > 0.62 * red
    sure = np.nonzero((known > 0.95) & (around > 0.9) & ~in_face & (cream & (red > 0.8) | ~cream & (red > 0.8) & (green > 0.42)))[0]
    # Uši jsou hnědší, na temeno a záda jejich barva nepatří.
    sure = sure[~((points[sure, 0] > 0.5) & (points[sure, 1] > 0.15))]
    sure = random.choice(sure, min(6000, len(sure)), replace=False)
    distance, index = cKDTree(np.concatenate([points[sure], other[sure]])).query(points[some], k=80, workers=4)
    weight = 1 / (distance**2 + 0.04**2) ** 1.5
    colors, creams = np.concatenate([clean[sure]] * 2), np.concatenate([cream[sure]] * 2)
    guess = (colors[index] * weight[..., None]).sum(1) / weight.sum(1, keepdims=True)
    # Na nohy krémová z hrudi a z bříška nepatří.
    orange_only = weight * ~creams[index] + 1e-9
    orange = (colors[index] * orange_only[..., None]).sum(1) / orange_only.sum(1, keepdims=True)
    lack = orange_only.sum(1) < 1e-3
    orange[lack] = np.median(colors[~creams], axis=0)
    px, py = points[some, 0], points[some, 1]
    is_arm = smooth(0.5, 0.6, px + 0.3 * (-0.25 - py)) * (1 - smooth(-0.27, -0.2, py))
    is_leg = (1 - smooth(-0.05, 0.05, px)) * (1 - smooth(-0.3, -0.2, py)) * (px > -0.5)
    is_leg = np.maximum(is_arm, is_leg)[:, None]
    guess = guess * (1 - is_leg) + orange * is_leg
    distance, index = cKDTree(points[some]).query(points, k=6, workers=4)
    weight = 1 / (distance + 0.004)
    rest = (guess[index] * weight[..., None]).sum(1) / weight.sum(1, keepdims=True)
    # Tmavé skvrny mimo obličej a uši jsou zbytky obrysů a stínů.
    is_ear = (points[:, 0] > 0.5) & (points[:, 1] > 0.12)
    lighter = clean.mean(1) / rest.mean(1)
    keep = np.where(in_face | is_ear, keep, keep * smooth(0.68, 0.86, lighter))
    color = clean * keep[:, None] + rest * (1 - keep)[:, None]
    # Štětičky na uších má předloha tmavě hnědé.
    tuft = (0.75 * smooth(0.22, 0.31, points[:, 1]) * (points[:, 0] > 0.5))[:, None]
    color = color * (1 - tuft) + np.array([0.42, 0.18, 0.1]) * tuft
    known = keep
    color = mend_snout(points, side, color)
    print(f"Z obrázku {first.mean():.0%}, doplněno {(1 - known).mean():.0%}")

    mine, theirs = (sample(closed_eye(picture), *project(p)[:2]) for p in (points, other))
    lid = np.where((side > 0)[:, None], mine, theirs)
    share = (lid[:, 3] * in_face * (np.abs(side) > 0.05))[:, None]
    save(color, used, OUTPUT / "squirrel_model.png")
    save(color * (1 - share) + lid[:, :3] * share, used, OUTPUT / "squirrel_model_blink.png")


def save(color, used, path):
    texture = np.zeros((SIZE, SIZE, 3))
    texture[used] = np.clip(color * TONE, 0, 1)
    index = nd.distance_transform_edt(~used, return_distances=False, return_indices=True)
    texture = texture[tuple(index)]
    Image.fromarray((texture[::-1] * 255).round().astype("uint8")).save(path)


main()

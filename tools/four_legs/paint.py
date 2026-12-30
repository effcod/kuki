"""Krok 3: promítne barvy z předlohy na model a uloží textury s otevřenýma a zavřenýma očima
a k nim další výrazy z "faces" v animals.py, třeba vrčení nebo řev.

Spouští ho tools/build_four_legs_model.sh.
Bližší bok je přímo z obrázku, druhý zrcadlově podle narovnaného postoje, zadek podle srsti na boku
a zbytek podle nejbližších známých míst.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).parent))
from animals import ANIMALS
from common import project, smooth
from texture import save, spread

NAME = sys.argv[1]
PICTURE, WORK, OUTPUT = (Path(argument) for argument in sys.argv[2:5])
ANIMAL = ANIMALS[NAME]
SIZE, DEPTH = 1024, 512
# Stínování ve hře (world/chick.gdshader) boky trochu ztmaví, tohle to vyrovná.
TONE = 1.03
# Výška tlapky: pod první hodnotou je to celá tlapka, nad druhou už noha.
PAW = 0.13, 0.19


def texels(data, rig):
    """Místo a normála každého bodu textury v póze předlohy a v narovnaném postoji."""
    sources = [data["points"], data["normals"], rig["points"], rig["normals"], rig["head_share"][:, None]]
    values, used = spread(np.concatenate(sources, axis=1), data["uv"], data["loops"], data["corners"], SIZE)
    p, n, p2, n2, head = np.split(values, (3, 6, 9, 12), axis=1)
    unit = lambda v: v / (np.linalg.norm(v, axis=1, keepdims=True) + 1e-9)
    return p, unit(n), p2, unit(n2), head[:, 0], used


def camera_place():
    turn, tilt, *_, near = ANIMAL["camera"]
    return np.array([math.sin(turn) * math.cos(tilt), math.sin(tilt), math.cos(turn) * math.cos(tilt)]) / near


def turned_to_camera(points, normals):
    way = camera_place() - points
    return (normals * way).sum(-1) / np.linalg.norm(way, axis=1)


def ellipse(shape, middle, size):
    rows, columns = np.mgrid[0 : shape[0], 0 : shape[1]]
    return np.hypot((columns - middle[0]) / size[0], (rows - middle[1]) / size[1])


def near_line(shape, points, width):
    """Body obrázku, které jsou od lomené čáry nejvýš na danou šířku."""
    rows, columns = np.mgrid[0 : shape[0], 0 : shape[1]]
    spots = np.stack([columns, rows], -1).astype(float)
    close = np.zeros(shape, bool)
    for start, end in zip(np.array(points, float), np.array(points[1:], float)):
        way = end - start
        along = np.clip((spots - start) @ way / (way @ way), 0, 1)
        close |= np.linalg.norm(spots - start - along[..., None] * way, axis=-1) < width
    return close


def load_picture():
    """Obrázek bez tmavých obrysů, na modelu by z nich byly čmáranice. Čtvrtý kanál říká, čemu se dá věřit."""
    picture = np.asarray(Image.open(PICTURE).convert("RGBA")).astype(float) / 255
    rgb, solid = picture[..., :3], picture[..., 3] > 0.9
    inner = nd.binary_erosion(solid, iterations=9)
    light = np.where(solid, rgb.mean(-1), 0)
    around = nd.percentile_filter(light[::4, ::4], 70, size=13).repeat(4, 0).repeat(4, 1)
    # Tenké tahy v srsti zmizí, i když jsou slabé. Široké stíny zůstanou.
    even = nd.gaussian_filter(light, 1)
    thin = np.maximum(nd.grey_closing(even, size=15) - light, light - nd.grey_opening(even, size=15))
    line = nd.binary_dilation((light < 0.72 * around) | (thin > 0.11 * around), iterations=3)
    face = np.zeros_like(solid)
    for middle, size in ANIMAL["features"]:
        face |= ellipse(solid.shape, middle, size) < 1
    face |= near_line(solid.shape, *ANIMAL["mouth"])
    good = inner & (~line | face) | face & nd.binary_erosion(solid, iterations=5)
    index = nd.distance_transform_edt(~good, return_distances=False, return_indices=True)
    clean = rgb[tuple(index)]
    soft = np.stack([nd.gaussian_filter(clean[..., i], 3) for i in range(3)], -1)
    clean = np.where(good[..., None], clean, soft)
    trust = np.clip(nd.gaussian_filter((good | line & inner).astype(float), 2) * 2 - 1, 0, 1)
    return np.dstack([clean, trust])


def smoothed(picture, hole):
    """Místo v díře se vyplní plynulým přechodem barev z jejího okraje."""
    rows, columns = (slice(some.min() - 2, some.max() + 3) for some in np.nonzero(hole))
    inside = hole[rows, columns]
    result = picture.copy()
    part = result[rows, columns]
    index = nd.distance_transform_edt(inside, return_distances=False, return_indices=True)
    part[inside] = part[tuple(index)][inside]
    for _ in range(3000):
        part[1:-1, 1:-1] += inside[1:-1, 1:-1, None] * (
            (part[2:, 1:-1] + part[:-2, 1:-1] + part[1:-1, 2:] + part[1:-1, :-2]) / 4 - part[1:-1, 1:-1]
        )
    return result


def without_eye(picture):
    """Přes oko je víčko barvy, jakou má srst těsně kolem."""
    middle, size, tilt = ANIMAL["eye"]
    rows, columns = np.mgrid[0 : picture.shape[0], 0 : picture.shape[1]]
    x, y, turn = columns - middle[0], rows - middle[1], math.radians(tilt)
    away = np.hypot((x * math.cos(turn) + y * math.sin(turn)) / size[0], (y * math.cos(turn) - x * math.sin(turn)) / size[1])
    return smoothed(picture, away < ANIMAL["lid"])


def with_closed_eye(picture):
    """Na víčku je oblouk řas."""
    middle, size, _ = ANIMAL["eye"]
    rows, columns = np.mgrid[0 : picture.shape[0], 0 : picture.shape[1]]
    along = (columns - middle[0]) / (0.85 * size[0])
    line = np.abs(rows - middle[1] - 0.45 * size[1] * (1.4 - along**2))
    lash = ((1 - smooth(1.8, 3.6, line)) * (np.abs(along) < 1))[..., None]
    color = without_eye(picture)[..., :3]
    return np.dstack([color * (1 - lash) + np.array(ANIMAL["lash"]) * lash, picture[..., 3]])


def drawn(shape, points):
    """Plocha mnohoúhelníku s hladkým okrajem."""
    fine = Image.new("L", (shape[1] * 4, shape[0] * 4))
    ImageDraw.Draw(fine).polygon([(4 * x + 2, 4 * y + 2) for x, y in points], fill=255)
    return np.asarray(fine.resize(shape[1::-1], Image.BOX)).astype(float)[..., None] / 255


def with_face(picture, face):
    """Jiný výraz, vše jen kresba: třeba přimhouřené oko, stažené obočí a vyceněné zuby."""
    result = without_eye(picture) if "eye" in face else picture
    for middle, size in face["clean"]:
        result = smoothed(result, ellipse(result.shape, middle, size) < 1)
    if "eye" in face:
        eye = drawn(picture.shape, face["eye"])
        result = result * (1 - eye) + picture * eye
    for color, points in face["shapes"]:
        share = drawn(picture.shape, points)
        result[..., :3] = result[..., :3] * (1 - share) + np.array(color) * share
    return np.dstack([result[..., :3], picture[..., 3]])


def sample(picture, u, v):
    spot = np.stack([u * picture.shape[1], v * picture.shape[0]], -1)
    # Čumák a pusa se posunou na osu hlavy, jinak by byly zepředu dvakrát.
    moved = spot.copy()
    for there, here, reach in ANIMAL["shift"]:
        share = np.exp(-(((spot - here) / reach) ** 2).sum(-1))
        moved += share[:, None] * (np.array(there) - here)
    where = [moved[:, 1] - 0.5, moved[:, 0] - 0.5]
    return np.stack([nd.map_coordinates(picture[..., i], where, order=1, mode="nearest") for i in range(picture.shape[2])], -1)


def fur(picture, stood, normals, u, v, flank):
    """Kresba srsti pro záda a zadek: tahy z boku bez jeho barvy. Násobí se jí hladká barva."""
    solid = picture[..., 3]
    wide = np.stack([nd.gaussian_filter(picture[..., i] * solid, 22) for i in range(3)], -1)
    strokes = picture[..., :3] / np.maximum(wide / np.maximum(nd.gaussian_filter(solid, 22), 1e-3)[..., None], 1e-3)
    strokes = np.dstack([strokes, solid])
    behind, above = smooth(0.35, 0.7, -normals[:, 0]), smooth(0.35, 0.7, normals[:, 1])
    tree = cKDTree(stood[flank][:, :2])
    (left, low), (right, high) = np.percentile(stood[flank][:, :2], (8, 92), axis=0)

    def inside(value, start, end):
        """Za okrajem boku se vrací zpátky, jako v zrcadle."""
        return start + np.abs((value - start) % (2 * (end - start)) - (end - start))

    result = np.ones((len(stood), 3))
    for share, along, up in (
        (above * (1 - behind), inside(stood[:, 0], left, right), inside(stood[:, 2], low, high)),
        (behind, inside(stood[:, 2], left, right), inside(stood[:, 1], low, high)),
    ):
        some = np.nonzero(share > 0)[0]
        distance, index = tree.query(np.stack([along, up], -1)[some], k=6, workers=4)
        spot = mix(np.stack([u, v], -1), flank[index], 1 / (distance + 0.004))
        found = sample(strokes, spot[:, 0], spot[:, 1])
        found_share = (share[some] * found[:, 3])[:, None]
        result[some] += 0.5 * (found[:, :3].clip(0.85, 1.15) - 1) * found_share
    return result


def mix(values, index, weight):
    return (values[index] * weight[..., None]).sum(1) / weight.sum(1, keepdims=True)


def fold_rump(stood, normals, known):
    """Zadek na obrázku není. Srst za rohem těla pokračuje zrcadlově podle boku: vrátí místa na boku a kde to platí."""
    side = np.abs(stood[:, 2])
    # Roh těla v každé výšce: nejzadnější místo, které je ještě dobře vidět.
    sure = (known > 0.9) & (stood[:, 2] > 0) & (stood[:, 0] < ANIMAL["rump"] - sum(ANIMAL["stand"]) / 2)
    levels = np.linspace(stood[sure, 1].min(), stood[sure, 1].max(), 40)
    corner_x, corner_z = [], []
    for level in levels:
        near = np.nonzero(sure & (np.abs(stood[:, 1] - level) < 0.03))[0]
        back = near[stood[near, 0] < np.percentile(stood[near, 0], 3)]
        corner_x.append(stood[back, 0].mean())
        corner_z.append(side[back].mean())
    at = lambda values: np.interp(stood[:, 1], levels, nd.gaussian_filter1d(values, 2))
    past = np.hypot(np.minimum(stood[:, 0] - at(corner_x), 0), np.minimum(side - at(corner_z), 0))
    target = np.stack([at(corner_x) + 0.02 + past, stood[:, 1]], -1)
    share = smooth(0.1, -0.1, stood[:, 0] - at(corner_x)) * smooth(0.75, 0.55, normals[:, 1])
    # Uprostřed zadku by zrcadlené skvrny vypadaly jako obličej, tam zůstane hladká barva.
    share *= 1 - smooth(0.05, 0.2, past)
    return target, share


def mirrored_paws(points, stood, normals):
    """Levé tlapky stojí trochu jinak než pravé, drápy a prsty by se podle nejbližších míst rozmazaly.
    Tlapka se proto zrcadlí celá: podíl tlapky, místo na obrázku a jestli je tam vidět."""
    for end in (0, 1):
        # Prostředek tlapek je od kotníku kousek dopředu, počátek je uprostřed mezi předními a zadními.
        ahead = stood[:, 0] - (ANIMAL["stand"][end] - ANIMAL["stand"][1 - end]) / 2
        paw = (np.abs(ahead - 0.08) < 0.25) & (stood[:, 1] < PAW[1])
        toes = paw & (stood[:, 1] < PAW[0] / 2)
        right, left = toes & (stood[:, 2] > 0), toes & (stood[:, 2] < 0)
        flipped = stood * [1, 1, -1]
        # Obě tlapky na sebe: šířka přes sebe, špička na špičku.
        (low, high), (low_here, high_here) = (np.percentile(p[:, 2], (1, 99)) for p in (stood[right], flipped[left]))
        flipped[:, 2] = low + (flipped[:, 2] - low_here) * (high - low) / (high_here - low_here)
        flipped[:, 0] += np.percentile(stood[right, 0], 99) - np.percentile(flipped[left, 0], 99)
        # Tlapka se při narovnání postoje jen posunula.
        there = flipped + np.median(points[right] - stood[right], axis=0)
        u, v, _ = project(there, ANIMAL["camera"])
        shown = smooth(0.12, 0.4, turned_to_camera(there, normals * [1, 1, -1]))
        yield paw * (stood[:, 2] < 0) * smooth(PAW[1], PAW[0], stood[:, 1]), u, v, shown


def main():
    rig = np.load(WORK / "rig.npz")
    points, normals, stood, stood_normals, head, used = texels(np.load(WORK / "mesh.npz"), rig)
    picture = load_picture()
    # Tři barvy a důvěra, za nimi po třech barvách další výrazy.
    faces = {"": picture, "_blink": with_closed_eye(picture)}
    for name, face in ANIMAL.get("faces", {}).items():
        faces["_" + name] = with_face(picture, face)
    both = np.dstack([picture] + [face[..., :3] for face in list(faces.values())[1:]])
    u, v, depth = project(points, ANIMAL["camera"])
    cell = lambda u, v: (np.clip((v * DEPTH).astype(int), 0, DEPTH - 1), np.clip((u * DEPTH).astype(int), 0, DEPTH - 1))
    buffer = np.full((DEPTH, DEPTH), -9.0)
    np.maximum.at(buffer, cell(u, v), depth)
    facing = turned_to_camera(points, normals)
    hidden = nd.maximum_filter(buffer, 3)[cell(u, v)] - depth
    direct = sample(both, u, v)
    seen = smooth(0.12, 0.4, facing) * (hidden < 0.03)
    # Štěrbina mezi pysky je kousek schovaná, kresba otevřené tlamy ale patří i do ní.
    slit = ((hidden < 0.08) & (facing > -0.3)).astype(float)
    known = seen * direct[:, 3]

    # Druhý bok: kde na obrázku je zrcadlové místo narovnaného postoje.
    # Hlava se při narovnání jen otočila, dá se proto vrátit přesně a obličej zůstane ostrý.
    flipped = (stood * [1, 1, -1] - rig["head_move"]) @ rig["head_turn"]
    spot = np.stack([*project(flipped, ANIMAL["camera"])[:2], np.zeros(len(stood))], -1)
    is_head = smooth(0.9, 1.0, head)[:, None]
    place = np.concatenate([stood, 0.12 * stood_normals], axis=1)
    right, left = np.nonzero(stood[:, 2] > -0.02)[0], np.nonzero(stood[:, 2] < 0.01)[0]
    distance, index = cKDTree(place[right]).query(place[left] * [1, 1, -1, 1, 1, -1], k=6, workers=4)
    found = mix(np.stack([u, v, seen, slit], -1), right[index], 1 / (distance + 0.004))
    spot[left, 2], slit[left] = found[:, 2], found[:, 3]
    spot[left, :2] = spot[left, :2] * is_head[left] + found[:, :2] * (1 - is_head[left])
    for share, *paw in mirrored_paws(points, stood, stood_normals):
        spot += share[:, None] * (np.stack(paw, -1) - spot)
    mirrored = sample(both, spot[:, 0], spot[:, 1])
    near = smooth(-0.008, 0.008, stood[:, 2])[:, None]
    color = direct * near + mirrored * (1 - near)
    known = known * near[:, 0] + spot[:, 2] * mirrored[:, 3] * (1 - near[:, 0])
    color = np.delete(color, 3, axis=1)
    save(TONE * np.where(known[:, None] > 0.5, color[:, :3], [0, 0.7, 0]), used, WORK / "known.png")

    # Zadek podle srsti na boku.
    target, share = fold_rump(stood, stood_normals, known)
    flank = np.nonzero((known > 0.95) & (stood[:, 2] > 0) & (stood_normals[:, 2] > 0.3) & (stood[:, 0] < 0.4))[0]
    behind = np.nonzero((share > 0) & (known < 1))[0]
    distance, index = cKDTree(stood[flank][:, :2]).query(target[behind], k=6, workers=4)
    spot = mix(np.stack([u, v], -1), flank[index], 1 / (distance + 0.004))
    folded = sample(both, spot[:, 0], spot[:, 1])
    share = (share[behind] * folded[:, 3] * smooth(0.06, 0.02, distance[:, 0]) * (1 - known[behind]))[:, None]
    total = known[behind][:, None] + share + 1e-6
    color[behind] = (color[behind] * known[behind][:, None] + np.delete(folded, 3, axis=1) * share) / total
    known[behind] = total[:, 0].clip(0, 1)
    save(TONE * np.where(known[:, None] > 0.5, color[:, :3], [0, 0.7, 0]), used, WORK / "known_blink.png")

    # Neviděná místa: hladký průměr známých barev z okolí.
    random = np.random.default_rng(1)
    some = random.choice(len(points), 30000, replace=False)
    sure = np.nonzero(known > 0.95)[0]
    sure = random.choice(sure, min(12000, len(sure)), replace=False)
    distance, index = cKDTree(stood[sure]).query(stood[some], k=60, workers=4)
    guess = mix(color[sure], index, 1 / (distance**2 + 0.03**2) ** 1.5)
    distance, index = cKDTree(stood[some]).query(stood, k=6, workers=4)
    rest = mix(guess, index, 1 / (distance + 0.004))
    flank = np.nonzero((known > 0.95) & (stood[:, 2] > 0) & (stood_normals[:, 2] > 0.5))[0]
    # Jen trup mezi nohama a nad bříškem, bez stínů kolem kyčlí.
    flank = flank[(stood[flank, 0] > 0) & (stood[flank, 0] < 0.5) & (stood[flank, 1] > np.median(stood[flank, 1]))]
    rest *= np.tile(fur(picture, stood, stood_normals, u, v, flank), len(faces))
    # Další výrazy se smí lišit jen tam, kde jsou nakreslené.
    rest[:, 6:] = np.tile(rest[:, :3], len(faces) - 2)
    for i, name in enumerate(faces):
        if ANIMAL.get("faces", {}).get(name[1:], {}).get("in_slit"):
            own = slice(3 * i, 3 * i + 3)
            drawn_here = slit * smooth(0.02, 0.06, np.abs(color[:, own] - color[:, :3]).max(1)) * (head > 0.9)
            rest[:, own] += drawn_here[:, None] * (color[:, own] - rest[:, own])
    color = color * known[:, None] + rest * (1 - known)[:, None]
    print(f"Známých barev {known.mean():.0%}")
    for i, face in enumerate(faces):
        save(TONE * color[:, 3 * i : 3 * i + 3], used, OUTPUT / f"{NAME}_model{face}.png")


main()

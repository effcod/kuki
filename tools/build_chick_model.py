"""Z tvaru (TripoSG) a obrázku kuřátka vyrobí model pro hru: barvy, zavřené oči a kostru.

Použití: blender -b -P tools/build_chick_model.py -- ../kuratka
Pohyby kostry dělá world/chick_body.gd.
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

ROOT = Path(__file__).resolve().parent.parent
SOURCE = Path(sys.argv[sys.argv.index("--") + 1]).resolve() / "uploaded"
SHAPE, PICTURE = SOURCE / "red_shape.glb", SOURCE / "red_clean.png"
OUTPUT = ROOT / "assets/chicks"
FACES, SIZE, DEPTH = 13000, 1024, 512
# Kamera, ze které tvar sedí na obrázek: natočení, náklon, sklon, měřítko, posun x a y, perspektiva.
CAMERA = (-0.4292, 0.0325, -0.0042, 0.4534, 0.0201, -0.0037, 0.1126)
# Oči na obrázku v bodech: střed, poloměry a sklon víčka.
EYES = (((564, 373), (70, 66), 0.06), ((777, 345), (39, 62), 0.10))
LASH = np.array([0.16, 0.03, 0.03])
# Zadeček: střed a poloměry. Ocásek z něj vyrůstá uprostřed.
RUMP, RUMP_SIZE = np.array([0.0, -0.46, 0.17]), np.array([0.37, 0.29, 0.42])
TAIL_ROOT = np.array([0.0, -0.4, -0.17])
# Řady pírek: náklon řady nahoru, délka, šířka, světlost a natočení jednotlivých pírek do stran.
TAIL_ROWS = (
    (1.05, 0.52, 0.105, 0.88, (-0.8, 0.8, -0.4, 0.4, 0.0)),
    (0.62, 0.36, 0.1, 1.0, (-0.62, 0.62, 0.0)),
)
# Střed zobáku na modelu. Předloha ukazuje jen jeho levou půlku.
BEAK_MIDDLE = 0.047
# Šátek: cíp je kousek vedle středu těla. Dolní a horní okraj na modelu, zleva přes cíp doprava.
SCARF_TIP = 0.135
SCARF_X = (-0.36, -0.15, SCARF_TIP, 0.2, 0.33, 0.385)
SCARF_LOW = (-0.135, -0.253, -0.418, -0.369, -0.272, -0.215)
SCARF_TOP = (-0.066, -0.101, -0.153, -0.125, -0.075, -0.065)
# Znak na šátku: střed a poloměr hlavičky kuřátka.
BADGE, BADGE_SIZE = (0.128, -0.292), 0.062
# Kde je zobák na obrázku: sloupce a řádky v bodech.
BEAK_BOX = (slice(355, 500), slice(640, 776))


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def drop_crumbs(mesh):
    """Po odříznutí zůstávají ve vzduchu malé kousky."""
    seen, crumbs = set(), []
    for start in mesh.verts:
        if start in seen:
            continue
        island, queue = [], [start]
        seen.add(start)
        while queue:
            vertex = queue.pop()
            island.append(vertex)
            for edge in vertex.link_edges:
                other = edge.other_vert(vertex)
                if other not in seen:
                    seen.add(other)
                    queue.append(other)
        if len(island) < 400:
            crumbs += island
    bmesh.ops.delete(mesh, geom=crumbs, context="VERTS")


def cut_tail(body):
    """Ocásek z TripoSG roste mimo osu na dlouhém stvolu a je samý cár, proto pryč."""
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.verts.ensure_lookup_table()
    x, z, y = np.array([vertex.co for vertex in mesh.verts]).T * [[1], [-1], [1]]
    outside = np.linalg.norm((np.stack([x, y, z], -1) - RUMP) / RUMP_SIZE, axis=1) > 1
    stem = (z < -0.12) & (y < -0.1) & (y > -0.72) | (z < -0.16) & (y < -0.1)
    stem |= (z < -0.03) & (np.abs(x) < 0.34) & (y < -0.21) & (y > -0.82)
    side = (z < 0.02) & outside & (np.abs(x) < 0.34) & (y > -0.72) & (y < -0.21)
    extra = [mesh.verts[i] for i in np.nonzero(stem | side)[0]]
    bmesh.ops.delete(mesh, geom=extra, context="VERTS")
    drop_crumbs(mesh)
    # Zadeček díru zakryje jen zhruba, bez záplaty by kolem něj bylo skrz tělo vidět.
    rim = [edge for edge in mesh.edges if edge.is_boundary]
    patch = bmesh.ops.holes_fill(mesh, edges=rim, sides=0)["faces"]
    bmesh.ops.triangulate(mesh, faces=patch)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    print("Okraje díry:", len(rim), "→", sum(edge.is_boundary for edge in mesh.edges))
    mesh.to_mesh(body.data)
    mesh.free()


def add_part(body, vertices, faces, marks):
    """Přidá k tělu další díl. Značka vrcholu pírka: kde je po délce, po šířce a jak je světlé.
    Zadeček má světlost jen 0.1, tělo nulu."""
    mesh = bpy.data.meshes.new("part")
    mesh.from_pydata([(x, -z, y) for x, y, z in vertices], [], faces)
    mesh.attributes.new("feather", "FLOAT_VECTOR", "POINT").data.foreach_set(
        "vector", np.array(marks, dtype=float).ravel()
    )
    part = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(part)
    bpy.ops.object.select_all(action="DESELECT")
    part.select_set(True)
    bpy.context.view_layer.objects.active = part
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth()
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()


def tube(rings, around):
    """Stěny mezi prstenci bodů, oba konce uzavřené."""
    faces = [
        (r * around + i, r * around + (i + 1) % around, (r + 1) * around + (i + 1) % around, (r + 1) * around + i)
        for r in range(rings - 1)
        for i in range(around)
    ]
    return faces + [tuple(range(around)), tuple(range((rings - 1) * around, rings * around))]


def add_rump(body):
    rings, around, vertices = 14, 28, []
    for down in np.linspace(0.05, math.pi - 0.05, rings):
        for turn in np.linspace(0, math.tau, around, endpoint=False):
            way = np.array([math.sin(down) * math.cos(turn), math.cos(down), math.sin(down) * math.sin(turn)])
            # Dopředu je zadeček plochý, aby nevyčníval z bříška.
            vertices.append(RUMP + way * RUMP_SIZE * np.array([1, 1, 0.5 if way[2] > 0 else 1]) * 0.99)
    add_part(body, vertices, tube(rings, around), [(0, 0, 0.1)] * len(vertices))


def add_tail(body):
    """Vějíř hladkých pírek: vzadu dlouhá, před nimi kratší."""
    rings, around, side = 14, 12, np.array([1.0, 0, 0])
    for rise, length, width, light, spread in TAIL_ROWS:
        up = np.array([0, math.sin(rise), -math.cos(rise)])
        out = np.array([0, -math.cos(rise), -math.sin(rise)])
        for order, turn in enumerate(spread):
            along = up * math.cos(turn) + side * math.sin(turn)
            across = side * math.cos(turn) - up * math.sin(turn)
            own_length = length * (1 - 0.22 * abs(turn))
            vertices, marks = [], []
            for t in np.sin(np.linspace(0, math.pi / 2, rings)):
                # Kapka: úzká u těla, nejširší za půlkou a na konci zakulacená špička.
                tip = math.sqrt(1 - max(0, (t - 0.6) / 0.4) ** 2.4)
                wide = width * max(0.02, (0.3 + 0.7 * smooth(0, 0.6, t)) * tip)
                bend = 0.075 * math.sin(math.pi * t) + 0.008 * order
                for angle in np.linspace(0, math.tau, around, endpoint=False):
                    s = math.cos(angle)
                    thick = 0.042 * math.sin(angle) * math.sqrt(wide / width) - 0.022 * s * s * wide / width
                    vertices.append(
                        TAIL_ROOT + along * t * own_length + across * s * wide + out * (bend + thick)
                    )
                    marks.append((t, s, light))
            add_part(body, vertices, tube(rings, around), marks)


def load_mesh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SHAPE))
    body = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    body.data.transform(body.matrix_world)
    body.matrix_world.identity()
    points = np.array([v.co for v in body.data.vertices])
    middle = (points.min(0) + points.max(0)) / 2
    for vertex in body.data.vertices:
        vertex.co -= Vector(middle)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.object.mode_set(mode="OBJECT")
    cut_tail(body)
    for kind, settings in (
        ("SMOOTH", {"factor": 0.5, "iterations": 12}),
        ("DECIMATE", {"ratio": FACES / len(body.data.polygons)}),
    ):
        modifier = body.modifiers.new(kind, kind)
        for key, value in settings.items():
            setattr(modifier, key, value)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.shade_smooth()
    add_rump(body)
    add_tail(body)
    while body.data.uv_layers:
        body.data.uv_layers.remove(body.data.uv_layers[0])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    return body


def texels(mesh):
    """Pro každý bod textury místo na modelu, směr povrchu a značku pírka. Osy: x, y nahoru, z k divákovi."""
    mesh.calc_loop_triangles()
    turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1)
    points = turn(np.array([v.co for v in mesh.vertices]))
    normals = turn(np.array([v.normal for v in mesh.vertices]))
    feather = np.array([mark.vector for mark in mesh.attributes["feather"].data])
    uv = np.array([loop.uv for loop in mesh.uv_layers.active.data])
    place, normal, mark = (np.zeros((SIZE, SIZE, 3)) for _ in range(3))
    used = np.zeros((SIZE, SIZE), bool)
    spots = []
    for triangle in mesh.loop_triangles:
        a, b, c = corners = uv[list(triangle.loops)] * SIZE - 0.5
        low = np.maximum(np.floor(corners.min(0)).astype(int) - 1, 0)
        high = np.minimum(np.ceil(corners.max(0)).astype(int) + 2, SIZE)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        second = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / area
        third = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area
        share = np.stack([1 - second - third, second, third], -1)
        # Vzdálenost od okraje v bodech textury, uvnitř kladná.
        sides = np.linalg.norm([c - b, a - c, b - a], axis=1)
        depth = (share * abs(area) / sides).min(-1)
        share = np.clip(share, 0, 1)
        spots.append((list(triangle.vertices), x, y, share / share.sum(-1, keepdims=True), depth))
    # Nejdřív vnitřky, potom kousek za okraj. Úzký trojúhelník by jinak netrefil žádný bod a zčernal.
    for reach in (0.0, 1.5):
        for vertices, x, y, share, depth in spots:
            inside = (depth >= -reach) & ~used[y, x]
            place[y[inside], x[inside]] = share[inside] @ points[vertices]
            normal[y[inside], x[inside]] = share[inside] @ normals[vertices]
            mark[y[inside], x[inside]] = share[inside] @ feather[vertices]
            used[y[inside], x[inside]] = True
    p, n = place[used], normal[used]
    return p, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9), mark[used], used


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
    image = bpy.data.images.load(str(PICTURE))
    image.colorspace_settings.name = "Non-Color"
    return np.array(image.pixels).reshape(image.size[1], image.size[0], 4)[::-1]


def with_closed_eyes(picture):
    closed = picture.copy()
    rows, columns = np.mgrid[0 : picture.shape[0], 0 : picture.shape[1]]
    for (cx, cy), (rx, ry), slope in EYES:
        x, y = (columns - cx) / rx, (rows - cy) / ry
        inside = 1 - smooth(1.0, 1.12, np.hypot(x, y))
        around = np.abs(np.hypot(x, y) - 1.28) < 0.08
        above, below = (picture[around & side, :3].mean(0) for side in (y < -0.9, y > 0.7))
        share = smooth(-1.1, 1.1, y)[..., None]
        skin = above * (1 - share) + below * share
        line = np.abs(y - (0.42 - 0.45 * x * x + slope * x)) * ry
        lash = (1 - smooth(4.0, 6.5, line)) * (np.abs(x) < 0.92)
        skin = skin * (1 - lash[..., None]) + LASH * lash[..., None]
        closed[..., :3] = closed[..., :3] * (1 - inside[..., None]) + skin * inside[..., None]
    return closed


def sample(picture, u, v):
    x = np.clip(u * picture.shape[1] - 0.5, 0, picture.shape[1] - 1.001)
    y = np.clip(v * picture.shape[0] - 0.5, 0, picture.shape[0] - 1.001)
    left, top = x.astype(int), y.astype(int)
    a, b = (x - left)[:, None], (y - top)[:, None]
    upper = picture[top, left] * (1 - a) + picture[top, left + 1] * a
    lower = picture[top + 1, left] * (1 - a) + picture[top + 1, left + 1] * a
    return upper * (1 - b) + lower * b


def seen_from_camera(points, normals, buffer):
    u, v, depth = project(points)
    row = np.clip((v * DEPTH).astype(int), 0, DEPTH - 1)
    column = np.clip((u * DEPTH).astype(int), 0, DEPTH - 1)
    facing = normals[:, 0] * math.sin(CAMERA[0]) + normals[:, 2] * math.cos(CAMERA[0])
    visible = np.abs(buffer[row, column] - depth) < 0.02
    return u, v, smooth(0.12, 0.42, facing) * visible


def paint(points, normals, is_body, pictures):
    """Co je vidět, je z obrázku, druhý bok je zrcadlově a zbytek podle nejbližší známé barvy."""
    u, v, depth = project(points)
    row = np.clip((v * DEPTH).astype(int), 0, DEPTH - 1)
    column = np.clip((u * DEPTH).astype(int), 0, DEPTH - 1)
    buffer = np.full((DEPTH, DEPTH), -9.0)
    np.maximum.at(buffer, (row, column), depth)
    flip = np.array([-1.0, 1.0, 1.0])
    u, v, direct = seen_from_camera(points, normals, buffer)
    mu, mv, mirrored = seen_from_camera(points * flip, normals * flip, buffer)
    front, front_mirrored = sample(pictures[0], u, v), sample(pictures[0], mu, mv)
    direct = direct * (front[:, 3] > 0.97)
    mirrored = mirrored * (front_mirrored[:, 3] > 0.97) * 0.999
    # Oko je celé z obrázku. Za ním už obrázek ukazuje jen okraj hlavy, z něj by na tváři byly škrábance.
    is_head = smooth(-0.07, -0.04, points[:, 1]) * (1 - smooth(0.62, 0.7, points[:, 1]))
    around = np.arctan2(points[:, 0], points[:, 2])
    in_eye = np.hypot((points[:, 0] - 0.27) / 0.125, (points[:, 1] - 0.345) / 0.125) < 1.0
    in_eye &= points[:, 2] > 0.4
    direct = np.where(in_eye, 1.0, direct * (1 - is_head * smooth(0.6, 0.85, around)))
    mirrored = mirrored * (1 - is_head * (around > 0))
    # Kde měla předloha starý ocásek, tam se barva zadečku domaluje.
    start = 0.2 * (1 - smooth(-0.62, -0.45, points[:, 1]))
    rump = 1 - smooth(start - 0.02, start + 0.14, points[:, 2])
    rump *= (points[:, 1] < -0.2) & (points[:, 1] > -0.76)
    direct, mirrored = direct * (1 - rump), mirrored * (1 - rump)
    # Pírka na hlavě jsou nahoře vždy žlutá nebo oranžová, červená tam patří hlavě za nimi.
    crest = points[:, 1] > 0.8
    direct = direct * ~(crest & (front[:, 1] < 0.4 * front[:, 0]))
    mirrored = mirrored * ~(crest & (front_mirrored[:, 1] < 0.4 * front_mirrored[:, 0]))

    # Pod pravým křídlem a na jeho okraji už obrázek nesedí na tvar, zbyly by tam flíčky.
    x, y = points[:, 0], points[:, 1]
    under_wing = smooth(0.25, 0.3, x) * (1 - smooth(0.41, 0.43, x)) * (y > -0.7) * (y < -0.27)
    is_cloth = (front[:, 2] > 0.26 * front[:, 0]) & (front[:, 1] > 0.45 * front[:, 0])
    under_wing = np.where((x > 0.37) & (y < -0.15) & (y > -0.45) & is_cloth, 1.0, under_wing)
    # Šátek z boku a zezadu obrázek neukazuje, promítlo by se na něj křídlo.
    behind = (y > -0.24) & (y < -0.05) & (points[:, 2] < 0.4) & (np.abs(x) < 0.43) & ((x > 0) | (points[:, 2] < 0.2))
    under_wing = np.where(behind, 1.0, under_wing)
    direct, mirrored = direct * (1 - under_wing), mirrored * (1 - under_wing)

    # Barva neviděných míst: průměr jasných známých míst poblízku. Nohy a pírka mají vlastní vzorky.
    random = np.random.default_rng(1)
    r, g, b = front[:, 0], front[:, 1], front[:, 2]
    brightness = front[:, :3].max(1)
    height, back = points[:, 1], points[:, 2]
    clean = (direct > 0.9) & (r > 0.78) & (b < g + 0.02) & (b < 0.35)
    is_leg = lambda y, z: (y < -0.72) & (z > -0.3)
    trees = []
    for good in (clean & (g < 0.36) & (height > -0.7) & (height < -0.1), clean & is_leg(height, back) & (g > 0.4),
                 clean & (height > 0.76) & (g > 0.36), clean & (g < 0.36) & (height > 0) & (height < 0.66)):
        good = np.nonzero(good)[0]
        good = random.choice(good, min(5000, len(good)), replace=False)
        tree = KDTree(len(good) * 2)
        for i, point in enumerate(np.concatenate([points[good], points[good] * flip])):
            tree.insert(point, i)
        tree.balance()
        trees.append((tree, np.concatenate([front[good, :3]] * 2)))
    corners = random.choice(len(points), 5000, replace=False)
    guess = np.zeros((len(corners), 3))
    for i, corner in enumerate(corners):
        up = height[corner]
        kind = 1 if is_leg(up, back[corner]) else 2 if up > 0.76 else 3 if up > -0.07 else 0
        tree, color = trees[kind]
        near = tree.find_n(points[corner], 40)
        guess[i] = np.median(color[[hit[1] for hit in near]], axis=0)
    coarse = KDTree(len(corners))
    for i, corner in enumerate(corners):
        coarse.insert(points[corner], i)
    coarse.balance()
    hidden = np.nonzero(np.maximum(direct, mirrored) < 0.999)[0]
    rest = np.zeros((len(points), 3))
    for i in hidden:
        near = coarse.find_n(points[i], 4)
        weights = np.array([1 / (hit[2] + 0.004) for hit in near])
        rest[i] = weights @ guess[[hit[1] for hit in near]] / weights.sum()
    rest *= feathers(points)[:, None]
    # Šátek jde dokola, vzadu ho obrázek neukazuje.
    scarf = smooth(-0.215, -0.2, height) * (1 - smooth(-0.075, -0.06, height)) * is_body
    # Na ramena křídel šátek nesahá.
    shoulder = 0.38 + 0.035 * smooth(-0.165, -0.14, height)
    scarf = scarf * smooth(-0.395, -0.375, points[:, 0]) * (1 - smooth(shoulder, shoulder + 0.015, points[:, 0]))
    scarf = scarf * (1 - (points[:, 0] < -0.3) * (1 - smooth(-0.165, -0.15, height)))
    folds = 1 + 0.1 * np.sin(height * 85 + 1.5 * np.sin(points[:, 0] * 7))
    rest = rest * (1 - scarf)[:, None] + (np.array([0.74, 0.49, 0.29]) * folds[:, None]) * scarf[:, None]
    # Kam na modelu dopadl zobák z obrázku, i s okrajem.
    r, g, b = np.moveaxis(pictures[0][BEAK_BOX][..., :3], -1, 0)
    spread = np.zeros(pictures[0].shape[:2])
    spread[BEAK_BOX] = (r > 0.7) & (g > 0.48 * r) & (b < 0.45 * r)
    for _ in range(4):
        for axis in (0, 1):
            spread = np.maximum(spread, np.maximum(np.roll(spread, 1, axis), np.roll(spread, -1, axis)))
    beak_mark = sample(spread[..., None], u, v)[:, 0] > 0.01
    known_scarf = direct > 0.95
    results = []
    for picture in pictures:
        one, two = sample(picture, u, v)[:, :3], sample(picture, mu, mv)[:, :3]
        side = two * mirrored[:, None] + rest * (1 - mirrored)[:, None]
        color = one * direct[:, None] + side * (1 - direct)[:, None]
        color = mend_beak(points, color, beak_mark)
        results.append(paint_badge(points, mend_scarf(points, color, known_scarf & is_body)))
    return results


def feathers(points):
    """Měkké řady peříček na zádech a na hlavě."""
    row = points[:, 1] / 0.115
    turn = np.arctan2(points[:, 0], points[:, 2]) * 3.2 + 0.5 * (np.floor(row) % 2)
    across = (turn % 1.0) - 0.5
    drop = (row % 1.0) - 1.6 * across * across
    edge = np.exp(-((drop - 0.05) / 0.09) ** 2)
    body = (points[:, 1] > -0.68) & (points[:, 1] < 0.7)
    return 1.02 - 0.1 * edge * body


def nearest_color(places, colors, wanted, count):
    """Pro každé hledané místo průměr barev nejbližších známých míst."""
    tree = KDTree(len(places))
    for i, place in enumerate(places):
        tree.insert(place, i)
    tree.balance()
    result = np.zeros((len(wanted), 3))
    for i, place in enumerate(wanted):
        near = tree.find_n(place, count)
        weights = np.array([1 / (hit[2] + 0.002) for hit in near])
        result[i] = weights @ colors[[hit[1] for hit in near]] / weights.sum()
    return result


def mend_beak(points, color, beak_mark):
    """Horní zobák je z levé půlky, kterou obrázek ukazuje. Co z něj přeteklo na tvář, zmizí."""
    x, y, z = points.T
    r, g, b = color.T
    shape = lambda x, y: np.stack([np.ones_like(x), x, y, x * x, x * y, y * y], -1)
    sideways = np.abs(x - BEAK_MIDDLE) / 0.135
    front = (z > 0.5) & (y > 0.17) & (y < 0.42) & (np.abs(x - BEAK_MIDDLE) < 0.24)
    flat = front & ((sideways > 1.05) | (y > 0.335))
    face = shape(x, y) @ np.linalg.lstsq(shape(x[flat], y[flat]), z[flat], rcond=None)[0]
    beak = front & (sideways < 1) & (y < 0.325) & (y > 0.192 + 0.028 * sideways**2) & (z > face + 0.012)
    yellow = (g > 0.53 * r) & (b < 0.27 * r) & (r > 0.4)
    good = np.nonzero(beak & (x < BEAK_MIDDLE) & yellow)[0]
    mended = color.copy()
    wrong = np.nonzero(beak & ((x > BEAK_MIDDLE - 0.02) | ~yellow))[0]
    wanted = points[wrong].copy()
    right = wanted[:, 0] > BEAK_MIDDLE
    wanted[right, 0] = 2 * BEAK_MIDDLE - wanted[right, 0]
    mended[wrong] = nearest_color(points[good], color[good], wanted, 4)

    skin = np.nonzero(front & ~beak & ~beak_mark & (r > 0.8) & (g < 0.34))[0]
    eye = (r < 0.55) & (g < 0.35)
    spill = np.nonzero(front & ~beak & beak_mark & ~eye & ((y > 0.26) | (sideways > 0.95) & (y > 0.2)))[0]
    mended[spill] = nearest_color(points[skin], color[skin], points[spill], 12)
    return mended


def mend_scarf(points, color, known):
    """Pravá půlka šátku i se záhyby a okraji je zrcadlově z levé, kterou obrázek ukazuje celou."""
    x, y, z = points.T
    low, top = np.interp(x, SCARF_X, SCARF_LOW), np.interp(x, SCARF_X, SCARF_TOP)
    up = (y - low) / (top - low)
    left = SCARF_TIP - x
    away = np.where(left > 0, left / (SCARF_TIP - SCARF_X[0]), -left / (SCARF_X[-1] - SCARF_TIP))
    spot = np.stack([away, up * 0.6, np.zeros_like(x)], -1)
    source = np.nonzero(known & (left > -0.01) & (away < 1.05) & (up > -0.2) & (up < 1.4) & (z > 0.25))[0]
    share = smooth(-0.14, -0.05, up) * (1 - smooth(1.15, 1.35, up))
    share *= smooth(0.0, 0.04, away) * (1 - smooth(0.88, 1.0, away)) * smooth(0.26, 0.38, z) * (left < 0)
    wanted = np.nonzero(share > 0)[0]
    found = nearest_color(spot[source], color[source], spot[wanted], 4)
    mended, part = color.copy(), share[wanted][:, None]
    mended[wanted] = found * part + color[wanted] * (1 - part)
    return mended


def paint_badge(points, color):
    """Znak na šátku: žlutá hlavička kuřátka s chocholkou, očima a zobáčkem."""
    x, y = (points[:, 0] - BADGE[0]) / BADGE_SIZE, (points[:, 1] - BADGE[1]) / BADGE_SIZE
    ink, yellow, orange = (0.36, 0.18, 0.07), (1.0, 0.85, 0.25), (0.98, 0.5, 0.1)
    oval = lambda cx, cy, rx, ry: (np.hypot((x - cx) / rx, (y - cy) / ry) - 1) * min(rx, ry)
    tuft = np.minimum(oval(-0.28, 0.98, 0.17, 0.2), oval(0.28, 0.98, 0.17, 0.2))
    head = np.minimum(oval(0, 0, 1, 0.95), np.minimum(oval(0, 1.05, 0.17, 0.3), tuft))
    beak = np.maximum(np.abs(x) / 0.34 + np.abs(y + 0.2) / 0.25 - 1, -1) * 0.2
    eyes = np.minimum(oval(-0.42, 0.14, 0.15, 0.2), oval(0.42, 0.14, 0.15, 0.2))
    painted = color.copy()
    for distance, paint_color in ((head - 0.16, ink), (head, yellow), (beak, orange), (eyes, ink)):
        part = ((1 - smooth(-0.04, 0.04, distance)) * (points[:, 2] > 0.4))[:, None]
        painted = painted * (1 - part) + np.array(paint_color) * part
    return painted


def paint_tail(feather, colors):
    """Tmavší kořínek, světlejší špička, žebro uprostřed a jemné vlásky do stran."""
    t, s, light = feather.T
    shade = smooth(0.1, 0.95, t)[:, None]
    red = np.array([0.66, 0.11, 0.12]) * (1 - shade) + np.array([0.97, 0.27, 0.17]) * shade
    hairs = 1 + 0.025 * np.sin((t * 1.0 - np.abs(s) * 0.22) * 75) * smooth(0.1, 0.4, np.abs(s))
    rib = 1 - 0.24 * (1 - smooth(0.03, 0.1, np.abs(s))) * (1 - smooth(0.75, 0.92, t))
    edge = 1 - 0.26 * smooth(0.8, 1.0, np.abs(s))
    is_tail = light > 0.5
    painted = red * (light * hairs * rib * edge)[:, None]
    return np.where(is_tail[:, None], painted, colors)


def save_texture(colors, used, path):
    texture = np.zeros((SIZE, SIZE, 3))
    texture[used] = np.clip(colors, 0, 1)
    known = used.copy()
    for _ in range(8):
        total, count = np.zeros_like(texture), np.zeros(known.shape)
        for step, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            total += np.roll(texture * known[..., None], step, axis)
            count += np.roll(known, step, axis)
        fresh = ~known & (count > 0)
        texture[fresh] = total[fresh] / count[fresh][:, None]
        known |= fresh
    image = bpy.data.images.new(path.stem, SIZE, SIZE)
    image.pixels = np.concatenate([texture, np.ones((SIZE, SIZE, 1))], -1).ravel().tolist()
    image.filepath_raw, image.file_format = str(path), "PNG"
    image.save()


def add_skeleton(body):
    """Kosti jako u loutky. Souřadnice: x do boku, y nahoru, z dopředu (k divákovi)."""
    joints = {
        "body": ((0, -0.62, 0.0), None),
        "head": ((0, -0.13, 0.0), "body"),
        "wing_l": ((-0.27, -0.2, 0.05), "body"),
        "wing_r": ((0.27, -0.2, 0.05), "body"),
        "tail": (tuple(TAIL_ROOT), "body"),
        "leg_l": ((-0.24, -0.68, 0.0), None),
        "leg_r": ((0.24, -0.68, 0.0), None),
    }
    rig = bpy.data.objects.new("skeleton", bpy.data.armatures.new("skeleton"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, ((x, y, z), parent) in joints.items():
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = (x, -z, y), (x, -z, y + 0.1)
        bone.parent = rig.data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")

    points = np.array([v.co for v in body.data.vertices])
    x, y, z = points[:, 0], points[:, 2], -points[:, 1]
    # Pírka ocásku drží jen na své kosti, jinak by je kroutila i hlava a tělo.
    tail = np.array([mark.vector[2] > 0.5 for mark in body.data.attributes["feather"].data])
    leg = 1 - smooth(-0.76, -0.66, y)
    head = smooth(-0.17, -0.07, y)
    height = smooth(-0.62, -0.5, y) * (1 - smooth(-0.2, -0.1, y))
    wing = smooth(0.27, 0.42, np.abs(x)) * height * smooth(-0.42, -0.3, z)
    weights = {
        "leg_l": leg * (x < 0), "leg_r": leg * (x >= 0), "head": head * (1 - leg),
        "wing_l": wing * (x < 0), "wing_r": wing * (x >= 0),
    }
    weights = {name: values * ~tail for name, values in weights.items()}
    weights["tail"] = tail * 1.0
    weights["body"] = np.clip(1 - sum(weights.values()), 0, 1)
    for name, values in weights.items():
        group = body.vertex_groups.new(name=name)
        for i in np.nonzero(values > 0.001)[0]:
            group.add([int(i)], float(values[i]), "REPLACE")
    body.parent = rig
    body.modifiers.new("skeleton", "ARMATURE").object = rig


def main():
    body = load_mesh()
    points, normals, feather, used = texels(body.data)
    picture = load_picture()
    colors = paint(points, normals, feather[:, 2] < 0.05, [picture, with_closed_eyes(picture)])
    colors = [paint_tail(feather, one) for one in colors]
    save_texture(colors[0], used, OUTPUT / "red_model.png")
    save_texture(colors[1], used, OUTPUT / "red_model_blink.png")
    add_skeleton(body)
    body.data.materials.clear()
    body.name = body.data.name = "chick"
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / "red_model.glb"), export_format="GLB", export_animations=False
    )
    print("HOTOVO, trojúhelníků:", len(body.data.polygons))


if __name__ == "__main__":
    main()
